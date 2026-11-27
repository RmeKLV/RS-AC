// ============================================================================
// RS-AC VISIBILITY LOG (anti-cheat, wsad 2026-11-14) - feeds the rs_aimlog CoD4X plugin.
// Guide: D:\Games\cod4x_dev\rs_aimlog\README.md
//
// WHAT: ~10 times a second, for every playing player, which ENEMIES near his crosshair he could actually
// SEE (a sight trace from his eye to the enemy's head or chest passes). Written as the server dvar
// rs_vis_<clientNum> = "3,5,7" (empty = nobody). The rs_aimlog plugin turns changes into VIS records, so
// the analyzer can tell when a player aimed at / tracked an enemy who was HIDDEN behind a wall
// (wallhack). Nothing is shown to anyone; this only writes server dvars.
//
// OFF unless +set rs_vislog 1 (server.cfg). Without the plugin the dvars are simply never read.
// COST: only enemies within 45 deg of the view and 6000 units are traced (the wallhack test only looks at
// enemies near the crosshair), head first, chest only if the head is blocked. Measure in shadow mode.
// GSC never calls the plugin, so this compiles and runs on a server without it.
//
// TEST CHEAT WALL MARKERS (2026-11-19): "rsac testcheat wall <player>" on a TEST server (rs_ac_mode test +
// rs_ac_testcheats 1) makes the plugin set the server dvar rs_tc_wall = "3,7" (those slots). Each of those
// players - and nobody else - sees a red marker over every living enemy's head, also through walls (a waypoint,
// like an objective icon; no developer 1). Empty dvar = no markers; the loop then only reads one dvar per 0.5 s.
// Without the plugin the dvar is never set, so nothing is ever shown.
//
// SCREENSHOT CODE (2026-11-20): when the plugin asks a player's game for a screenshot it sets the server dvar
// rs_ss_code = "4:37,9:52" (slot:R, R = 10-99, new for every request) for ~8 s. That player - nobody else - sees
// a small number R*1000 + k in the top right, k = server frames (50 ms) since the request. So the picture says
// which request it answers (R) and how late it was taken (k). An old / prepared picture has no number or a wrong
// R. rs_ss_ok_<slot> = R once shown, so the plugin knows the mod is installed. Empty dvar = one read per 0.05 s.
// ============================================================================

// GHOST TEST (2026-11-26, wsad: "just make it work and catch out players"): the plugin may test one player at a
// time. This file then owns ONE bot - the ghost - that only the tested player's game is told about: frozen, no
// damage, no collision, always behind cover, jumping to random hidden spots. A clean player cannot know where it
// is; a wallhack / aimbot reads it and the aim follows. Plugin -> here: rs_gh_want "1" (keep the bot connected),
// rs_gh_name (its name), rs_gh_cmd "<seq>;<target slot>;<team>;<jump n>;<r|s>" (r = show to him, s = sham: same
// spot rules, shown to nobody), "" = stop. Here -> plugin: rs_gh_gsc (heartbeat), rs_gh_slot, rs_gh_state
// "<seq>;<n>;<x>;<y>;<z>;<time>;<r|s>" / "<seq>;<n>;void;<why>" / "<seq>;off". Without the plugin nothing is set,
// so nothing ever happens. Spec: RS-AC_repo/docs/superpowers/specs/2026-11-26-ghost-entities-design.md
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
		return false;   // the ghost is nobody's real enemy (ghost test)
	// VPS 11-20: a player can be alive + playing while the engine has no model for him (after a spawn, some mod
	// states) - getTagOrigin("j_head") then threw "entity has no model defined" even with b.model set. So no bone
	// lookups at all any more: head = getEye() (needs no model), chest = halfway down to his feet.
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

// write the dvar only when the list changed (it was rewritten 10x a second for every player)
visSet(s)
{
	if (isDefined(self.rsVisLast) && self.rsVisLast == s)
		return;
	self.rsVisLast = s;
	setDvar("rs_vis_" + self getEntityNumber(), s);
}

