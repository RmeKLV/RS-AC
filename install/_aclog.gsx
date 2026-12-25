// ============================================================================
// RS-AC mod script for the rs_aimlog plugin. Settings and checks: docs/GUIDE.md
// Start: thread crazy\_aclog::init(); at every map start, before the first wait.
// Script and plugin talk through server dvars only.
//
// VISIBILITY LOG (set rs_vislog 1): 10 times a second, which enemies near the crosshair each player can see.
// rs_vis_<slot> = "3,5,7", empty = nobody. Only enemies within 45 degrees and 6000 units are traced, head first,
// chest only when the head is blocked.
//
// TEST CHEAT MARKERS (test servers): rs_tc_wall = "3,7" = slots that see a marker over every living enemy.
//
// SCREENSHOT CODE (test servers): rs_ss_code = "4:37,9:52" (slot:R, R = 10-99, new for every request). That player
// sees R*1000 + k in the top right, k = server frames (50 ms) since the request. rs_ss_ok_<slot> = R once shown.
//
// GHOST TEST: one bot, the ghost, is shown only to the tested player: frozen, no damage, no collision, always
// behind cover, at random hidden spots.
// Plugin -> script: rs_gh_want "1" (keep the bot connected), rs_gh_name, rs_gh_cmd "<seq>;<target slot>;<team>;
// <jump n>;<r|s>" (r = shown, s = control jump, shown to nobody), "" = stop.
// Script -> plugin: rs_gh_gsc (heartbeat;file version), rs_gh_slot, rs_gh_state "<seq>;<n>;<x>;<y>;<z>;<time>;<r|s>" /
// "<seq>;<n>;void;<why>" / "<seq>;off".
// The mod never counts the ghost: it is not in level.players and is a "spectator" for every script. Only the
// engine's sessionteam puts it on the enemy team.
// ============================================================================

init()
{
	precacheShader("waypoint_kill");
	level thread wallMarkLoop();
	level thread ssCodeLoop();
	level thread ghostLoop();
	if (getDvarInt("rs_vislog") != 1)
		return;
	level thread visLoop();
}

visEnemy(a, b)
{
	if (b == a || !isAlive(b) || b.sessionstate != "playing")
		return false;
	if (isDefined(level.rsGhost) && (b == level.rsGhost || a == level.rsGhost))
		return false;   // the ghost is nobody's real enemy
	// a living player can have no model for a moment (after a spawn), then getTagOrigin fails. So no bone lookups:
	// head = getEye(), chest = halfway down to the feet
	if (!isDefined(b.model) || b.model == "")
		return false;
	if (level.teamBased && isDefined(a.pers["team"]) && isDefined(b.pers["team"]) && a.pers["team"] == b.pers["team"])
		return false;
	return true;
}

visLoop()
{
	level endon("game_ended");
	for (;;)
	{
		wait 0.1;
		players = level.players;
		for (i = 0; i < players.size; i++)
		{
			a = players[i];
			if (!isDefined(a))
				continue;
			if (!isAlive(a) || a.sessionstate != "playing")
			{
				a visSet("");
				continue;
			}
			eye = a getEye();
			fwd = anglesToForward(a getPlayerAngles());
			s = "";
			for (j = 0; j < players.size; j++)
			{
				b = players[j];
				if (!isDefined(b) || !visEnemy(a, b))
					continue;
				head = b getEye();
				to = head - eye;
				d = length(to);
				if (d > 6000 || d < 1)
					continue;
				// within 45 deg of the view (cos 45 = 0.707)
				if (vectorDot(fwd, to) < 0.707 * d)
					continue;
				if (sightTracePassed(eye, head, false, a) || sightTracePassed(eye, (head + b.origin) * 0.5, false, a))
				{
					if (s != "")
						s += ",";
					s += b getEntityNumber();
				}
			}
			a visSet(s);
		}
	}
}

// writes the dvar only when the list changed
visSet(s)
{
	if (isDefined(self.rsVisLast) && self.rsVisLast == s)
		return;
	self.rsVisLast = s;
	setDvar("rs_vis_" + self getEntityNumber(), s);
}

