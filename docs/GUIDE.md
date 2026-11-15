# RS-AC — aim recorder and cheat detector for the RS CoD4X server

A server-side anti-cheat for the RS sniper server. It does **not** touch players' PCs and needs nothing from them.
It watches what every player's game sends to the server, looks for aim that **no human hand can produce**, and
privately tells admins. It never bans and never kicks: **a person always makes the decision.**

> Status (2026-11-15): v2.1. The VPS ran v1.1 in shadow mode first; this guide describes v2.1.
> New in v2.0: the plugin sees **where every bullet really goes** (section 2c), new admin test tools that draw
> the real hitboxes and every bullet in your game, and a record of which client each player runs (section 2d).
> New in v2.1: the plugin checks every player's program + DLL list by itself and flags cheat tools, odd DLL places,
> rare and mid-game DLLs (section 2d, "Smarter lists").

---

## 1. Why a plugin (and not a GSC script)

A GSC script only sees a player's view angles once per server frame — **20 times a second**. A player's game
sends the server its aim with **every frame it draws** (125, 250, 1000 times a second). Aimbot snaps and silent
aim happen *between* those 20 samples, so a GSC-only checker cannot see them (this is why earlier GSC
attempts failed). CoD4X lets a **server plugin** see every single input command (`OnClientMoveCommand`), so
the plugin sees exactly what the server uses to fire each shot.

## 2. What it detects

Every test looks for the **impossible**, not for "better than average". Skill (good or bad) cannot trip them.
All tests work on real time (milliseconds), so a 60 fps and a 1000 fps player are judged the same way;
thresholds scale with each player's time between commands.

### Live tests -> instant alert (one clear moment is enough to look at the demo)
| Test | What it means | Why a human can't do it |
|---|---|---|
| **SILENT** aim | At the exact command of a shot the aim is off from both the command before and after, which agree with each other | A hand can't leave and come back within one frame |
| **SILENTHB** - silent-aim KILL on the real hitbox (v1.8, Linux server) | On every bullet kill, inside the shot (antilag still active) the plugin runs the **engine's own hitbox trace**: the shot angles must hit the victim; the view of the command BEFORE the shot (what he saw) is traced too, and if it misses, the exact distance to the hitbox edge is measured. Off the real hitbox before, on it for the shot, back off it after = the bullet hit something he was not aiming at | The server only traces along the shot command's angles: silent aim has to put that one command on the hitbox while the screen stays off it |
| **SNAP** ("teleport from rest") | The aim is still for 100 ms (v2.0: was only the one command before - a false alert on wsad at 1000 fps, 11-15), then lands exactly on a head in one command, and stays on it | A hand always speeds up first |
| **LOCK** (v1.4) | While a head moves across the screen, the aim error stays near zero for `rs_ac_lock_ms` (500 ms) in one run | Human tracking always jitters (best human run measured: ~24 ms) |
| **WALLHACK** (v1.4) | Crosshair within 3 deg of a moving enemy who is behind a wall (not visible now nor in the last 300 ms), `rs_ac_wh_sec` (5) seconds per map in 2+ separate moments | Sound gives a direction, not a head's width on a moving target for seconds |

### Scores over all games -> `aimlog_top` (v1.5; never an alert on its own)
A careful wallhacker never puts the crosshair *on* someone through a wall: he keeps them in view and pre-aims
where they will appear. Per moment that looks like a good player; it only shows **statistically**.
| Score | What it counts |
|---|---|
| **Pre-aim at reveal** | Each time an enemy becomes visible after 2+ s hidden: was the crosshair already within 5 deg of his head? Split by whether the enemy was **audible** (footsteps: moving, standing, within 1500 units; or he fired in the last 2 s - heard map-wide and on the radar) or **silent** (standing still, crouched, prone, far). Compared with all players **on the same map** (`maps.txt`), so small maps where everyone pre-aims more cancel out: `z` = how far above the map's normal he is. **z > 3 on silent enemies** = he keeps finding people he could not see or hear |
| **In view** | Seconds a hidden, silent, moving enemy stays 3-20 deg beside the crosshair while the view moves with him |
| **Hidden tracking** | The live wallhack test's seconds, per hour |
| **Alerts** | Live silent / snap / wall / lock alerts |
| **Flick-shot timing** (v1.7, data only) | For every headshot kill where the crosshair was flicking (>= 60 deg/s) onto the head: how many ms between the crosshair entering the head and the shot. A **triggerbot** fires the instant it touches: nearly every flick-hit lands in the "<= 10 ms" bin; humans spread out. Shown in `aimlog_player` / `aimlog_top`, **not** in the sus number until real data shows where humans are |