// ---- test cheat wall markers (see the header) ----
wallMarkLoop()
{
	level endon("game_ended");
	level.rsTcWallWas = false;
	for (;;)
	{
		s = getDvar("rs_tc_wall");
		players = level.players;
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

// one marker per living enemy, at most 12 (client hud elements are few); markers of gone / dead enemies go away
wallMarkUpdate(players)
{
	if (!isDefined(self.rsTcMarks))
		self.rsTcMarks = [];
	seen = [];
	count = 0;
	for (j = 0; j < players.size && count < 12; j++)
	{
		b = players[j];
		// test cheat = a wallhack: it marks the ghost too, but only while the ghost is shown to this player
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

// rs_tc_wall_marks = markers shown right now (all testers) - so an admin / the rig can check it works (rcon)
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

// ---- screenshot code (see the header) ----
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
				h.y = 30;		// under the RS mod money counter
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

// ---- ghost test (see the GHOST TEST header) ----

ghostLoop()
{
	level endon("game_ended");
	level.rsGhost = undefined;
	level.rsGhSeq = "";
	level.rsGhJump = -1;
	level.rsGhShown = false;
	level.rsGhTarget = undefined;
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
			setDvar("rs_gh_gsc", now);
			lastBeat = now;
		}
		want = getDvar("rs_gh_want") == "1";
		if (!isDefined(level.rsGhAdopted))
			continue;   // ghostAdopt first: never a second bot beside the one a round restart left behind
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
		n = int(t[3]);
		if (n != level.rsGhJump)
		{
			level.rsGhJump = n;
			ghostJump(target, getSubStr(t[4], 0, 1) == "r", t[4] == "rw" || t[4] == "sw");
		}
		else if (level.rsGhShown && getTime() - level.rsGhShownAt > level.rsGhShowMs)
		{   // the plugin measures 1000 ms after a jump - shown a little longer, random (11-27: no fixed rhythm)
			level.rsGhost hide();
			level.rsGhShown = false;
			ghostNextStance();
		}
		else if (level.rsGhShown)
			ghostGuard(target);
		if (level.rsGhShown && isDefined(level.rsGhost) && ghostTouchesTrigger(level.rsGhost))
		{   // rig 11-26 koth: the hill moves onto a spot that was clean at jump time - never stand in a zone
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

ghostState(s)
{
	setDvar("rs_gh_state", level.rsGhSeq + ";" + s);
}

ghostConnect()
{
	name = getDvar("rs_gh_name");
	if (name.size < 3)
		name = "[BOT]Player";   // CoD4x master server rule: bots carry the [BOT] prefix
	bot = addtestclient(name);
	if (!isDefined(bot))
		return;
	level.rsGhost = bot;
	bot.rsGhReady = false;
	bot thread ghostWaitReady();
}

// the bot needs a few frames to become a client; until then the plugin is told -1
ghostWaitReady()
{
	self endon("disconnect");
	for (i = 0; i < 100 && !isDefined(self.pers); i++)
		wait 0.05;
	wait 0.5;
	if (!isDefined(level.rsGhost) || level.rsGhost != self)
		return;
	self.pers["rsGhost"] = true;   // survives round restarts (map_restart keeps clients, resets this script)
	self ghostTake();
}

ghostTake()
{
	self endon("disconnect");
	self.rsGhReady = true;
	self ghostToSpectator();
	setDvar("rs_gh_slot", self getEntityNumber());
	self waittill("disconnect");
	level.rsGhost = undefined;
	setDvar("rs_gh_slot", "-1");
}

// a round / game ends (S&D: before every round restart): the ghost goes back to spectator at once, so the
// restart never spawns it on a team as a real player (no endon: this must run exactly when the game ends)
ghostEndWatch()
{
	level waittill("game_ended");
	if (level.rsGhSeq != "")
		ghostRelease();
}

// rig 11-26: after a round restart (S&D) the old ghost bot is still connected but this script starts from zero -
// adopt it (one ghost only, extras are kicked) instead of leaving it as an orphan and adding a new one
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
			kick(p getEntityNumber());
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
		kick(bot getEntityNumber());
}

// alive on the target's enemy team, by the raw spawn() only: the gametype's spawn / alive bookkeeping never sees it
ghostSpawn(team, target)
{
	bot = level.rsGhost;
	if (!isDefined(bot))
		return;
	if (team == "enemy")   // the plugin asks for "his enemy": the other side of his team (FFA: any side)
	{
		team = "allies";
		if (isDefined(target.pers["team"]) && target.pers["team"] == "allies")
			team = "axis";
	}
	if (team != "allies" && team != "axis")
		team = "allies";
	bot hide();
	// pers["team"] too: the gametypes' spawn logic reads distSum[player.pers["team"]] for every playing player
	// (rig 11-26: "spectator" there threw thousands of errors in war/dom/koth/sab/kc). ghostEndWatch puts it
	// back to spectator at every round / game end, so a round restart never respawns it as a real player.
	bot.pers["team"] = team;
	bot.team = team;
	bot.touchTriggers = [];   // rig 11-26 koth: a hill that appears on its spot reads this (normal spawns set it);
	                          // without it that zone's script died for the round. ghostLoop moves it out next frame.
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
	self.health = 0;   // rig 11-26 koth: isAlive() is health > 0 - a spectator with 100 counted as alive "spectator"
	self show();   // clears the one-player mask: a later spawn is never left hidden (spike 11-26)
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

// a spot 300-1200 units away, 45-150 deg off his view, >= 25 deg from every real enemy (and anyone firing near),
// on the floor he stands on, and hidden: sight traces to its head and chest both blocked. undefined = none found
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
			wait 0.05;   // spread the traces over frames (no hitch); the ghost is hidden meanwhile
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
		dist = randomFloatRange(450, 1800);   // the guard hides it within 400 units; 11-27 wider (random distances)
		f = anglesToForward((0, yaw, 0));
		top = target.origin + (f[0] * dist, f[1] * dist, 70);
		tr = bulletTrace(top, top - (0, 0, 200), false, target);
		if (tr["fraction"] >= 1)
			continue;
		spot = tr["position"];
		dz = spot[2] - target.origin[2];
		if (dz > 120 || dz < -120)
			continue;
		if (ghostSeen(target, spot, 90))   // deep cover: hidden even two steps to either side (wsad 11-26)
			continue;
		// the bot must fit there (not inside a wall): a player-sized box trace from just above the floor
		if (!sightTracePassed(spot + (0, 0, 70), spot + (0, 0, 10), false, target))
			continue;
		if (!ghostRoomy(spot))   // wsad 11-26: saw its body / gun poke through a killhouse wall it stood against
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

// WALL spot (11-26, the real mayhembot DLL): its aimbot takes any enemy inside its FOV circle that is visible OR
// behind a wall the current gun shoots through (the game's own trace, then its bullet-penetration check). So: in
// view (3-30 deg from the crosshair; 3-6 = near band), hidden from all 5 eyes, behind ONE thin wall of a material bullets go through.
// The server cannot run the client's penetration code - this is a cautious stand-in: when unsure, no spot (fewer
// tests, never a false proof). undefined = none found.
ghostSpotWall(target)
{
	eye = target getEye();
	view = target getPlayerAngles();
	fwd = anglesToForward(view);
	maxThick = ghostPenDepth(target);
	if (maxThick <= 0)
		return undefined;   // a gun that does not shoot through walls (shotgun, grenade, knife ...)
	avoid = ghostEnemyYaws(target);
	for (t = 0; t < 40; t++)
	{
		if (t % 8 == 7)
		{
			wait 0.05;   // spread the traces over frames (no hitch); the ghost is hidden meanwhile
			if (!isDefined(target) || !isAlive(target))
				return undefined;
		}
		side = 1;
		if (randomInt(2) == 0)
			side = -1;
		// near first, wide only when no near spot was found (rig 11-27 GHJUMP: near jumps caught the 6-deg aimbot 5/5 and
		// the 35-deg one 11/13, but a 50/50 split gave only 7 near of 20 wall jumps - too few to prove a small FOV)
		if (t < 28)
			yaw = view[1] + side * randomFloatRange(3, 6);   // 11-27 near band: small-FOV aimbots (plugin: 0.75 deg rule)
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
		{   // wall-first (rig 11-26: random points found a wall spot for only ~1 jump in 3): the first wall of a
			// material bullets go through along this direction, the spot just behind it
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
		head = spot + (0, 0, ghostHeadZ());   // 11-27: stand or crouch
		d = vectorNormalize(head - eye);
		cosA = vectorDot(fwd, d);
		if (cosA > 0.99863 || cosA < 0.86603)   // 3-30 deg from the crosshair, in 3D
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

// directions of all living real enemies (spots never go where he has a reason to look)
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

// how thick a wall his current gun goes through (units); 0 = none. Generous on purpose: if the cheat rates the wall
// as not penetrable it just does not react - a miss, never a false proof. Too strict = almost no WALL spots (rig).
ghostPenDepth(target)
{
	w = target getCurrentWeapon();
	if (!isDefined(w) || w == "none" || w == "")
		return 0;
	c = weaponClass(w);
	if (c == "rifle" || c == "mg")
		return 40;   // rig 11-26: 10 and 24 rejected most killhouse wood - generous is safe: an overrated wall only gives misses
	if (c == "smg" || c == "pistol")
		return 20;
	return 0;
}

// exactly one wall between eye and p, thinner than maxThick, of a material bullets go through
ghostThinWall(eye, p, maxThick, target)
{
	a = bulletTrace(eye, p, false, target);
	if (a["fraction"] >= 1)
		return false;   // nothing in between: he could see it
	b = bulletTrace(p, eye, false, undefined);
	if (b["fraction"] >= 1)
		return false;
	thick = distance(a["position"], b["position"]);
	if (thick > ghostMatDepth(a["surfacetype"], maxThick) || thick > ghostMatDepth(b["surfacetype"], maxThick))
		return false;   // too thick, a second wall, or a material bullets stop in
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
	return 0;   // concrete, brick, rock, dirt, asphalt, ... : stops bullets
}

// free space all around: 48 units in 8 directions at chest and head height (arms and the gun stick out of the
// player box; a spot against a thin wall showed them on the other side)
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
		mode += "c";   // the plugin measures to the crouched head / chest (shams too: same stance draw)
	// rig 11-26: a player-sized body standing in a trigger TOUCHES it - it picked up the sab bomb and stood in dom /
	// koth zones (script errors in _gameobjects / koth / Bot Warfare). A spot where it would touch any trigger is
	// rejected; the body is moved there to test, and parked out of the world again if no clean spot is found.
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
		// 11-27 fewer tells: not always facing him - half the time within 60 deg of him, else any direction
		face = vectorToAngles(target.origin - spot)[1];
		if (randomInt(2) == 0)
			face += randomFloatRange(-60, 60);
		else
			face = randomFloatRange(-180, 180);
		bot setPlayerAngles((0, face, 0));
		bot showToPlayer(target);
		level.rsGhShown = true;
		level.rsGhShownAt = getTime();
		level.rsGhShowMs = 1050 + randomInt(650);   // 11-27: random show time (the plugin measures 1000 ms)
		if (getDvar("rs_gh_stdbg") == "1")   // rig: does setStance hold on the frozen bot?
			logPrint("GHSTANCE;" + mode + ";" + bot getStance() + "\n");
	}
	else   // sham: nothing stands there at all - the body waits out of the world (rig 11-26: server-side bots saw it)
		bot setOrigin((0, 0, -10000));
	ghostState(level.rsGhJump + ";" + spot[0] + ";" + spot[1] + ";" + spot[2] + ";" + getTime() + ";" + mode);
}

// every frame while shown: if he could see it (head, chest or feet) or is within 250 units, hide it at once
// wsad 11-26 in game: saw the ghost for about a second once. His game runs ahead of the server (prediction, ping)
// and a shoulder past a corner was never traced. So "could he see it" now looks from 5 eyes - his eye, one step
// left / right, a jump higher, and 0.25 s ahead along his movement - to 5 body points incl. both shoulders.
// Used for the spot choice AND the per-frame guard: the ghost hides before he can get a look, not after.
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

// 11-27 fewer tells: the next jump's stance, set while it is hidden (the stand / crouch change takes a moment and is
// never seen). Stand 7 in 10, crouch 3 in 10; never prone (too low and long for the behind-the-wall checks).
ghostNextStance()
{
	bot = level.rsGhost;
	// rig 11-27: OFF - the frozen bot stays standing with setStance AND botAction("+gocrouch") (getStance "stand"
	// on every jump), and a 'c' jump measured to a crouched head that was not there. Follow-up: try it with
	// freezeControls(false) and no movement keys; switch back on only when GHSTANCE shows "crouch".
	level.rsGhCrouch = false;
	if (!isDefined(bot) || !isAlive(bot))
		return;
	if (level.rsGhCrouch)
	{   // rig 11-27: setStance alone did not hold on the frozen bot (getStance stayed "stand") - hold the key too
		bot botAction("+gocrouch");
		bot setStance("crouch");
	}
	else
	{
		bot botAction("-gocrouch");
		bot setStance("stand");
	}
}

// head / chest height of the ghost in its stance (the plugin uses the same: 'c' in the jump mode)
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