// ---- test cheat markers ----
wallMarkLoop()
{
	level endon("game_ended");
	level.rsTcWallWas = false;
	for (;;)
	{
		s = getDvar("rs_tc_wall");
		players = level.players;
		if (isDefined(level.rsGhost) && level.rsGhShown)
			players[players.size] = level.rsGhost;   // not in level.players (ghostUnlist)
		if (s == "")
		{
			if (level.rsTcWallWas)
			{
				for (i = 0; i < players.size; i++)
					if (isDefined(players[i]))
						players[i] wallMarkClear();
				level.rsTcWallWas = false;
				wallMarkCount(0);
			}
			wait 0.5;
			continue;
		}
		level.rsTcWallWas = true;
		on = strTok(s, ",");
		shown = 0;
		for (i = 0; i < players.size; i++)
		{
			a = players[i];
			if (!isDefined(a))
				continue;
			n = a getEntityNumber();
			tester = false;
			for (k = 0; k < on.size; k++)
				if (int(on[k]) == n)
					tester = true;
			if (tester)
				shown += a wallMarkUpdate(players);
			else
				a wallMarkClear();
		}
		wallMarkCount(shown);
		wait 0.05;
	}
}

// one marker per living enemy, at most 12. Markers of gone or dead enemies are removed
wallMarkUpdate(players)
{
	if (!isDefined(self.rsTcMarks))
		self.rsTcMarks = [];
	seen = [];
	count = 0;
	for (j = 0; j < players.size && count < 12; j++)
	{
		b = players[j];
		// the ghost is marked too, but only while it is shown to this player
		if (!isDefined(b))
			continue;
		ghostShownHere = isDefined(level.rsGhost) && b == level.rsGhost && level.rsGhShown && isDefined(level.rsGhTarget) && level.rsGhTarget == self;
		if (!visEnemy(self, b) && !ghostShownHere)
			continue;
		key = "e" + b getEntityNumber();
		seen[key] = true;
		count++;
		pos = b getEye() + (0, 0, 12);
		if (!isDefined(self.rsTcMarks[key]))
		{
			m = newClientHudElem(self);
			m.archived = false;
			m.alpha = 0.9;
			m.x = pos[0];
			m.y = pos[1];
			m.z = pos[2];
			m setShader("waypoint_kill", 8, 8);
			m setWayPoint(true, "waypoint_kill");
			self.rsTcMarks[key] = m;
		}
		else
		{
			m = self.rsTcMarks[key];
			m.x = pos[0];
			m.y = pos[1];
			m.z = pos[2];
		}
	}
	keys = getArrayKeys(self.rsTcMarks);
	for (k = 0; k < keys.size; k++)
	{
		if (isDefined(seen[keys[k]]))
			continue;
		self.rsTcMarks[keys[k]] destroy();
		self.rsTcMarks[keys[k]] = undefined;
	}
	return count;
}

// rs_tc_wall_marks = markers shown right now, all testers together
wallMarkCount(n)
{
	if (isDefined(level.rsTcMarkN) && level.rsTcMarkN == n)
		return;
	level.rsTcMarkN = n;
	setDvar("rs_tc_wall_marks", n);
}

wallMarkClear()
{
	if (!isDefined(self.rsTcMarks))
		return;
	keys = getArrayKeys(self.rsTcMarks);
	for (k = 0; k < keys.size; k++)
		self.rsTcMarks[keys[k]] destroy();
	self.rsTcMarks = undefined;
}

// ---- screenshot code ----
ssCodeLoop()
{
	level endon("game_ended");
	for (;;)
	{
		wait 0.05;
		s = getDvar("rs_ss_code");
		players = level.players;
		on = [];
		if (s != "")
			on = strTok(s, ",");
		for (i = 0; i < players.size; i++)
		{
			a = players[i];
			if (!isDefined(a))
				continue;
			n = a getEntityNumber();
			r = 0;
			for (k = 0; k < on.size; k++)
			{
				t = strTok(on[k], ":");
				if (t.size == 2 && int(t[0]) == n)
					r = int(t[1]);
			}
			if (r <= 0)
			{
				if (isDefined(a.rsSsHud))
				{
					a.rsSsHud destroy();
					a.rsSsHud = undefined;
				}
				a.rsSsR = undefined;
				continue;
			}
			if (!isDefined(a.rsSsHud))
			{
				h = newClientHudElem(a);
				h.archived = false;
				h.horzAlign = "right";
				h.vertAlign = "top";
				h.alignX = "right";
				h.alignY = "top";
				h.x = -6;
				h.y = 30;		// below a money counter
				h.font = "default";
				h.fontScale = 1.6;
				h.color = (1, 1, 0.2);
				h.alpha = 1;
				h.sort = 1001;
				h.foreground = true;
				a.rsSsHud = h;
			}
			if (!isDefined(a.rsSsR) || a.rsSsR != r)
			{
				a.rsSsR = r;
				a.rsSsK = 0;
				setDvar("rs_ss_ok_" + n, r);
			}
			else if (a.rsSsK < 999)
				a.rsSsK++;
			a.rsSsHud setValue(r * 1000 + a.rsSsK);
		}
	}
}

