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
// ============================================================================

init()
{
	precacheShader("waypoint_kill");
	level thread wallMarkLoop();
	if (getDvarInt("rs_vislog") != 1)
		return;
	level thread visLoop();
}

visEnemy(a, b)
{
	if (b == a || !isAlive(b) || b.sessionstate != "playing")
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
				head = b getTagOrigin("j_head");
				to = head - eye;
				d = length(to);
				if (d > 6000 || d < 1)
					continue;
				// within 45 deg of the view (cos 45 = 0.707)
				if (vectorDot(fwd, to) < 0.707 * d)
					continue;
				if (sightTracePassed(eye, head, false, a) || sightTracePassed(eye, b getTagOrigin("j_spineupper"), false, a))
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
		if (!isDefined(b) || !visEnemy(self, b))
			continue;
		key = "e" + b getEntityNumber();
		seen[key] = true;
		count++;
		pos = b getTagOrigin("j_head") + (0, 0, 12);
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