**Spectators are never judged (v2.0).** A spectator who follows someone gets a full copy of that player's state (position, aim, alive) - the plugin skips every client who is not playing with his OWN state, so an admin spectating a cheater never collects the cheater's alerts (tested 11-15: 0 alerts on wsad spectating snap bots, 28 on the bots).

**One event never convicts anyone.** Scores are keyed by **Steam ID** (v1.9; falls back to the CoD4X player ID):
name changes don't reset them, and neither does switching clients - the CoD4X player ID is different on CodTV
and on the CoD4X client (tested 11-14), the Steam ID is not and only
rank players with 10+ minutes alive. Wallbangs, lucky noscopes and good reads happen to honest players - only a
pattern over many encounters stands out. Everything is a reason to **watch the demo**, never a verdict.

## 2c. Where every shot goes (v2.0, Linux server)

Up to v1.9 the plugin only saw a shot when it **killed** someone, and it used the shot command's angles. The
bullet itself is different from those angles: the server adds the weapon's random **spread**, scope **sway** and
kick. Then it traces the bullet against the hitboxes, rewound to the shooter's time (antilag).

CoD4X's server has one C function in the middle of that engine code: `G_DebugBulletImpact(attacker, start, end)`.
It runs for **every bullet and every pellet**, with the spread already added, while antilag is still active.
The plugin takes over that one function on the Linux server: it writes a 5-byte jump at the start, after checking
the bytes match this server build, and puts the bytes back on `unloadplugin`. Tested on the VPS binary: no crash
through bullets, unload and reload mid-fight, or drawing. So for **every bullet, hit or miss**, it knows:

| | |
|---|---|
| the bullet's real path | what it hit: player + **hitbox part**, the world, or nothing, and how far away |
| the shot command's angles | where the server aimed before the spread was added |
| the view one command before and one after | what was on his **screen** |

New tests from this (each is decided at the command after the shot):
| Test | What it means |
|---|---|
| **SILENTHB** now on **every hit**, not only kills | The bullet hit an enemy's hitbox. The same bullet fired from his **screen view** would miss that hitbox by `X` deg. His view came back to that screen view after the shot. Hip-fire hits now count too, because the real spread is known. The screen view gets the same spread and sway as the bullet before it is compared (`same_offset`), so normal scope sway is never counted as "off" |
| **NOSPREAD** (new) | The weapon had real spread (>= 0.75 deg), but the bullet still landed on his screen's crosshair (within 20% of the spread). This works because only the shot command was turned the other way by about the spread. A no-spread cheat does exactly this: it works out the server's random spread and turns that one command against it. A human's spread never cancels itself out. Hip fire only (scoped sniper spread is ~0) |

These tests only look for the impossible. Normal good aim cannot trip them.

## 2d. Which client a player runs, DLL lists, screenshots (v2.0, researched + tested live 11-15)