// ---- ghost test ----

ghostLoop()
{
	level endon("game_ended");
	level.rsGhost = undefined;
	level.rsGhSeq = "";
	level.rsGhJump = -1;
	level.rsGhShown = false;
	level.rsGhTarget = undefined;
	level.rsGhMoved = false;
	setDvar("rs_gh_slot", "-1");
	level thread ghostAdopt();
	level thread ghostEndWatch();
	lastBeat = 0;
	for (;;)
	{
		wait 0.05;
		now = getTime();
		if (now - lastBeat >= 1000)
		{
			setDvar("rs_gh_gsc", now + ";2");   // ";2" = version of this file, the plugin refuses an older one
			lastBeat = now;
		}
		if (level.rsGhSeq != "" && !isDefined(level.rsGhost))
		{   // the ghost was kicked during a test: start over, so the next one gets a body too
			gone = level.rsGhSeq + ";" + level.rsGhJump + ";void;gone";
			ghostRelease();
			setDvar("rs_gh_state", gone);
		}
		if (level.rsGhMoved)
			ghostLetGo();
		if (level.rsGhSeq != "")
			ghostFollowers();
		want = getDvar("rs_gh_want") == "1";
		if (!isDefined(level.rsGhAdopted))
			continue;   // ghostAdopt first: never a second bot
		if (want && !isDefined(level.rsGhost))
			ghostConnect();
		if (!want && isDefined(level.rsGhost))
			ghostKick();
		cmd = getDvar("rs_gh_cmd");
		if (cmd == "")
		{
			if (level.rsGhSeq != "")
				ghostRelease();
			continue;
		}
		t = strTok(cmd, ";");
		if (t.size < 5)
			continue;
		if (!isDefined(level.rsGhost) || level.rsGhost.rsGhReady != true)
			continue;
		target = ghostPlayer(int(t[1]));
		if (t[0] != level.rsGhSeq)
		{
			if (level.rsGhSeq != "")
				ghostRelease();
			if (!isDefined(target) || !isAlive(target) || target.sessionstate != "playing")
				continue;
			if (!ghostEnemyLives(target))
			{   // "nospot" = nothing was shown, the plugin asks again soon
				setDvar("rs_gh_state", t[0] + ";" + t[3] + ";void;nospot");
				continue;
			}
			level.rsGhSeq = t[0];
			level.rsGhJump = -1;
			level.rsGhTarget = target;
			ghostSpawn(t[2], target);
		}
		if (!isDefined(target) || !isAlive(target) || target.sessionstate != "playing" || !isDefined(level.rsGhTarget) || target != level.rsGhTarget)
		{
			ghostState(level.rsGhJump + ";void;gone");
			ghostRelease();
			continue;
		}
		if (!ghostEnemyLives(target))
		{
			ghostRelease();
			setDvar("rs_gh_state", t[0] + ";" + t[3] + ";void;nospot");
			continue;
		}
		n = int(t[3]);
		if (n != level.rsGhJump)
		{
			level.rsGhJump = n;
			ghostJump(target, getSubStr(t[4], 0, 1) == "r", t[4] == "rw" || t[4] == "sw");
		}
		else if (level.rsGhShown && getTime() - level.rsGhShownAt > level.rsGhShowMs)
		{   // the plugin measures 1000 ms after a jump. Shown a little longer, random
			level.rsGhost hide();
			level.rsGhShown = false;
			ghostNextStance();
		}
		else if (level.rsGhShown)
			ghostGuard(target);
		if (level.rsGhShown && isDefined(level.rsGhost) && ghostTouchesTrigger(level.rsGhost))
		{   // a zone moved onto the spot: never stand in it
			level.rsGhost hide();
			level.rsGhost setOrigin(target.origin + (0, 0, -10000));
			level.rsGhShown = false;
			ghostNextStance();
			ghostState(level.rsGhJump + ";void;trigger");
		}
	}
}

ghostPlayer(slot)
{
	players = level.players;
	for (i = 0; i < players.size; i++)
		if (isDefined(players[i]) && players[i] getEntityNumber() == slot)
			return players[i];
	return undefined;
}

// the ghost only stands while a real enemy of the target lives
ghostEnemyLives(target)
{
	players = level.players;
	for (i = 0; i < players.size; i++)
		if (isDefined(players[i]) && visEnemy(target, players[i]))
			return true;
	return false;
}

// removes the ghost from the mod's player list: round end, team balance, spawns and scores never see it. The mod's
// connect code puts it back at every round restart, ghostTake removes it again
ghostUnlist(bot)
{
	list = [];
	for (i = 0; i < level.players.size; i++)
		if (isDefined(level.players[i]) && level.players[i] != bot)
			list[list.size] = level.players[i];
	level.players = list;
}

// the engine lets dead players follow everyone on their team, the ghost too. Whoever lands on it goes on to the
// next living player, in the direction they were switching
ghostFollowers()
{
	if (!isDefined(level.rsGhost))
		return;   // kicked during a test
	slot = level.rsGhost getEntityNumber();
	players = level.players;
	for (i = 0; i < players.size; i++)
	{
		p = players[i];
		if (!isDefined(p) || p.sessionstate != "spectator")
			continue;
		if (p.spectatorclient != slot)
		{
			p.rsGhLast = p.spectatorclient;
			continue;
		}
		next = ghostNextView(p, slot, 1);
		if (isDefined(p.rsGhLast) && next == p.rsGhLast)
			next = ghostNextView(p, slot, -1);
		if (next < 0)
			continue;
		p.spectatorclient = next;   // held for one frame, then ghostLetGo
		p.rsGhHeld = true;
		level.rsGhMoved = true;
	}
}

// slot of the nearest living player above (dir 1) or below (dir -1) the ghost's slot, wrapping around. -1 = nobody
ghostNextView(p, slot, dir)
{
	best = -1;
	bestGap = 1000;
	players = level.players;
	for (i = 0; i < players.size; i++)
	{
		m = players[i];
		if (!isDefined(m) || m == p || !isAlive(m) || m.sessionstate != "playing")
			continue;
		if (level.teamBased && p.sessionteam != "spectator" && m.sessionteam != p.sessionteam)
			continue;
		gap = (m getEntityNumber() - slot) * dir;
		if (gap < 0)
			gap += 64;
		if (gap < bestGap)
		{
			bestGap = gap;
			best = m getEntityNumber();
		}
	}
	return best;
}

ghostLetGo()
{
	level.rsGhMoved = false;
	players = level.players;
	for (i = 0; i < players.size; i++)
	{
		p = players[i];
		if (!isDefined(p) || !isDefined(p.rsGhHeld))
			continue;
		p.rsGhHeld = undefined;
		if (p.sessionstate == "spectator" && p.archivetime == 0)   // a killcam sets its own
			p.spectatorclient = -1;
	}
}

ghostState(s)
{
	setDvar("rs_gh_state", level.rsGhSeq + ";" + s);
}

ghostConnect()
{
	name = getDvar("rs_gh_name");
	if (name.size < 3)
		name = "[BOT]Player";   // CoD4X master server rule: bots carry the [BOT] prefix
	bot = addtestclient(name);
	if (!isDefined(bot))
		return;
	level.rsGhost = bot;
	bot.rsGhReady = false;
	bot thread ghostWaitReady();
}

// the bot needs a few frames to become a client. Until then the plugin is told -1
ghostWaitReady()
{
	self endon("disconnect");
	for (i = 0; i < 100 && !isDefined(self.pers); i++)
		wait 0.05;
	wait 0.5;
	if (!isDefined(level.rsGhost) || level.rsGhost != self)
		return;
	self.pers["rsGhost"] = true;   // survives round restarts
	self ghostTake();
}

ghostTake()
{
	self endon("disconnect");
	self.rsGhReady = true;
	ghostUnlist(self);
	self ghostToSpectator();
	setDvar("rs_gh_slot", self getEntityNumber());
	self waittill("disconnect");
	level.rsGhost = undefined;
	setDvar("rs_gh_slot", "-1");
}

// at the end of a round or game the ghost goes back to spectator at once, so a restart never spawns it on a team.
// No endon: this must run exactly when the game ends
ghostEndWatch()
{
	level waittill("game_ended");
	if (level.rsGhSeq != "")
		ghostRelease();
	ghostLetGo();
}