Research on wsad's PC: disassembly of the official CoD4X client (`cod4x_021.dll`), CodTV's client
(`codtv_100.dll`, built from CoD4X's public client source) and the server's closed `steam_api.so`. Then a live test:
wsad joined the VPS's Linux server binary (WSL) with CodTV 21.4 and the official CoD4X 21.8.

**Screenshots work on BOTH clients (tested).** CodTV and the official client have the same screenshot handler. Both
pictures arrived (full 1920x1080 with HUD) - it just takes **35-50 s**: the server waits for the client's next move,
then ~190 KB come through the game's slow reliable channel. The 11-14 "CodTV never answers" was this delay.
Both clients refuse while the game window is not active (alt-tab, minimized): the server console then prints
`Client reported game is not active. Window not in foreground. No screenshot taken`. The plugin now waits 2 minutes
before it logs `NO screenshot answer`. A player who is always "not active" while playing is suspicious in itself.

**DLL lists: were broken on the SERVER, now work on both clients (tested).** Two server-side faults:
1. the server's `steam_api.so` sends the request as command `0x35448` - the clients listen for `0x37882`
   (`0x35448` is the id of the client's REPLY), so every client ignored it. The plugin sends the request with the
   right id itself (`SAPI_SendReliableServerCommand`).
2. the clients' reply arrives, but `steam_api.so` never passes it on (no `OnModuleLoaded`). The plugin takes over
   the thin engine wrapper `SV_SApiProcessModules` (5-byte jump, bytes checked, restored on unload), reads the
   reply, then hands it on unchanged.

What the client sends (decoded from real replies): `[0][u16 count]`, then `count` x `[u16 len][u32 value][string]`:
- every **process running on his PC** (value 0) - 266-272 on wsad's PC
- every **module loaded in the game** (130-137), starting with `iw3mp.exe`, with its full path. The u32 value
  is NOT a file checksum: it is a memory address in the client (neighbouring DLLs differ by a few bytes), so
  DLLs are identified by **path**.
Saved per player as `aimlog/modules/<player id>.txt` (latest list); a summary line goes to `aimlog/clients.log`.
wsad's CodTV list shows exactly what is inside his game: CodTV's DLLs, the game folder's `d3d9.dll` (DXVK),
OBS's capture hook, RivaTuner, the Steam overlay, Windows Defender. A cheat DLL injected the normal way
(LoadLibrary) appears there with its path. Not visible: a manually mapped DLL, or external hardware (DMA cheats
such as Cod4DMA); and the client builds the list, so a cheat that patches the client can lie.
- `aimlog_client <slot> modules` asks now; `set rs_ac_modules 1` asks every player 20 s after he joins.
- **Privacy:** the process list shows every program a player runs. Keep `aimlog/modules/` admin-only.
  The plugin cannot do anything on a player's PC: the client builds the list itself, the server only reads it.

### Smarter lists (v2.1): the plugin reads every list itself
Admins no longer read ~400 lines per player. Each list (20 s after joining, **every 10 minutes while he plays**,
and **right after every alert**) is checked and every item gets flags:

| Flag | Means | Admin message? |
|---|---|---|
| `BAD` | a known cheat / debug / injector tool (Cheat Engine, x64dbg, Process Hacker, `*injector*`, Xenos, kdmapper, ...) | yes |
| `ODD` | a DLL in the game loaded from Temp, Downloads, Desktop, Documents, or with no path | yes |
| `NEW-AT-ALERT` | a DLL that was not in his earlier lists this visit, found in the list taken right after an alert | yes |
| `NEW` | a DLL loaded mid-game (not in his earlier lists this visit) | no (log) |
| `PROXY` | a game-folder DLL with an injection name (`d3d9.dll`, `dinput8.dll`, `version.dll`, ...). DXVK / ReShade use these too | no (log) |
| `GAMEDLL` | any other unknown DLL in the game folder | no (log) |
| `RARE` | almost nobody else has it (<= `rs_ac_mod_rare` players, once >= `rs_ac_mod_minplayers` players are recorded) | no (log) |

Admin messages need `rs_ac_alerts 1`, max one per player per 2 minutes. The suspicion score is NOT changed by
these flags (not proven on real players yet). What the lists cannot see: manually mapped DLLs, kernel cheats,
DMA hardware - the aim tests cover those.
- `aimlog/modrules.txt` (written with defaults on first run, then yours to edit): one rule per line,
  `bad <pattern>`, `ok <pattern>`, `proxy <pattern>`, `*` = anything, `#` comments. Paths are written short:
  `%game%` = game folder, `%client%` = CoD4X/CodTV folder, `%user%` = `c:\users\<name>`, `%win%` = `c:\windows`,
  `#` = a version-number folder. `ok` items are never flagged or RARE (Windows, Steam, OBS, RivaTuner, Discord,
  NVIDIA/AMD, Defender, PunkBuster, the game's own DLLs). `bad` wins over everything. Changes apply at the next map.
- `aimlog/modules_db.txt`: how many recorded players have each item (for RARE). Saved every 10 s when changed.
- `aimlog/modflags.log`: every flag, one line each (`time;map;name;pid;steam;FLAG;item;detail`), once per player
  per item per visit. Kept forever (small).
- `aimlog_modules <slot|id> [all]`: his flagged items with how many players have each; `all` = whole list.
- `aimlog_modfind <text>`: search every stored list. One cheater caught -> `aimlog_modfind his.dll` shows who else has it.
- `aimlog_player` shows one line: his flag counts and when the list was taken.
- `aimlog_modtest <slot> <file>`: test servers only (`set rs_ac_modtest 1`): feeds a saved reply as that player's.

**Tested 2026-11-15:** 12 unit tests (wsad's two real lists: no BAD/ODD, only `d3d9.dll` PROXY = DXVK;
a generated cheater list: every flag right; truncated replies; rarity over 40 players; the 8192-item cap) and 20
checks on the VPS's server binary. Live with wsad on CodTV 21.4: his list came 24 s after joining (BAD 0, ODD 0,
PROXY 1); `aimlog_testalert` made his client send a fresh list within seconds ("at alert", nothing new); a
cheater list fed after an alert gave BAD + ODD + PROXY + GAMEDLL + 3 NEW-AT-ALERT and the private
`[RS-AC] wasd: 4 suspicious item(s) in his game: cheatengine-x86_64.exe (BAD)` message reached him in game.

**Which client:** every join is logged with the client version (`xver`: CodTV 21.4, official 21.8) and protocol
(`aimlog/clients.log`); `aimlog_client <slot>` shows them with his full userinfo.

## 3. Who sees what (admins only)

- Nothing is ever shown to normal players: no public chat, no scoreboard, no menu.
- **Admins** are: the player / Steam IDs listed in `aimlog/admins.txt`, **or** anyone whose CoD4X admin power
  allows the command `aimlog_admin` (power 80+).
- Messages (only when `rs_ac_alerts 1`):
  - **Instant alert** to online admins, max one per suspect per 2 minutes:
    `[RS-AC] PlayerX: WALLHACK 5.0 s hidden tracking (silent 0 snap 0 wall 1 lock 0) 14:02`
  - **Digest** every 15 minutes (`rs_ac_digest_min`): suspects online with 2+ hits this visit.
- Every hit is written to `aimlog/alerts.log` (time, map, level time, name, player ID, steam ID, test, size,
  target) — the **evidence list**: an admin checks the demo at that moment before deciding anything.
- `aimlog_top` (rcon) ranks players over all their games, any time.
- **Known suspect joins** (v1.6, with `rs_ac_alerts 1`): when a player whose saved score is `rs_ac_join_sus` (5)
  or more joins, online admins get `[RS-AC] known suspect: PlayerX slot 4 (sus 7.2: wall 12 s/h, in view 64 s/h,
  ...)`, so someone can spectate him. An admin who joins gets the list of known suspects online.
  A known suspect is also **recorded from his join** (`demos/RSAC_<map>_<name>_KNOWN_...`), every map until he leaves.
- **Verdicts** (v1.7): after watching a demo an admin records the decision - `aimlog_clear <slot|id>` (legit:
  no more known-suspect notes or demos, hidden in `aimlog_top`; live alerts still work) or
  `aimlog_mark <slot|id> cheater` (announced and recorded whenever he joins). These labels are also the
  training data for tuning the tests on real players.
- Planned later, only once proven: a private admin Discord channel (webhook).

## 3b. B3 safety (read this first, LeXuSXV)

B3 broke twice before: from the engine **script-command** system (`addscriptcommand` / `CodeCallback_ScriptCommand`,
July) and from the dev-rig commands in the shipped mod (10-19). RS-AC uses **neither**:
- The mod part (`crazy/_aclog.gsx`) only **writes server dvars** (`rs_vis_<n>`). No chat commands, no script-command
  callback, no `addscriptcommand`. It does nothing unless `rs_vislog 1`.
- The plugin adds **0 GSC functions / methods** (checked with `plugininfo rs_aimlog`) and only **server console / rcon**
  commands (`aimlog_*`, list in section 5) - the same kind as CoD4X's own `status` / `record`,
  registered exactly like the `b3hide` plugin already running next to B3. B3's `!` chat commands never touch them.
- v2.0 takes over **one** engine function, `G_DebugBulletImpact`. Its only job in CoD4X is the `g_debugBullets`
  cvar, which still works (a red star at the impact). The plugin only reads the bullet; it never changes
  where a bullet goes or how much damage it does. If the server build is different, the plugin leaves it alone
  and prints `shot tracing off`. `unloadplugin rs_aimlog` puts the original bytes back.
- Admin alerts are private server commands to one player: they are **not** written to games_mp.log, which B3 reads.

**Rollback in one step:** remove `loadplugin rs_aimlog` from server.cfg (or `unloadplugin rs_aimlog` in the console)
and `set rs_vislog 0`. Nothing else in the mod or in B3 depends on it.

## 4. Files and folders

Everything lives in **`<fs_homepath>/aimlog/`** and **`<fs_homepath>/demos/`**
(VPS: `/home/cod4x/.callofduty4/`, local test server: the server folder). **The plugin cleans both folders
itself at every map change (v1.3) - no cron, no Python needed.**

| File | What | Kept |
|---|---|---|
| `aimlog/aim_<map>_p<port>_<id>.bin` | raw recording of one map (all players) | 2 days (`rs_ac_keep_days`) |
| `aimlog/aim_..._A.bin` | a map that had an alert (renamed when it ends) | 14 days (`rs_ac_keep_alert_days`) |
| `demos/RSAC_<map>_<name>_<TEST>_<mm>m<ss>s_0000.dm_1` | **suspect demo**: started at a player's first alert in a map, only him | 14 days |
| `demos/RSAC_..._info.txt` | who, IDs, which test, when | 14 days |
| `screenshots/RSAC_<map>_<name>_<TEST>_<mm>m<ss>s_0000.jpg` | **suspect screenshot** (v1.9): his screen at his first alert in a map - wallhack boxes, ESP names and chams are drawn there unless the cheat hides itself. Official CoD4X and CodTV both answer while the game window is active (section 2d) | 14 days |
| `demos/demo_<steam>_N.dm_1` | only if `sv_autodemorecord 1` (every player) | 2 days |
| `aimlog/alerts.log` | evidence list, one line per hit | **forever** (small, never touched) |
| `aimlog/scores.txt` | per-player scores over all games (v1.5) | forever (~200 bytes per player) |
| `aimlog/maps.txt` | per-map pre-aim baseline (v1.5) | forever (tiny) |
| `aimlog/clients.log` | (v2.0) per visit: client version + protocol; every screenshot answer or no-answer; module-list summaries | forever (small) |
| `aimlog/modules/<steam id>.txt` | his latest process + game module list with flags (section 2d; file name = steam id, else player id) - admin-only, private data | overwritten per list |
| `aimlog/modrules.txt` | (v2.1) bad / ok / proxy rules for the lists (section 2d) | you edit it |
| `aimlog/modules_db.txt` | (v2.1) how many players have each program / DLL (RARE) | grows, max 8192 items |
| `aimlog/modflags.log` | (v2.1) every list flag: BAD, ODD, PROXY, GAMEDLL, RARE, NEW, NEW-AT-ALERT | forever (small) |
| `aimlog/admins.txt` | admin IDs: Steam ID, CoD4X player ID or GUID, `# comment` allowed | you edit it |

**Size cap:** `rs_ac_max_mb` (3000) over aimlog + demos together: oldest first, files without an alert before
files with one. Files written in the last 10 minutes are never touched. Rough sizes: ~35 MB per busy
10-minute map; a suspect demo ~1 MB per minute. `alerts.log`, `scores.txt`, `maps.txt`, `admins.txt` and
anything that is not `aim_*` / `demo_*` / `RSAC_*` are never deleted.

Recording format: 36-byte records — MAP, CMD (angles, fire, ADS, position, eye height), KILL (hit location),
NAME, ID (player + Steam ID), VIS (who can see whom), ALERT, TEAM. Full layout at the top of `main.c`.

## 5. Settings and commands

**All of these work live by rcon** (`rcon set <dvar> <value>`), no restart, and also as `set ...` lines in
`server.cfg`. A value set by rcon is lost at a server restart; put it in `server.cfg` to keep it.

### On/off switches
| Dvar | Default | Meaning |
|---|---|---|
| `rs_ac` | 1 | **master switch.** 0 = the whole anti-cheat idle: nothing judged, recorded or sent. 1 = back on at once |
| `rs_ac_record` | 1 | 0 = no `aim_*.bin` recordings (live tests, alerts, scores and `alerts.log` keep working) |
| `rs_ac_alerts` | 0 | 0 = **shadow mode** (log only); 1 = private messages to online admins |
| `rs_ac_demo` | 1 | suspect demos: a player's first alert in a map starts a server demo of him only |
| `rs_ac_ss` | 1 | suspect screenshot at a player's first alert in a map (CoD4X `getss`) |
| `rs_ac_clean` | 1 | the plugin's own cleanup at every map change (0 if a cron job does it instead) |
| `rs_vislog` | 0 | 1 = the GSC visibility logger runs (`crazy/_aclog.gsx`); needed for WALLHACK + the scores. Read at map load |
| `sv_autodemorecord` | 0 | CoD4X built-in: demo of **every** player (~1 GB/hour). Not needed any more - suspect demos replace it |

### Tuning
| Dvar | Default | Meaning |
|---|---|---|
| `rs_ac_lock_ms` | 500 | LOCK alert: one locked-on run this long (humans: ~24 ms) |
| `rs_ac_wh_sec` | 5 | WALLHACK alert: seconds of hidden tracking per map (then every +10 s) |
| `rs_ac_keep_days` | 2 | days to keep recordings / demos without an alert |
| `rs_ac_keep_alert_days` | 14 | days to keep recordings / demos with an alert |
| `rs_ac_max_mb` | 3000 | size cap for aimlog + demos together |
| `rs_ac_top_min` | 10 | minutes alive before `aimlog_top` ranks a player (and before he can be a "known suspect") |
| `rs_ac_join_sus` | 5 | saved score from which a joining player is announced to admins as a known suspect |
| `rs_ac_joinnote` | 1 | 0 = no known-suspect notes (they also need `rs_ac_alerts 1`) |
| `rs_ac_digest_min` | 15 | minutes between admin digests (only with `rs_ac_alerts 1`) |
| `rs_aimlog_full` | 0 | 1 = record every command (tests only - big files). Read at map load |
| `rs_ac_bots` | 0 | 1 = also judge bots (test rig only) |
| `rs_ac_hbdebug` | 0 | 1 = one console line per hitbox-checked kill (on / how far off the real hitbox) |
| `rs_ac_modules` | 0 | 1 = ask every player for his program + DLL list (20 s after joining, every `rs_ac_modules_min`, at alerts) and flag it (section 2d). The install config sets 1 |
| `rs_ac_modules_min` | 10 | minutes between list requests while he plays |
| `rs_ac_mod_rare` | 2 | RARE = this many players or fewer have the item |
| `rs_ac_mod_minplayers` | 30 | RARE only once this many players are recorded (before: numbers only) |
| `rs_ac_modtest` | 0 | 1 = allow `aimlog_modtest` (test servers only) |
| `rs_ac_drawtools` | 0 | 1 = allow `aimlog_showhb` / `aimlog_showshots` (test servers only) |
| `rs_ac_drawtime` | 30 | how long the lines from `aimlog_showshots` stay on screen (engine units; raise it if they vanish too fast) |
| `rs_ac_hbplant` | 0 | TEST ONLY: every verified kill becomes a planted silent shot turned this many degrees off (self-test of the hitbox chain) - never on a live server |

### Console / rcon commands (need CoD4X admin power 80, or rcon)
| Command | What it does |
|---|---|
| `aimlog_stats` | status (anti-cheat / recording / alerts), and per player: team, aim commands, silent/snap/wall/lock hits, hidden tracking this map, longest lock, pre-aim at reveal this map, `[admin]`, `[known suspect, sus X]`, `id` / `steam` / `guid` |
| `aimlog_top [N]` | the N (10) most suspicious players over **all games**: pre-aim at reveal (silent: hits/reveals and z vs. the same maps; audible), hidden tracking s/h, in view s/h, alerts S/N/W/L, IDs |
| `aimlog_player <slot or id>` | one player's whole picture: every score explained, flick-shot timing, his last 5 alerts, his demos |
| `aimlog_clear <slot or id>` | admin verdict: checked, legit (no more notes/demos, hidden in `aimlog_top`) |
| `aimlog_mark <slot or id> cheater\|legit\|none` | admin verdict: cheater = announced + recorded whenever he joins; none = undo |
| `aimlog_top all` | `aimlog_top` including cleared players |
| `aimlog_hitbox <slot>` | (Linux server) the engine's bullet trace from that player's view right now: which player and hitbox part it hits, plus his checked kills (on the hitbox before the shot / off / not verifiable / scoped shots whose angles miss) |
| `aimlog_shotlog <slot\|all\|off>` | (v2.0, Linux) one **server console** line per bullet: `shot wsad -> botb head \| 329 units \| spread 0.58 deg (scoped) \| screen OFF his hitbox by 0.26 deg`. A miss shows `MISS` |
| `aimlog_shots <slot>` | (v2.0, Linux) his last 12 bullets: hit / miss, victim, hitbox part, distance, spread, screen on/off the hitbox; plus bullets, enemy hits, hits with the screen off the hitbox, no-spread shots, average hip-fire spread |
| `aimlog_showhb <your slot> <slot\|all\|off>` | (v2.0, Linux, **test servers only**, needs `set rs_ac_drawtools 1`) draws the **real hitboxes** in your game, through walls: one box per body part (red head, orange neck, yellow torso, cyan arms, green legs), once a second, rewound to your time the way the server tests **your** shots. Tested 11-15: the CoD4X client draws the server's debug lines only with `developer 1`, which the RS mod blocks, and the scan costs the watcher ping (3 -> 12 ms). On the real server use `aimlog_shots` / `aimlog_shotlog` |
| `aimlog_showshots <your slot> <slot\|all\|off>` | (v2.0, Linux, **test servers only**, needs `set rs_ac_drawtools 1` and `developer 1` in your client) draws every bullet of that player for you: **green** = hit, **red** = miss, **blue** = the same bullet fired from his screen view. On silent aim, green goes to the head and blue goes somewhere else |
| `aimlog_modules <slot\|id> [all]` | (v2.1) his flagged programs / DLLs, with how many players have each; `all` = the whole list |
| `aimlog_modfind <text>` | (v2.1) every stored list containing `<text>` (who else has this DLL) |
| `aimlog_modtest <slot> <file>` | (v2.1) test servers only (`rs_ac_modtest 1`): feed a saved list reply as that player's |
| `aimlog_client <slot> [ss\|modules]` | (v2.0) his client version (`xver`), protocol, userinfo, screenshots answered or not, and modules reported. `ss` requests a screenshot now, `modules` requests his DLL list with the corrected id (section 2d) |
| `aimlog_clean` | run the cleanup now and print what it deleted and the folder size |
| `aimlog_testalert <slot>` | a clearly marked **TEST** alert for that player through the real path (alerts.log, admin message if alerts on, suspect demo) - checks the chain, never a verdict |
| `aimlog_admin` | prints "you have RS-AC admin access" |
| `loadplugin rs_aimlog` / `unloadplugin rs_aimlog` | CoD4X built-ins: load / unload the plugin |

### Quick recipes
- **Disk filling up:** lower `rs_ac_max_mb` / `rs_ac_keep_days`, `aimlog_clean` to apply now; or `rcon set rs_ac_record 0`.
- **Everything off for now:** `rcon set rs_ac 0`. Back on: `rcon set rs_ac 1`.
- **Gone for good:** remove `loadplugin rs_aimlog` from `server.cfg`, `set rs_vislog 0`, restart.

## 6. Install on the VPS (Linux) — for LeXuSXV

**The plugin is already built for you: `install/rs_aimlog.so`.** It's a
32-bit Linux file built by wsad's PC against the exact CoD4X 21.2 source the VPS runs (commit `184d3b4`),
and needs only glibc 2.7 (2007), so it loads on any Linux the server runs on. You don't need a compiler.
A plugin built for another CoD4X version just refuses to load (the server prints "This plugin might not be
compatible"), so it can't break anything.

1. **Version:** the VPS runs CoD4X 21.2 (confirmed by wsad 11-14), the same as the local test server (build
   1153, 2022-05-01).
2. **File check (optional):** `sha256sum rs_aimlog.so` should match `install/rs_aimlog.so.sha256`.
3. **Copy** `rs_aimlog.so` into the server's `plugins/` folder, next to `b3hide.so`.
4. **Config:** stop the server (plugins folder: `/home/cod4x/rs-server-files/plugins/`), add to `server.cfg`
   **before** the map loads:
   ```
   loadplugin rs_aimlog
   set rs_ac_alerts 0      // shadow mode first
   set rs_vislog 1         // once the GSC visibility logger is in the mod
   ```
5. **Admins:** create `/home/cod4x/.callofduty4/aimlog/admins.txt` (the folder is `<fs_homepath>/aimlog`,
   NOT inside `rs-server-files/mods/...`; `fs_homepath` in the console shows it). One ID per line, any of the three:
   ```
   76561198278850276                  # wsad (Steam ID)
   2310346613243576114                # CoD4X player ID
   0123456789abcdef0123456789abcdef   # GUID as `status` / B3 show it (the last 8 characters are enough)
   ```
   Get them from `aimlog_stats`: under every player it prints `id ...  steam ...  guid ...`.
   **Read at map LOAD only** - `map_restart` does not reload it, use `map_rotate` / `map <name>`. The console then
   says `rs_aimlog: N admin ID(s) from aimlog/admins.txt`, and `aimlog_stats` shows `[admin]` next to admins.
6. **Check:** console shows `rs_aimlog: hitbox silent-aim test ON (engine hitbox trace found)` and `rs_aimlog: shot tracing ON` and `rs_aimlog: loaded v2.1 (live silent/snap/lock/wallhack tests, player scores,
   known suspects, verdicts, self-cleaning; alerts ...)` and `aimlog_stats` lists players.
7. **Cleanup:** nothing to set up - the plugin cleans `aimlog/` and `demos/` itself at every map change
   (section 4). `aimlog_clean` shows the folder size. If you
   run your own cleanup instead, `set rs_ac_clean 0`.
8. **Demos:** leave `sv_autodemorecord 0` - the plugin records a demo of a suspect from his first alert
   (`demos/RSAC_...`). If you turn `sv_autodemorecord 1` on anyway, a flagged player's own demo is kept and
   renamed `RSAC_..._auto.dm_1` (it then holds the moment itself), the rest is deleted after 2 days.
   Server demos are 20 snapshots/s: a one-command silent-aim snap can fall between two; the plugin's numbers
   in `alerts.log` are the proof, the demo is the context.

**Wallhack test:** the visibility logger is in the mod (`crazy/_aclog.gsx`, started from `_general.gsx`, OFF
unless `rs_vislog 1`). It only traces enemies within 45 deg of the crosshair. Measured locally: ~0.3 % of
one CPU core with 8 players (13.8 s vs 13.2 s CPU over 200 s); still about 1-2 % with 18.

## 8. Test results (local, 2026-11-14)

- wsad (human, 250-1000 fps, ~30 min): **0 on every test**, longest lock 4-24 ms, hidden tracking 0.0 s.
- Planted silent-aim shots: 75 of 80 found, 0 false alarms.
- Cheat bots (test rig only): wallhack 15-40 s hidden tracking per map (WALLHACK alerts), closet wallhack
  5-10 s (alert at 5 s), lock-on aimbot LOCK alerts; plain bots 0.6-1.9 s and 200-250 ms, no wall/lock alerts.
- Smart closet wallhack (follows hidden enemies 4-15 deg off the crosshair, never on them): "in view"
  64-70 s/h vs 1-3 s/h for plain bots -> ranked right behind the blatant wallhacker in `aimlog_top`.
- **Hitbox test (v1.8) on the VPS's own server binary (CoD4X 21.2 build 1154, Linux):** the plugin's trace hit
  exactly the killed victim on 177 of 186 bullet kills (the rest: hip-fire spread). Clean bots: 87 of 87 checked
  kills had the crosshair on the real hitbox before the shot, **0 alerts**. Planted 4 deg silent shots: 49 of 49
  measured off the hitbox (2.1-3.9 deg = 4 deg minus the hit part's width), 44 alerts (the other 5 under the
  bots' 50 ms-step threshold of 3.0 deg; a real player at 125-1000 fps is held to 0.5-0.9 deg).
- **Client test (v1.9, wsad on the official CoD4X 21.8 client against the VPS's server binary):** TEST alert ->
  suspect demo recording from the alert (1.1 MB) + suspect screenshot of his real screen, both named after the
  alert. With the CodTV client `getss` got no answer (11-15 research: most likely the window was not active - section 2d). CoD4X `getmodules` failed because the server sent the wrong command id - fixed in v2.0 (section 2d).
- **Every-bullet tracing (v2.0) on the VPS's server binary (Linux, 2026-11-15):** ~160-220 bullets traced per
  2.5-min bot run, each with its victim + hitbox part or MISS. Clean bots: **0** hits with the screen off the hitbox,
  **0** alerts (before the sway correction, scoped bots showed 0.1-0.3 deg "off" - the reason for `same_offset`).
  Planted 4 deg silent shots: 79 of 80 hits measured 3.3-3.9 deg off the real hitbox, SILENTHB alerts on them.
  `unloadplugin` / `loadplugin` mid-fight and `aimlog_showhb` / `aimlog_showshots` drawing: server stayed up.
  NOSPREAD: no cheat bot for it yet (0 on all bots). Drawing tools in a real client (11-15): drawn only with
  `developer 1` (blocked by the RS mod) and cost the watcher ping -> test servers only (`rs_ac_drawtools 1`).
- Bots are not a human control (they aim like bots). **The real proof is shadow-mode data from real players**;
  the pre-aim-at-reveal score especially can only be judged on humans.

## 8b. Getting the VPS data for tuning

Everything the plugin learns stays on the VPS in `/home/cod4x/.callofduty4/aimlog/`:
`scores.txt` (every player, all games), `maps.txt` (per-map baseline), `alerts.log` (every alert) - kept
forever, small - plus the raw `aim_*.bin` recordings (2 days; maps with an alert 14 days). For tuning, pack
it once a week and send the file:
```
cd /home/cod4x/.callofduty4 && tar czf ~/rsac_export_$(date +%F).tgz aimlog
```
For more raw recordings to tune on, keep them longer for a while: `set rs_ac_keep_days 7` (the 3000 MB cap
still applies). Admin verdicts (`aimlog_clear` / `aimlog_mark`) are saved in `scores.txt` and are the labels.

## 9. Rollout

1. **Shadow mode** on the VPS (`rs_ac_alerts 0`) for a few weeks: record + score, nobody is told anything.
   Measure the honest players' real spread, the CPU cost of the visibility logger, and the disk use.
2. Tune thresholds so honest players stay far below them; check every flagged player in demos.
3. Turn on admin messages (`rs_ac_alerts 1`).
4. Later, once proven: private admin Discord channel.