// after a round restart the ghost bot is still connected but this script starts from zero: adopt it, kick extras
ghostAdopt()
{
	level endon("game_ended");
	wait 0.5;
	players = level.players;
	for (i = 0; i < players.size; i++)
	{
		p = players[i];
		if (!isDefined(p) || !isDefined(p.pers) || !isDefined(p.pers["rsGhost"]))
			continue;
		if (isDefined(level.rsGhost) && level.rsGhost != p)
		{
			kick(p getEntityNumber(), "Left the game");
			continue;
		}
		level.rsGhost = p;
		p thread ghostTake();
	}
	level.rsGhAdopted = true;
}

ghostKick()
{
	bot = level.rsGhost;
	if (level.rsGhSeq != "")
		ghostRelease();
	level.rsGhost = undefined;
	setDvar("rs_gh_slot", "-1");
	if (isDefined(bot))
		kick(bot getEntityNumber(), "Left the game");   // the reason shown to players
}

// alive on the target's enemy team, by spawn() only: the game type's bookkeeping never sees it
ghostSpawn(team, target)
{
	bot = level.rsGhost;
	if (!isDefined(bot))
		return;
	if (team == "enemy")   // the other side of the target's team (free for all: any side)
	{
		team = "allies";
		if (isDefined(target.pers["team"]) && target.pers["team"] == "allies")
			team = "axis";
	}
	if (team != "allies" && team != "axis")
		team = "allies";
	bot hide();
	// pers["team"] and .team stay "spectator", or the mod counts it as a living player
	bot.touchTriggers = [];   // read by a zone that appears on its spot (normal spawns set it)
	if (level.teamBased)
		bot.sessionteam = team;
	else
		bot.sessionteam = "none";
	bot.sessionstate = "playing";
	bot.spectatorclient = -1;
	bot.health = 100;
	bot.maxhealth = 100;
	spot = target.origin + (0, 0, -10000);   // out of the world until the first jump
	bot spawn(spot, (0, 0, 0));
	bot hide();
	bot setContents(0);
	bot freezeControls(true);
	bot detachAll();
	if (isDefined(game[team + "_model"]) && isDefined(game[team + "_model"]["ASSAULT"]))
		bot [[game[team + "_model"]["ASSAULT"]]]();
	else if (isDefined(target.model) && target.model != "")
		bot setModel(target.model);
	bot takeAllWeapons();
	w = target getCurrentWeapon();
	if (isDefined(w) && w != "none" && w != "")
	{
		bot giveWeapon(w);
		bot setWeaponAmmoClip(w, 0);
		bot setWeaponAmmoStock(w, 0);
		bot setSpawnWeapon(w);
	}
	level.rsGhShown = false;
	level.rsGhShowMs = 1200;
	ghostNextStance();
}

ghostToSpectator()
{
	self.sessionstate = "spectator";
	self.sessionteam = "spectator";
	self.spectatorclient = -1;
	self.pers["team"] = "spectator";
	self.team = "spectator";
	self spawn((0, 0, -10000), (0, 0, 0));
	self.health = 0;   // isAlive() is health > 0
	self show();   // clears the one-player mask, so a later spawn is not hidden
}

ghostRelease()
{
	bot = level.rsGhost;
	if (isDefined(bot) && bot.rsGhReady == true)
	{
		bot hide();
		bot freezeControls(false);
		bot takeAllWeapons();
		bot ghostToSpectator();
	}
	if (level.rsGhSeq != "")
		ghostState("off");
	level.rsGhSeq = "";
	level.rsGhJump = -1;
	level.rsGhShown = false;
	level.rsGhTarget = undefined;
}

// a hidden spot 450-1800 units away, 45-150 degrees off the target's view, at least 25 degrees from every real enemy,
// on the same floor, with clear space around it. undefined = none found
ghostSpot(target)
{
	eye = target getEye();
	view = target getPlayerAngles();
	avoid = [];
	players = level.players;
	for (i = 0; i < players.size; i++)
	{
		p = players[i];
		if (!isDefined(p) || p == target || p == level.rsGhost || !isAlive(p) || p.sessionstate != "playing")
			continue;
		if (level.teamBased && isDefined(p.pers["team"]) && isDefined(target.pers["team"]) && p.pers["team"] == target.pers["team"])
			continue;
		avoid[avoid.size] = vectorToAngles(p.origin - target.origin)[1];
	}
	for (t = 0; t < 40; t++)
	{
		if (t % 8 == 7)
		{
			wait 0.05;   // spread the traces over frames
			if (!isDefined(target) || !isAlive(target))
				return undefined;
		}
		side = 1;
		if (randomInt(2) == 0)
			side = -1;
		yaw = view[1] + side * randomFloatRange(45, 150);
		ok = true;
		for (i = 0; i < avoid.size && ok; i++)
			if (ghostYawDiff(yaw, avoid[i]) < 25)
				ok = false;
		if (!ok)
			continue;
		dist = randomFloatRange(450, 1800);   // the guard hides it within 400 units
		f = anglesToForward((0, yaw, 0));
		top = target.origin + (f[0] * dist, f[1] * dist, 70);
		tr = bulletTrace(top, top - (0, 0, 200), false, target);
		if (tr["fraction"] >= 1)
			continue;
		spot = tr["position"];
		dz = spot[2] - target.origin[2];
		if (dz > 120 || dz < -120)
			continue;
		if (ghostSeen(target, spot, 90))   // hidden even two steps to either side
			continue;
		// the bot must fit there: trace from head height down to the floor
		if (!sightTracePassed(spot + (0, 0, 70), spot + (0, 0, 10), false, target))
			continue;
		if (!ghostRoomy(spot))   // no body or gun through a wall
			continue;
		return spot;
	}
	return undefined;
}

ghostTouchesTrigger(bot)
{
	kinds = [];
	kinds[0] = "trigger_radius";
	kinds[1] = "trigger_multiple";
	kinds[2] = "trigger_use_touch";
	kinds[3] = "trigger_use";
	kinds[4] = "trigger_hurt";
	kinds[5] = "trigger_once";
	kinds[6] = "trigger_damage";
	for (k = 0; k < kinds.size; k++)
	{
		list = getEntArray(kinds[k], "classname");
		for (i = 0; i < list.size; i++)
			if (isDefined(list[i]) && bot isTouching(list[i]))
				return true;
	}
	return false;
}

// a spot behind one thin wall the current gun shoots through, 3-30 degrees from the crosshair and hidden from all
// 5 eyes: aimbots that shoot through walls take such enemies. The server cannot run the client's penetration code,
// this is a cautious stand-in: when unsure, no spot. undefined = none found
ghostSpotWall(target)
{
	eye = target getEye();
	view = target getPlayerAngles();
	fwd = anglesToForward(view);
	maxThick = ghostPenDepth(target);
	if (maxThick <= 0)
		return undefined;   // a gun that does not shoot through walls
	avoid = ghostEnemyYaws(target);
	for (t = 0; t < 40; t++)
	{
		if (t % 8 == 7)
		{
			wait 0.05;   // spread the traces over frames
			if (!isDefined(target) || !isAlive(target))
				return undefined;
		}
		side = 1;
		if (randomInt(2) == 0)
			side = -1;
		// near first, wide only when no near spot was found: near jumps also catch small aimbot circles
		if (t < 28)
			yaw = view[1] + side * randomFloatRange(3, 6);   // near band, for small aimbot circles
		else
			yaw = view[1] + side * randomFloatRange(6, 30);
		ok = true;
		for (i = 0; i < avoid.size && ok; i++)
			if (ghostYawDiff(yaw, avoid[i]) < 10)
				ok = false;
		if (!ok)
			continue;
		f = anglesToForward((0, yaw, 0));
		if (t % 2 == 0)
		{   // wall first: the first wall bullets go through in this direction, the spot just behind it
			w = bulletTrace(eye, eye + anglesToForward((view[0] + randomFloatRange(-6, 6), yaw, 0)) * 1200, false, target);
			if (w["fraction"] >= 1 || ghostMatDepth(w["surfacetype"], maxThick) <= 0)
				continue;
			wd = w["position"] - eye;
			hd = sqrt(wd[0] * wd[0] + wd[1] * wd[1]) + maxThick + randomFloatRange(40, 400);
			if (hd < 450)
				continue;   // the guard hides it within 400 units
			top = target.origin + (f[0] * hd, f[1] * hd, 70);
		}
		else
		{
			dist = randomFloatRange(450, 1800);
			top = target.origin + (f[0] * dist, f[1] * dist, 70);
		}
		tr = bulletTrace(top, top - (0, 0, 200), false, target);
		if (tr["fraction"] >= 1)
			continue;
		spot = tr["position"];
		dz = spot[2] - target.origin[2];
		if (dz > 120 || dz < -120)
			continue;
		head = spot + (0, 0, ghostHeadZ());
		d = vectorNormalize(head - eye);
		cosA = vectorDot(fwd, d);
		if (cosA > 0.99863 || cosA < 0.86603)   // 3-30 degrees from the crosshair
			continue;
		if (!ghostThinWall(eye, head, maxThick, target) || !ghostThinWall(eye, spot + (0, 0, ghostChestZ()), maxThick, target))
			continue;
		if (ghostSeen(target, spot, 40))
			continue;
		if (!sightTracePassed(spot + (0, 0, 70), spot + (0, 0, 10), false, target) || !ghostRoomy(spot))
			continue;
		return spot;
	}
	return undefined;
}

// directions of all living real enemies: spots stay away from them
ghostEnemyYaws(target)
{
	avoid = [];
	players = level.players;
	for (i = 0; i < players.size; i++)
	{
		p = players[i];
		if (!isDefined(p) || p == target || (isDefined(level.rsGhost) && p == level.rsGhost) || !isAlive(p) || p.sessionstate != "playing")
			continue;
		if (level.teamBased && isDefined(p.pers["team"]) && isDefined(target.pers["team"]) && p.pers["team"] == target.pers["team"])
			continue;
		avoid[avoid.size] = vectorToAngles(p.origin - target.origin)[1];
	}
	return avoid;
}

// how thick a wall the current gun goes through (units), 0 = none. Generous on purpose: an overrated wall gives a
// miss, never a false proof
ghostPenDepth(target)
{
	w = target getCurrentWeapon();
	if (!isDefined(w) || w == "none" || w == "")
		return 0;
	c = weaponClass(w);
	if (c == "rifle" || c == "mg")
		return 40;   // generous: an overrated wall only gives misses
	if (c == "smg" || c == "pistol")
		return 20;
	return 0;
}

// exactly one wall between eye and p, thinner than maxThick, of a material bullets go through
ghostThinWall(eye, p, maxThick, target)
{
	a = bulletTrace(eye, p, false, target);
	if (a["fraction"] >= 1)
		return false;   // nothing in between: visible
	b = bulletTrace(p, eye, false, undefined);
	if (b["fraction"] >= 1)
		return false;
	thick = distance(a["position"], b["position"]);
	if (thick > ghostMatDepth(a["surfacetype"], maxThick) || thick > ghostMatDepth(b["surfacetype"], maxThick))
		return false;   // too thick, a second wall, or a material that stops bullets
	return true;
}

ghostMatDepth(s, maxThick)
{
	if (!isDefined(s))
		return 0;
	if (s == "wood" || s == "plaster" || s == "glass" || s == "cloth" || s == "paper" || s == "plastic" || s == "carpet" || s == "foliage")
		return maxThick;
	if (s == "metal")
		return maxThick * 0.33;
	return 0;   // concrete, brick, rock, dirt, asphalt: stops bullets
}

// free space around the spot: 48 units in 8 directions at chest and head height, so arms and gun never stick
// through a wall
ghostRoomy(spot)
{
	for (a = 0; a < 360; a += 45)
	{
		f = anglesToForward((0, a, 0));
		d = (f[0] * 48, f[1] * 48, 0);
		if (!sightTracePassed(spot + (0, 0, 40), spot + (0, 0, 40) + d, false, undefined))
			return false;
		if (!sightTracePassed(spot + (0, 0, 62), spot + (0, 0, 62) + d, false, undefined))
			return false;
	}
	return true;
}

ghostYawDiff(a, b)
{
	d = a - b;
	while (d > 180)
		d -= 360;
	while (d < -180)
		d += 360;
	if (d < 0)
		d = 0 - d;
	return d;
}

ghostJump(target, real, wall)
{
	bot = level.rsGhost;
	if (!isDefined(bot))
		return;
	bot hide();
	level.rsGhShown = false;
	mode = "s";
	if (real)
		mode = "r";
	if (wall)
		mode += "w";
	if (!isDefined(level.rsGhCrouch))
		level.rsGhCrouch = false;
	if (level.rsGhCrouch)
		mode += "c";   // the plugin measures to the crouched head and chest
	// a body in a trigger touches it (picks up a bomb, stands in a zone). The body is moved to the spot to test this,
	// and out of the world again if no clean spot is found
	spot = undefined;
	for (tries = 0; tries < 3 && !isDefined(spot); tries++)
	{
		if (wall)
			s = ghostSpotWall(target);
		else
			s = ghostSpot(target);
		// the search waits a frame now and then: the bot or the target may be gone by now
		if (!isDefined(level.rsGhost) || level.rsGhost != bot || !isDefined(target) || !isAlive(target))
			return;
		if (!isDefined(s))
			continue;
		bot setOrigin(s);
		if (ghostTouchesTrigger(bot))
			continue;
		spot = s;
	}
	if (!isDefined(spot))
	{
		bot setOrigin((0, 0, -10000));
		ghostState(level.rsGhJump + ";void;nospot");
		return;
	}
	if (real)
	{
		bot setOrigin(spot);
		// half the time facing within 60 degrees of the target, else any direction
		face = vectorToAngles(target.origin - spot)[1];
		if (randomInt(2) == 0)
			face += randomFloatRange(-60, 60);
		else
			face = randomFloatRange(-180, 180);
		bot setPlayerAngles((0, face, 0));
		bot showToPlayer(target);
		level.rsGhShown = true;
		level.rsGhShownAt = getTime();
		level.rsGhShowMs = 1050 + randomInt(650);   // random show time, the plugin measures 1000 ms
		if (getDvar("rs_gh_stdbg") == "1")   // debug: does the bot hold its stance?
			logPrint("GHSTANCE;" + mode + ";" + bot getStance() + "\n");
	}
	else   // control jump: the body waits out of the world
		bot setOrigin((0, 0, -10000));
	ghostState(level.rsGhJump + ";" + spot[0] + ";" + spot[1] + ";" + spot[2] + ";" + getTime() + ";" + mode);
}

// where the target could look from: the eye, a step left and right, a jump higher, and 0.25 s ahead along the
// movement. Used to choose a spot and, every frame, to hide the ghost before it can be seen
ghostEyes(target, side)
{
	eye = target getEye();
	r = anglesToRight((0, target getPlayerAngles()[1], 0));
	v = target getVelocity();
	e = [];
	e[0] = eye;
	e[1] = eye + (r[0] * side, r[1] * side, 0);
	e[2] = eye - (r[0] * side, r[1] * side, 0);
	e[3] = eye + (0, 0, 24);
	e[4] = eye + (v[0] * 0.25, v[1] * 0.25, v[2] * 0.25);
	return e;
}

ghostSeen(target, o, side)
{
	eyes = ghostEyes(target, side);
	for (i = 0; i < eyes.size; i++)
	{
		r = anglesToRight(vectorToAngles(o - eyes[i]));
		pts = [];
		pts[0] = o + (0, 0, 64);
		pts[1] = o + (0, 0, 40);
		pts[2] = o + (0, 0, 8);
		pts[3] = o + (r[0] * 16, r[1] * 16, 48);
		pts[4] = o - (r[0] * 16, r[1] * 16, -48);
		for (j = 0; j < pts.size; j++)
			if (sightTracePassed(eyes[i], pts[j], false, target))
				return true;
	}
	return false;
}

ghostGuard(target)
{
	bot = level.rsGhost;
	if (!isDefined(bot))
		return;
	o = bot.origin;
	if (distance(target getEye(), o) < 400 || ghostSeen(target, o, 40))
	{
		bot hide();
		level.rsGhShown = false;
		ghostState(level.rsGhJump + ";void;guard");
		ghostNextStance();
	}
}

// stance of the next jump, set while the ghost is hidden
ghostNextStance()
{
	bot = level.rsGhost;
	// always standing: the frozen bot does not hold a crouch
	level.rsGhCrouch = false;
	if (!isDefined(bot) || !isAlive(bot))
		return;
	if (level.rsGhCrouch)
	{   // setStance alone does not hold on the frozen bot
		bot botAction("+gocrouch");
		bot setStance("crouch");
	}
	else
	{
		bot botAction("-gocrouch");
		bot setStance("stand");
	}
}

// head and chest height of the ghost in its stance, the plugin uses the same
ghostHeadZ()
{
	if (level.rsGhCrouch)
		return 46;
	return 62;
}

ghostChestZ()
{
	if (level.rsGhCrouch)
		return 26;
	return 40;
}
