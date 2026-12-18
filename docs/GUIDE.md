# RS-AC — aim recorder and cheat detector for the RS CoD4X server

A server-side anti-cheat for the RS sniper server. It does **not** touch players' PCs and needs nothing from them.
It watches what every player's game sends to the server, looks for aim that **no human hand can produce**, and
privately tells admins. It never bans and never kicks: **a person always makes the decision.**

> Status (2026-11-15): v2.3. The VPS ran v1.1 in shadow mode first; this guide describes v2.3.
> New in v2.0: the plugin sees **where every bullet really goes** (section 2c), new admin test tools that draw
> the real hitboxes and every bullet in your game, and a record of which client each player runs (section 2d).
> New in v2.1: the plugin checks every player's program + DLL list by itself and flags cheat tools, odd DLL places,
> rare and mid-game DLLs (section 2d, "Smarter lists").
> New in v2.2: every hit the plugin traces is checked against the damage the game really dealt (**self-check**,
> section 2c): a shot the game does not confirm can never raise an alert. The drawing tools now show the exact
> hitboxes each bullet was tested against, frozen at the shot (exact on running players too).
> New in v2.3: **who is who** - one person record per real player with every Steam ID, CoD4X player ID and name
> he was seen with, **one folder per player** with everything odd about him, and a **plugin health log** that
> notices when an update silently breaks something (section 4b).
> New in v2.3 part 3: **`rsac`** - one command for admins that shows what matters and what to type next (section 0).
> New in v2.4: license keys (`rsac key`, section 0b).
> New in v2.7: **the `#ac` chat menu** for admins in game and one simple word set for rcon (section 0).
> New in v2.5: **test cheats** - the server itself makes aimbot, silent aim, trigger, no-spread and wall markers on
> a test server, so you can see what RS-AC catches without real cheats (`rsac testcheat`, section 5b); and the
> **lock-on** witness: how exactly the aim follows a moving enemy and how fast it turns with his strafe (section 4g).

---

## 0. Start here: `#ac` in chat (in game) and `rsac` (console / rcon)

You do not need the rest of this guide to use RS-AC.

**In game:** type **`#ac`** in the normal chat (all or team). Nobody else sees that line; only you see the answer, a
short numbered screen. Non-admins who type it get nothing. (Admins = `aimlog/admins.txt` or CoD4X power 80.)

```
RS-AC v2.7 | LIVE | all OK | 6 players
 1 Suspicious now (1)   2 Players   3 Server   4 Help
 #ac <number>   or   #ac <name>
```

- `#ac <number>` picks what the current screen shows; `#ac back` goes back; `#ac` alone always goes home.
- On a player list a number is the player's **slot** (the number `status` and rcon use - slot 0 too).
- `#ac <part of his name>` opens his page from anywhere; `#ac p <slot>` too. Two names fit: type more of it.
- After 5 minutes without `#ac`, or after a map change, a number means the home screen again.
- Cheater, Undo, alerts off, switching to test mode and allowing test cheats ask once more: type the same again
  within 20 s.
- The answer to an action is one or two lines, then the screen again. A long answer says where the rest is
  (`/rcon rsac ...`).
- `#ac key set` is refused: CoD4X writes every chat line to the game log (B3 reads it) before RS-AC can hide it, so a
  key never goes through chat - use rcon.

| Screen | Items |
|---|---|
| Home | 1 Suspicious now · 2 Players · 3 Server · 4 Help |
| Suspicious now | players online with signs this map, on watch, or marked cheater (4 at most; `+N more / +N offline: /rcon rsac suspects`) |
| Players | everyone online: `!` signs, `W` watched, `C` cheater; `#ac more` for the next page |
| A player | 1 Screenshot (in his next fight) · 2 Watch 7 days / Stop watch · 3 He's legit · 4 Cheater · 5 Undo verdict |
| Server | 1 Alerts on/off · 2 Live mode · 3 Test mode · 4 Health · 5 Key · in test mode: 6 Allow/stop test cheats · 7 Test cheats |
| Test cheats | pick a player (bots too), then 1 Aim snap · 2 Aim soft · 3 Silent · 4 Trigger · 5 No spread · 6 Wall · 7 Screenshot cleaner · 8 All off · 9 Clean his TEST data |
| Help | four lines: what RS-AC does, how the menu works, where this guide is |

**The prefix** is the setting `rs_ac_menu` (default `#ac`): `set rs_ac_menu "?ac"` if `#` is taken on your server,
`set rs_ac_menu off` = no chat menu. `!` belongs to B3 and `.` is used on the VPS, so neither is the default. B3 needs
no change and never treats `#ac` as one of its commands.

**By rcon / console:** the same words, `rsac <word>` (longer answers, every screen ends with **Next:**).
`<player>` = slot number, part of his name (colours and capitals do not matter), or his person id `P28960-000017`.

| Word | What happens | Old name (still works) |
|---|---|---|
| `rsac` | overview: mode, alerts, health, players on WATCH, players with signs | `aimlog_stats` |
| `rsac suspects` | who looks suspicious now and over all games, also players who are offline | `aimlog_top` |
| `rsac players` | everyone online with the menu's marks | |
| `rsac <player>` | one player in plain words: verdict, watch, live tests, signs, history, DLLs, his folder | |
| `rsac <player> full` | every number about him | `aimlog_player` |
| `rsac ss <player>` | a screenshot of his screen in his next fight (section 4h) | `aimlog_client <slot> ss` |
| `rsac watch <player> [days]` | watch him: a demo every map (+ a screenshot with `rs_ac_ss 1`) and shot cards (7 days, or the days you give). Works for players who left too | |
| `rsac unwatch <player>` | stop watching (= `rsac watch <player> off`). His old signs stop counting | |
| `rsac legit` / `cheater` / `undo <player>` | your verdict after his demo: fine / watched for good, admins told when he joins / remove it | `aimlog_clear`, `aimlog_mark` |
| `rsac find <text>` | everyone ever seen with `<text>` in a name, also players who left | |
| `rsac dlls <player>` / `rsac dlls find <name>` | his flagged programs + DLLs / every stored list with that name | `aimlog_modules`, `aimlog_modfind` |
| `rsac alerts on` / `off` | admins in game get private messages / only log everything (shadow mode) | |
| `rsac ghost on` / `off` | ghost test, a hidden bot that proves wallhacks and aimbots; off by default (section 2e) | |
| `rsac ghost test <player>` · `rsac ghost` | test one player now · status | |
| `rsac mode live` / `test` / `watch` | real server, test server, or check only players on watch (below) | |
| `rsac health` | is every part of the plugin working | |
| `rsac key` / `rsac key set <key>` | the license key (section 0b) | |
| `rsac clean` | clean old files now, show disk use | `aimlog_clean` |
| `rsac test ...` | **test servers only**: cheat-like play made by the server (section 5b; `rsac test help`) | `rsac testcheat ...` |
| `rsac help` / `rsac help all` | these words / also the advanced commands (section 5) | |

**Recipes**
- *Someone complains about a player:* `#ac <part of his name>` -> look at his page -> if anything is listed,
  2 (Watch 7 days) and watch his next demo (in `demos/`, named in his folder's `events.log`).
- *A player is on watch:* watch his demo, then his page -> 3 (legit) or 4 (cheater). A mistake? 5 (undo).
- *A test server:* `#ac 3` -> 3 Test mode (bots are judged, the test tools are on, alerts on). Back: 2 Live mode.
- *Check only one suspect (less server load):* `rsac mode watch`, then `rsac watch <player>`. Back: `rsac mode live`.
- *See for yourself what RS-AC catches:* `#ac 3` -> 3 Test mode -> 6 Allow test cheats -> 7 Test cheats -> you ->
  3 Silent, then shoot someone and open your page. The test is cleaned from your record by itself at the next map.

**`rs_ac_mode`** (`set rs_ac_mode live` in server.cfg, or `rsac mode ...`). Changing the mode sets these once:

| Setting | live | test | watch |
|---|---|---|---|
| `rs_ac`, `rs_ac_record`, `rs_ac_modules` | 1 | 1 | 1 |
| `rs_ac_bots`, `rs_ac_idtest`, `rs_ac_modtest`, `rs_ac_drawtools`, `rs_ac_hbdebug` | 0 | 1 | 0 |
| `rs_ac_hbplant`, `rs_aimlog_full`, `rs_ac_learn_testday` | off | not changed | off |
| `rs_ac_alerts` | not changed | 1 | 1 |
| `rs_ac_only_watched` | 0 | 0 | 1 |

After that, every single setting still works and wins (section 5). The mode last used is saved in
`aimlog/plugin/mode_p<port>.txt`, so restarting with the same mode changes nothing you set by hand. Live never
switches alerts on by itself: leaving shadow mode is your step (`rsac alerts on`). `rs_aimlog_full` changes from
the next map.

**Watch mode** (`rsac mode watch`): the anti-cheat runs **only for players on watch** (`rsac watch <player>`, marked
cheaters, and watches the judge started earlier). Everyone else is only recognised (person id, names) - no aim
recording, no tests, no DLL list, no demos. This saves server CPU (the map-end line in `aimlog/plugin/health.log`
shows `plugin cpu ... ms` and `watch mode: N checked`). What you give up:
- nobody new is flagged on his own - the judge only sees players you put on watch;
- no normal-kill cards and no learning data, and the map's pre-aim baseline (`aimlog/maps.txt`) is not updated;
- checks start the moment the watch starts, so his first shot card may hold less than 1 s of aim before the shot.
Ending a watch (`rsac watch <player> off`) stops the checks at once; an open shot card is closed as `watch ended`.

---

## 0b. License key (v2.4)

RS-AC runs its checks only with a **key from wsad** made for **this server** (its public IP + port). Without a
valid key the server plays normally, RS-AC checks nothing and writes nothing (only a line in
`aimlog/plugin/health.log`), and every command answers `no valid key - type rsac key`.

**Getting a key (once):**
1. Install RS-AC, start the server, type **`rsac key`**. It prints a line with a **server code**, for example
   `RS-AC v2.4 build 3f9a1c | no key | server code: KUGE-AGBP-DREAR | send the server code to wsad | check 8KQ2`.
2. Send that whole line to wsad. He sends back a key (one long line starting with `RSAC1-`).
3. Type `rsac key set RSAC1-...` (or put `set rs_ac_key "RSAC1-..."` in server.cfg) and change map once.
   `rsac key` now says `OK`.

That is the only time you handle the key. Keys are permanent. If the server moves to a new IP, wsad moves the key; you change nothing.

**What the server needs:** outgoing internet (https). At every map change RS-AC asks `api.ipify.org` /
`checkip.amazonaws.com` / `one.one.one.one` for its public IP and downloads the signed key list from GitHub
(`raw.githubusercontent.com`, `cdn.jsdelivr.net`, `rmeklv.github.io`). This takes about 1-2 s while the map loads,
never during play. If the list cannot be downloaded for **7 days**, the anti-cheat stops until it can (admins are
warned from day 5).

**`rsac key` reasons** (send the line to wsad - the check code at the end shows him it was not edited):

| Says | Means / what happens |
|---|---|
| `OK` | the key works |
| `no key` | set the key wsad sent |
| `typo in key (group N)` | the key was copied wrong: paste it again |
| `wrong server` | the key is for another server (IP or port). Send wsad the code in the line |
| `server IP changed` | your host gave the server a new IP: it keeps working **3 days**; send wsad the new code |
| `subscription ends` / `ended` | an old monthly key (wsad makes only permanent keys now): ask wsad for a new key |
| `cancelled` | wsad cancelled the key |
| `no newer key list for N days` / `waiting for the first key list download` | the server cannot reach GitHub: check its outgoing internet |
| `public IP not known` | the server cannot reach https at all: the host must allow outgoing internet |

Admins see a chat line when they join if the key is OFF or something needs doing soon. The server's public
status (what server browsers see) shows `rsac` = version, key ID and status, never the key itself.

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

### Live tests (v2.3 part 2b: only SILENTHB and NO-SPREAD are proof and alert at once - the rest are weak signs for the judge, section 4c)
| Test | What it means | Why a human can't do it |
|---|---|---|
| **SILENT** aim | At the exact command of a shot the aim is off from both the command before and after, which agree with each other | A hand can't leave and come back within one frame |
| **SILENTHB** - silent-aim KILL on the real hitbox (v1.8, Linux server) | On every bullet kill, inside the shot (antilag still active) the plugin runs the **engine's own hitbox trace**: the shot angles must hit the victim; the view of the command BEFORE the shot (what he saw) is traced too, and if it misses, the exact distance to the hitbox edge is measured. Off the real hitbox before, on it for the shot, back off it after = the bullet hit something he was not aiming at | The server only traces along the shot command's angles: silent aim has to put that one command on the hitbox while the screen stays off it |
| **SNAP** ("teleport from rest") | The aim is still for 100 ms (v2.0: was only the one command before - a false alert on wsad at 1000 fps, 11-15), then lands exactly on a head in one command, and stays on it | A hand always speeds up first |
| **LOCK** (v1.4) | While a head moves across the screen, the aim error stays near zero for `rs_ac_lock_ms` (500 ms) in one run | Human tracking always jitters (best human run measured: ~24 ms) |
| **WALLHACK** (v1.4) | Crosshair within 3 deg of a moving enemy who is behind a wall (not visible now nor in the last 300 ms), `rs_ac_wh_sec` (5) seconds per 30 minutes alive on the map (never less than 5 s), counting only moments that follow him for `rs_ac_wh_ep_ms` (300 ms) or longer, in 2+ such moments. The alert line names the moment count (`55 moments`), not a step time | Sound gives a direction, not a head's width on a moving target for seconds |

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

### Self-check (v2.2): the plugin checks itself on every bullet

The plugin traces each bullet itself and decides what it hit. The **game** then deals the real damage. Every
enemy hit the plugin traced is checked against that damage:
- **kill**: the game's victim and hit location must match a traced hit in the same server frame;
- **damage**: right after the shot, a traced victim who is still alive must have lost health.

Only a shot the game confirms can raise SILENTHB or NOSPREAD. If the plugin and the game ever disagree, the
console prints `rs_aimlog: SELFCHECK <shooter> -> <victim>: <what differed> (that shot can never alert)` and
`alerts.log` gets a line with `SELFCHECK` - **not** an alert about the player, it means "the tool and the game
disagreed, tell wsad". `aimlog_stats` shows `self-check: N enemy hits checked, M mismatches` per player and
`aimlog_shots` marks such shots `UNVERIFIED`.

**Wallbangs:** the game's bullets go through some walls (penetration), the plugin's trace stops at the first
wall. So when a bullet stops at a wall, the plugin follows the same line to the first body behind it. If the game
kills that player, the kill is confirmed. If the wall stopped the bullet (cars, thick walls), nothing happened and
that is not an error. Wallbang hits are never used by the silent-aim tests.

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
| `ODD` | a DLL in the game loaded from Temp, Downloads, Desktop, Documents (on any drive since v2.16), or with no path; or (v2.16) a Windows system DLL name such as `version.dll` / `winmm.dll` / `dinput8.dll` loaded from outside Windows that no `proxy` rule covers (the rename trick). Real data: 0 of 240 clean PCs | yes |
| `NEW-AT-ALERT` | a DLL that was not in his earlier lists this visit, found in the list taken right after an alert | yes |
| `NEW` | a DLL loaded mid-game (not in his earlier lists this visit) | no (log) |
| `RUNTIME` | (v2.22) `MSVCP140` + `VCRUNTIME140` (and often `usp10`) appeared mid-visit - not in any earlier list this visit. Mayhem v1.2 loads these when it is started inside a running game. A weak sign (judge `dll_new`), never proof: about 3 % of honest PCs have them from the start, so only the appearance counts. Shown as a `# RUNTIME:` line at the top of `aimlog_modules` for the rest of the visit, and `RUNTIME-NEW` in `clients.log` | no (log) |
| `MOD` | (v2.24) a known client mod, named by a `mod` rule in `modrules.txt` (`mod <pattern>|<name>`). Built in: IW3SR (public speedrun/deathrun client with a bunny-hop script and a fake-lag option). Not a cheat and never sent to the judge: admins get one yellow chat line per visit, `aimlog_modules` shows a `# CLIENT MOD:` line, `clients.log` and `modflags.log` name it. Whether it is allowed is your server's rule | chat once per visit |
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
- **Shared rules (v2.12):** wsad's signed key list also carries rules for every RS-AC server (a cheat caught on one
  server is flagged everywhere within a day). They are added after yours; a shared `bad` always wins, even over your
  `ok`. The BAD alert then names the cheat: `... (BAD: mayhembot cheat, shared list)`. `rsac key` shows
  `shared rules N` in its download line when the list brought new ones.
- `aimlog/modules_db.txt`: how many recorded players have each item (for RARE). Saved every 10 s when changed.
- `aimlog/modflags.log`: every flag, one line each (`time;map;name;pid;steam;FLAG;item;detail`), once per player
  per item per visit. Kept forever (small).
- `aimlog_modules <slot|id> [all]`: his flagged items with how many players have each; `all` = whole list.
- `aimlog_modfind <text>`: search every stored list. One cheater caught -> `aimlog_modfind his.dll` shows who else has it.
- `aimlog_player` shows one line: his flag counts and when the list was taken.
- `aimlog_modtest <slot> <file>`: test servers only (`set rs_ac_modtest 1`): feeds a saved reply as that player's.

**Cheater list export (v2.16):** at a player's first proof on a map (any proof kind) RS-AC asks him for a fresh
list and copies his saved list to `aimlog/export/cheater_lists/<YYYY-MM-DD>_<his folder>.txt`, with the reason on
the first line (a newer list that day replaces it). Send those files to wsad: new cheat DLLs and programs go into
the shared signed rules, so every RS-AC server flags them. Test-cheat players are never exported.

**Tested 2026-11-15:** 12 unit tests (wsad's two real lists: no BAD/ODD, only `d3d9.dll` PROXY = DXVK;
a generated cheater list: every flag right; truncated replies; rarity over 40 players; the 8192-item cap) and 20
checks on the VPS's server binary. Live with wsad on CodTV 21.4: his list came 24 s after joining (BAD 0, ODD 0,
PROXY 1); `aimlog_testalert` made his client send a fresh list within seconds ("at alert", nothing new); a
cheater list fed after an alert gave BAD + ODD + PROXY + GAMEDLL + 3 NEW-AT-ALERT and the private
`[RS-AC] wasd: 4 suspicious item(s) in his game: cheatengine-x86_64.exe (BAD)` message reached him in game.

**Which client:** every join is logged with the client version (`xver`: CodTV 21.4, official 21.8) and protocol
(`aimlog/clients.log`); `aimlog_client <slot>` shows them with his full userinfo.

## 2e. Ghost test (wallhack / aimbot proof, 2026-11-27)

**What it does.** One extra bot - the *ghost* - is sent **only to the player being tested**, always hidden behind
cover. It jumps to random hidden spots for about a second each. A clean player cannot know where it is; a
wallhack (ESP) or an aimbot reads it from the hidden player list, and the aim goes there. Most jumps are in front
of him behind a wall the current gun shoots through (that is what aimbots with "autowall" lock onto); some are
beside / behind him (360 aimbots). About 1 jump in 3 is a **sham**: the same random spot, but nothing is there.
A clean player "follows" real and sham jumps equally often by chance; a cheat follows only the real ones. So every
player is measured against his own jumpiness, not against a fixed number.

**Commands** (`rsac` by rcon; from v2.28 also `#ac ghost ...` in game):
- `rsac ghost on` / `off` - off by default. On: players on **watch** / suspects are tested now and then, and a few
  clean players per map get one short control test (that is how the server learns its own clean rate).
- `rsac ghost test <player>` - test one player now (starts when he is alive, out of a fight, and 2 public slots
  are free). One test at a time, about 40 s, up to 12 jumps.
- `rsac ghost` - status: on/off, mod part OK, which test runs, the clean rate this server has learned.

**What players see.** Nothing, if clean: the ghost only stands where he cannot see it, hides the moment he could
(5 eye points, 400 units), is never sent to anyone else, makes no sound, cannot be hit or killed (bullets pass
through: no blood, hitmarker or kill - checked in game 11-27), and never stands in a bomb / flag / hill zone. Its
name is `[BOT]<name>` (CoD4X master servers ban servers whose bots are not named [BOT]). Between tests it is
**undercover**: not in the server browser and not on the scoreboard; only during a test its row shows. It joins
when a test is due and leaves 60 s after the last one. Facing, distance (450-1800 units)
and how long it shows are random, so there is no fixed pattern to learn.

**Verdicts** go the same road as the no-spread proof: `aimlog/ghost.txt` (one line per test), the judge, his
player folder, and an admin message for a PROOF. A proof needs at least 5 follows over 2 tests at odds below
1 in a million; until the server has 500 clean jumps of its own it uses the rate measured on real UPT players
(side 4.5 %, wall 2 % chance follows) and says "learning" instead of PROOF. A wall follow counts only when the aim
**stays** on the ghost for 200 ms (an aimbot locks on; a crosshair sweeping past does not count - v2.13, after a
clean player's sweeps came close to a false weak). Since v2.14 a **shot** near the ghost counts only after that lock too (a spray across it is no hit). Jumps never count while a real enemy is in view, he
is taking damage, he is already spinning, or the spot is within 3 deg of his crosshair.

**Test results** (rig, 20 min x 8 servers, bot cheats that work like the real mayhembot aimbot: target in its
FOV circle, visible or behind a wall the gun penetrates):
- aimbot with a 35 deg circle: PROOF / weak on most servers, near jumps followed 10 of 11 (13 of 13 a run before).
- aimbot with a **6 deg** circle (a careful cheater): PROOF on 1 of 4 servers in 20 min, the others weak / close;
  near jumps (3-6 deg from his crosshair) followed 17 of 20.
- clean bot: no false verdict on any server in any run.
- wsad in game with no cheat: 0 of 10 wall and 0 of 32 side follows; with test markers on: 22 of 27, P 3e-20.
- v2.13 (200 ms lock): 35 deg circle 2 PROOF + 2 weak, 6 deg circle 3 weak + 1 none, clean bot 0 verdicts; near
  jumps locked 29 of 40 by the aimbots, 0 of 20 by the clean bot.
- v2.14 (shots need the lock): 35 deg circle 3 PROOF + 1 none, 6 deg circle 1 PROOF + 3 weak, clean bot 0 verdicts
  (best luck 0.07); near jumps locked 25 of 31 by the aimbots, 0 of 25 by the clean bot.

**Honest limits - what it cannot catch.**
- A cheat that **skips players named [BOT]** or with ping 0 never reacts. We cannot hide the [BOT] name (master
  server rule). Whether mayhembot skips bots is unknown.
- An aimbot that takes **only visible** enemies (no autowall) never sees a ghost; the ghost is never visible.
- A careful ESP user who **does not move his aim** to what he sees on the wallhack is not caught by this test (the
  other witnesses still watch him).
- A very small aimbot circle (under 3 deg) or a cheater who rarely looks at thin walls gets few usable jumps: it
  can take several tests (or maps) to reach a verdict.
- A sharp-eyed player can notice the scoreboard count `( N )` is one higher than the rows between tests (CoD4X
  counts undercover players there), and the `[BOT]` row during a test.
- Only gametypes checked on the rig are known safe: dm, war, sd, sab, snr, koth, dom, kc (11-26, again 11-27). Third-party
  server bots may shoot at it (it takes no damage).

## 2f. Twin commands (mayhembot silent aim / no spread proof, 2026-11-27)
Found by taking the mayhembot cheat DLL apart (docs/research/2026-11-27-mayhembot-full-study.md). With silent aim or
no spread on, the cheat sends **one extra command on every shooting frame**: stamped 1 ms after the command before,
carrying the bent shot angles, followed by the normal command with his real view. The cheater's screen never moves.
The server sees a lone 1 ms step between normal steps next to a shot, with the view jumping out and straight back.
- **TWIN proof** (judge kind `twincmd`): `twincmd_min` (judge.txt, default 8) such out-and-back twins on one map.
  Admins get a red `TWIN proof` line, the player goes on WATCH, and cheat twins (new IDs from "Anti Ban") are merged.
- UPT data (191 players, a week): the three mayhembot users had 37 to 4208 on a map, also NoMercy on CoD4X 21.8
  with the new manual-mapped version that no DLL check sees. Every other player had at most 1 on any map.
- It catches the shot method, not a file, so renaming or hiding the DLL changes nothing. Cheats that bend the
  real command instead (no extra command) are not caught by this check; SILENTHB / NOSPREAD still watch those.
- **Silent aim at the ghost** (11-27, judge kind `ghostproof`): the ghost test (2e) watches the view, which silent aim
  never moves. But each silent shot's bent view comes in the twin command, so during a ghost test RS-AC checks where
  it points: bent onto the hidden ghost (head to feet, 1.5 deg) while his real view was at least 3 deg off it, on 2
  real jumps and no shams = **GHOST proof** "silent-aim shots bent onto the hidden fake player". It catches mayhem's
  silent aim + auto shoot + autowall, which shoots the ghost through the wall on its own. Rig 11-27 (2 servers, 12
  min): cheat bot 5 and 4 bends, proof on both; clean bot 0. `#ac` / `rsac player` show "silent bends onto it".

## 2g. Rapid fire taps (mayhembot v1.2 Rapid Fire proof, 2026-11-27)
Found in the v1.2 cheat itself (a memory dump from a tester). While the fire button is held on a single-shot
weapon, the cheat presses fire for one frame and lets go, again every 120 to 150 ms. No 1 ms re-press, so the
older `rapidfire` sign (fire pressed again within 5 ms) does not see it.
- **RAPID FIRE proof** (judge kind `rapidtap`): `rapidtap_min` (judge.txt, default 8) taps on one map. A tap = a fire
  press of at most 25 ms (one frame down to 40 fps) that starts 100 to 175 ms after the previous press, which was one
  frame too. Admins get a red `RAPID FIRE proof` line, the player goes on WATCH, cheat twins are merged.
- UPT data (191 players, a week): NoMercy (rapid fire on in his dump) 26 to 42 taps on a map, all 110-149 ms apart;
  /r4f1k1/ 9 and 13. Every other player at most 3 on any map. Mouse-wheel fire binds also make one-frame presses,
  but 10 to 60 ms apart, so they never count.
- Test cheat `rsac testcheat rapid [player]` turns held fire into such taps. Bots send a command only every 50 ms,
  so on bots every tap is 50 ms long and never counts - test it with a real client.

## 3. Who sees what (admins only)

**Suspicious this map (v2.11).** When point-giving signs of 2+ different kinds pile up on one map (say silent + rapid
fire) but not enough for WATCH, admins online get ONE private line per player per map: `suspicious this map - ...
(not proof: spectate him)`. It goes into `events.log` (SUSPECT) and `catches.txt` too, so the Missed screen shows it.

**`rsac suspects` in plain words (v2.11).** Over all games, strongest first: PROOF (cheat DLL, silent-aim hit on the
real hitbox, no-spread) -> `cheater: ban`; ON WATCH -> `spectate him`; alerts / pre-aim z above 3 -> `spectate him`;
under 30 min played -> `too little play to judge yet`. Proof and watched players show even after a short visit.
`rsac suspects full` prints the old detailed table (columns: sus = the old score, silent pre-aim z, hidden s/h ...).

**Missed catches (v2.10).** Every WATCH start (proof or judge) writes a line to `aimlog/plugin/catches.txt`. When an
admin joins (alerts on), he gets ONE line with everything caught since his last visit (`aimlog/plugin/admin_seen.txt`;
first visit = last 7 days), players still online left out (they get the normal watch note). The full list is the
`#ac` **Missed** screen (home item 5, `#ac missed`). Turn the join notes off with `set rs_ac_joinnote 0`.

- Nothing is ever shown to normal players: no public chat, no scoreboard, no menu.
- **Admins** are: the player / Steam IDs listed in `aimlog/admins.txt`, **or** anyone whose CoD4X admin power
  allows the command `aimlog_admin` (power 80+).
- Messages (only when `rs_ac_alerts 1`):
  - **Instant alert (proof only, v2.3 part 2b)** to online admins, max one per suspect per 2 minutes: a verified
    silent-aim hit on the real hitbox, a verified no-spread shot, or a BAD program / DLL:
    `[RS-AC] PlayerX: SILENT-AIM HIT (hitbox) 3.7 deg off the real hitbox (silent 1 snap 0 wall 0 lock 0) 14:02`
  - **WATCH** (yellow, once when it starts or renews): `[RS-AC] PlayerX: WATCH - lock 6, wallhack 4 (10 pts, 2 kinds)`.
    Weak signs (old silent test, snap, lock, wallhack tracking, pre-aim, odd / rare / new DLLs, form) never reach
    chat on their own - section 4c.
  - **Digest** every 15 minutes (`rs_ac_digest_min`): players online who are on watch or had a proof alert.
- Every hit is written to `aimlog/alerts.log` (time, map, level time, name, player ID, steam ID, test, size,
  target) — the **evidence list**: an admin checks the demo at that moment before deciding anything.
  **Bursts (v2.9):** a SILENT / SNAP / WALLHACK / LOCK alert that repeats within 1 s is written once in full;
  the repeats are still counted (scores, judge, recording) and the burst ends with one line
  `SILENT;burst +249 more in 1.0 s, 4.1 deg to 125.2 deg` (after 1 s quiet, 10 s at most, at leave / map end).
  SILENTHB and NOSPREAD (proof) keep one line each.
- `aimlog_top` (rcon) ranks players over all their games, any time.
- **A watched player joins** (v2.3 part 2b, with `rs_ac_alerts 1`): online admins get
  `[RS-AC] PlayerX (slot 4) is on watch (lock 6, wallhack 4)`, so someone can spectate him. An admin who joins
  gets the list of watched players online. A watched player is **recorded every map** (a screenshot too only with `rs_ac_ss 1`)
  (`demos/RSAC_<map>_<name>_WATCH_...`). (The old "known suspect" note from raw alert counts is gone: five LOCKs
  alone made someone an announced suspect.)
- **Verdicts** (v1.7): after watching a demo an admin records the decision - `aimlog_clear <slot|id>` (legit:
  watch ends and his old weak signs stop counting, hidden in `aimlog_top`; proof alerts still work) or
  `aimlog_mark <slot|id> cheater` (permanent watch: announced and recorded whenever he joins, until cleared).
  These labels are also the training data for tuning the tests on real players.
- Planned later, only once proven: a private admin Discord channel (webhook).

## 3b. B3 safety (read this first, LeXuSXV)

B3 broke twice before: from the engine **script-command** system (`addscriptcommand` / `CodeCallback_ScriptCommand`,
July) and from the dev-rig commands in the shipped mod (10-19). RS-AC uses **neither**:
- The mod part (`crazy/_aclog.gsx`) only **writes server dvars** (`rs_vis_<n>`). No chat commands, no script-command
  callback, no `addscriptcommand`. The logger does nothing unless `rs_vislog 1`; since v2.5 the same file reads one
  more dvar (`rs_tc_wall`, set only by test cheats on a test server) every 0.5 s and then draws the test wall markers.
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
(VPS: `/home/cod4x/.callofduty4/`, local test server: the server folder). Hosts that keep everything in the
server folder (empty `fs_homepath`) get `<fs_basepath>/aimlog/`. **Never put aimlog inside a mod folder:** players
can download mod files (`sv_allowdownload`, wwwdownload), and aimlog holds admins.txt, salt.txt and the persons.
**The plugin cleans both folders
itself at every map change (v1.3) - no cron, no Python needed.**

| File | What | Kept |
|---|---|---|
| `aimlog/aim_<map>_p<port>_<id>.bin.gz` | packed recording of one map (all players), v2.8: kept only for a map with an alert or a watched player (`rs_ac_rec_keep`) | 2 days (`rs_ac_keep_days`) |
| `aimlog/aim_..._A.bin.gz` | a map that had an alert (renamed when it ends) | 14 days (`rs_ac_keep_alert_days`) |
| `aimlog/aim_..._P.bin.gz` | (v2.21) a map with a PROOF (twin, rapid fire, silenthb, nospread, mayhembot.dll ...) - the size cap deletes these last | 30 days (`rs_ac_keep_proof_days`) |

**Recordings since v2.8** (a 24/7 server made ~100 empty files a day and ~13 MB per player per hour):
- A recording with no player in it (empty server, the short open around a map change) is deleted when it closes.
- Recordings are **packed** (`.bin.gz`, lossless: every number comes back exactly) - 5-8x smaller.
  `python tools/aimrec.py <file> out.bin` gives the old raw file; `read_aimlog.py` / `analyze.py` read both.
  `rs_ac_rec_pack 0` writes the old raw `.bin`.
- `rs_ac_rec_keep` decides which maps stay: **1** (default) = maps with an alert or a watched player,
  **0** = only maps with an alert, **2** = every map with players (the old way). A map that is not kept still left
  its traces: alerts.log, shot cards, the learning export and the judge. Each kept / dropped map writes one
  `recording:` line in `aimlog/plugin/health.log` (raw and packed size).
| `demos/RSAC_<map>_<name>_<TEST>_<mm>m<ss>s_0000.dm_1` | **suspect demo**: started at a player's first alert in a map, only him | 14 days |
| `demos/RSAC_..._info.txt` | who, IDs, which test, when | 14 days |
| `screenshots/RSAC_<map>_<name>_<TEST>_<mm>m<ss>s_0000.jpg` | **suspect screenshot** (v1.9; since v2.6 only with `rs_ac_ss 1` - otherwise `rsac ss <player>` pictures land here too): his screen at his first alert in a map - wallhack boxes, ESP names and chams are drawn there unless the cheat hides itself. Official CoD4X and CodTV both answer while the game window is active (section 2d) | 14 days |
| `demos/demo_<steam>_N.dm_1` | only if `sv_autodemorecord 1` (every player) | 2 days |
| `aimlog/alerts.log` | evidence list, one line per hit | **forever** (small, never touched) |
| `aimlog/scores.txt` | per-player scores over all games (v1.5) | forever (~200 bytes per player) |
| `aimlog/maps.txt` | per-map pre-aim baseline (v1.5) | forever (tiny) |
| `aimlog/clients.log` | (v2.0) per visit: client version + protocol; every screenshot answer or no-answer; module-list summaries | forever (small) |
| `aimlog/modules/<steam id>.txt` | (before v2.3) his process + game module list; v2.3 writes `players/<folder>/modules/list.txt` instead (section 4b) - admin-only, private data | read only |
| `aimlog/players/` | (v2.3) persons, player folders, `scores2.txt` (the scores per person), salt, merges (section 4b) | forever (unmarked folders 90 days) |
| `aimlog/plugin/health.log` | (v2.3) self-test + counters + warnings per map (section 4b) | last 5000 lines |
| `aimlog/modrules.txt` | (v2.1) bad / ok / proxy rules for the lists (section 2d) | you edit it |
| `aimlog/modules_db.txt` | (v2.1) how many players have each program / DLL (RARE) | grows, max 8192 items |
| `aimlog/modflags.log` | (v2.1) every list flag: BAD, ODD, PROXY, GAMEDLL, RARE, NEW, NEW-AT-ALERT | forever (small) |
| `aimlog/admins.txt` | admin IDs: Steam ID, CoD4X player ID or GUID, `# comment` allowed | you edit it |

**Size cap:** `rs_ac_max_mb` (3000) over aimlog + demos together: oldest first, files without an alert before
files with one. Files written in the last 10 minutes are never touched. Rough sizes: ~35 MB per busy
10-minute map; a suspect demo ~1 MB per minute. `alerts.log`, `scores.txt`, `maps.txt`, `admins.txt` and
anything that is not `aim_*` / `demo_*` / `RSAC_*` are never deleted.

## 4b. Who is who, player folders, health log (v2.3)

**One person per real player.** Most CoD4X players have no Steam, and a player who resets his CoD4X ID used to
become a new player with a clean history. Now every player gets a permanent **person ID** like `P28960-000042`
(the server port + a number, never reused) and one line in `aimlog/players/index.txt` with every Steam ID,
CoD4X player ID, GUID and name he was seen with.

- **(v2.20) Several servers on one host:** each server keeps its own `aimlog`, so a cheater caught on one looked
  clean on the other (UPT 12-03: 15 twin proofs on SniperOnly, nothing on Promod). Set `rs_ac_shared` to one folder
  all of them can write (for example `set rs_ac_shared "/home/ogp_agent/OGP_User_Files/rsac_shared"` in each
  server's config - quote it). Then every proof is noted in `<folder>/proofs.txt` (once per player, kind and map),
  and when such a player joins another of your servers the admins online get one private line, e.g.
  `OsTaD has proof on another server: twincmd 15 maps on 27016 (same Steam ID), last 2026-12-02`; `#ac` lists him
  under Suspicious now and shows it on his page. Same person = same Steam ID; without one on either side the same
  GUID or CoD4X player ID. Two different Steam IDs are never matched (brothers, a cafe PC). Nothing is decided for you.
- **Linked automatically (hard proof):** the same Steam ID, or the same CoD4X player ID (both checked by the
  server when he connects). When his Steam ID points to one person and his player ID to another, the two become
  one person - **except** when both already have different Steam IDs: a CoD4X player ID belongs to a game
  install, not a person (two brothers on one PC, a gaming cafe), so that case is only a suggestion.
- **Cheat twins (v2.11: any proof):** the merge below also takes silent-aim-hitbox or no-spread proof on both sides
  (the new mayhembot hides its DLL); TEST watches never count.
- **Cheat twins (v2.9, automatic):** some cheats (mayhembot) give the player a new player ID + GUID every join.
  When a player shows a BAD DLL, an older person with the same Windows user / game folder AND the same name, no
  Steam ID on either side, not unlinked by an admin, whose record already has a dll_bad proof or a cheater verdict,
  is merged into him (`merges.log`: "same PC + name, no Steam, a cheat DLL on both"). IPv6 players get IP
  fingerprints too (full address + /64 network).
- **Only suggested (an admin decides):** the same IP, the same IP network (/24), the same Windows user folder or
  game folder (from his DLL list), the same GUID, the same name. (v2.18) A folder that players with 3 or more
  different Steam IDs share is an install folder many people use, not one PC: it no longer counts, and old
  hints that rested on it alone go away when the server loads the person index. `aimlog_person` shows
  `PROBABLY THE SAME AS P28960-000017 (ip+pc)`. `aimlog_link <a> <b>` makes them one person (final; both full
  records are kept in `aimlog/players/merges.log`), `aimlog_unlink <a> <b>` says "not the same" for good.
- **Merges and verdicts:** a cheater verdict always survives a merge; "cleared" survives only if every part was
  cleared (otherwise no verdict, and his `events.log` says why).
- **No raw IP is ever written.** The plugin keeps his IP in memory while he is connected; files only hold a
  salted fingerprint (`aimlog/players/salt.txt`, random per install - keep it private; if it is lost, old
  fingerprints just stop matching). PC paths are fingerprinted the same way.

**One folder per person:** `aimlog/players/P28960-000042_PlayerX/` (renamed when his name changes; the plugin
finds it by the ID):

| File | What |
|---|---|
| `summary.txt` | every ID and name, first / last seen, verdict, alert counts, suggested links, his last 10 odd moments |
| `events.log` | one line per odd moment: date time;map;level time;test;value;step;target;**demo file + time into it**; DLL-list flags; self-check reports; merges |
| `modules/list.txt` | his latest program + DLL list (was `aimlog/modules/<id>.txt`) |
| `modules/from_P...txt` | lists of a person merged into him |

A merged person's folder becomes `P..._MERGED_INTO_P...` with a `note.txt`. Folders of players with no alerts,
no flags and no verdict are removed after 90 days without a visit (they can be rebuilt from `index.txt`);
folders with anything odd are never removed. `players/` counts toward `rs_ac_max_mb`.

**Moving the old data (once, automatic):** the first start of v2.3 reads `scores.txt`, `aimlog/modules/` and
`alerts.log` and builds the persons, `players/scores2.txt` (the scores, now per person), the DLL lists and each
person's `events.log` from them. **The old files are only read, never changed** - going back to v2.2 just
works. `aimlog/players/MIGRATED.txt` says what was moved.

**Several servers can share one `aimlog/`:** person IDs carry the port, `index.txt` is re-read just before
every write and each change is appended to `players/changes.log` first.

**Plugin health log `aimlog/plugin/health.log`** (kept, cut to the last 5000 lines):
- at every map start a self-test: bullet hook installed, antilag + hitbox trace found, module-list reader,
  screenshot folder, server + plugin version, persons loaded, salt present;
- at every map end the counters: players, kills, bullets traced, enemy hits, self-check mismatches, draw lines
  dropped, module lists requested / received / broken, screenshots requested / received, file write errors;
- `WARNING` lines when something went quiet: bullets traced 0 but kills > 0 (an engine update broke the hook?),
  module lists requested but none received, any self-check mismatch, a file that could not be written, a hook
  that should be there but is not. Online admins get one chat line per map: `[RS-AC] plugin warning: ...`.
- (v2.23) a `write error:` line for each file that could not be written on that map (up to 3, then a count): the
  file, the place in the plugin and the reason, e.g. `write error: .../aimlog/export/learn_2026-12-10_p27016.txt
  (learnio.inc.c:54): Permission denied`. `rsac health` shows the last one under `write errors`.

Test servers only: `set rs_ac_idtest 1` gives bots person records too (for testing linking and folders).

Recording format: 36-byte records — MAP, CMD (angles, fire, ADS, position, eye height), KILL (hit location),
NAME, ID (player + Steam ID), VIS (who can see whom), ALERT, TEAM. Full layout at the top of `main.c`.

## 4c. Witnesses and the judge: proof, weak signs, WATCH (v2.3 part 2b)

Every test is a **witness** that reports what it saw to one **judge** per person (`src/judge.inc.c`).

- **Proof** - alerts admins at once, and puts him on watch: a verified **SILENTHB** hit, a verified **NOSPREAD**
  shot, a **BAD** program / DLL. Fixed in the code: `judge.txt` cannot turn anything else into proof.
- **Weak signs** - points, never an alert alone: the old command-based SILENT test, SNAP, LOCK, WALLHACK tracking,
  pre-aim at reveals (this map's z above `preaim_z`, with at least `preaim_min` silent-enemy reveals), ODD / RARE /
  NEW / NEW-AT-ALERT DLLs (once per DLL per person), an unknown module, and the **form witness**.
- **WATCH** starts when the points reach `watch_points` on one map (or `watch_points_day` in 24 h) **and** at least
  `watch_kinds` (never below 2) **different** kinds gave points. One kind alone can never put anyone on watch, however
  many readings it has; each kind adds at most `cap_<kind>` (2x its points) per map.
- While watched (`watch_days`, 7): a quiet demo every map (+ a screenshot only with `rs_ac_ss 1`), `WATCH ...` in his `summary.txt`, in
  `aimlog_stats` and the join note, and one yellow chat line when watch starts or renews (never twice a map).
- `aimlog_clear` ends watch and wipes the slate (a `clear` line in his `judge.log`; older lines stop counting).
  `aimlog_mark cheater` = permanent watch until cleared.
- **Form witness** (`src/form.inc.c`): per map (5+ kills) one line in his `form.txt` - kills, deaths, headshots,
  bullets, enemy hits, median kill distance, median time to kill, ADS / quick-ADS / hip kills. Compared with his
  own last 30 maps (median + MAD): a sudden jump on 2+ of K/D, HS%, accuracy, distance, time to kill, or "too
  steady" over 10 maps (HS% and accuracy barely move while both are high) is a weak sign.
- **Bots** never trigger the old command-based tests (SILENT / SNAP / LOCK / WALLHACK read the 50 ms bot turn steps
  as aim), whatever `rs_ac_bots` says. The shot tests still run on them (planted shots on test servers).
- **Impossible kill** (health log only, never about a player): a bullet kill through a surface the engine marks
  not penetrable (`SURF_NOPENETRATE`), or any wallbang kill while `bullet_penetrationEnabled` is 0 ->
  `IMPOSSIBLE-KILL ...` in `aimlog/plugin/health.log`. The first 20 wallbang kills per map are logged with their
  surface, so real maps can be checked.

Files: `aimlog/judge.txt` (the points, created with comments at the first start; edits apply from the next map),
and in each player folder `judge.log` (every report: time;map;kind;points;text), `watch.txt` (until;since;reasons),
`form.txt`.

`judge.txt` keys (defaults): `watch_points 10`, `watch_points_day 20`, `watch_kinds 2`, `watch_days 7`, `silent 3`,
`snap 2`, `lock 3`, `wallhack 4`, `preaim 4`, `dll_odd 3`, `dll_rare 1`, `dll_new 2`, `dll_newalert 4`, `form 3`,
`cap_<kind> N`, `preaim_z 3`, `preaim_min 8`, `form_steady_mad 3`, `form_steady_hs 40`, `form_steady_acc 35`,
`autowall 0`, `cover 0`, `autowall_z 3`, `autowall_min 5`, `cover_z 3`, `cover_min 20` (part 5a, section 4f).
Unknown or bad lines keep the default and are listed in the health log. Part 2d's learned weights will replace
these numbers.

## 4d. Shot cards (v2.3 part 2c)

A **shot card** is one small text file (JSON) per flagged moment. It holds everything needed to decide **both**
"is this a cheater?" and "did a test fire on a normal player?". The suspect demo starts **at** the alert, so the
flagged moment itself is often only in the card.

**When a card is written**
- **Every test report** (SILENTHB, NOSPREAD, SILENT, SNAP, LOCK, WALLHACK, TEST) writes one card. Pre-aim, form and
  DLL signs have no single moment, so they get none.
- **A spray is one card.** A report that comes while his card is still open joins it (`reports` list).
- **Normal cards:** a few ordinary bullet kills per map by players with no judge points, no watch and no cheater
  verdict. The pick is random over the whole map, one per player. They are kept to hold up next to a flagged card.
  They are labelled `unflagged`, never "clean". If that player is flagged later in the map, his normal card is
  deleted at map end. Bots never get one, except with `rs_ac_idtest 1`.

**Where**
- **Flagged:** `aimlog/players/<his folder>/shots/<demo name><time in demo>_<TEST>.json`. Without a demo, the name
  is `<map>_<date-time>_p<port>_<TEST>.json` instead. His `events.log` line for that moment ends with
  `card <path>`. That line can also say `card ... (joined)`, or `card dropped (cap | full | busy | no person)`.
- **Normal:** `aimlog/shots/normal/<map>_<date>_<level time>_<person>.json`.

**What is inside** (opens in Notepad; one aim row per line)
- `header`:
  - server port, map, date, level time;
  - his person ID and name; the target's person ID and name;
  - the demo, and the time into it;
  - `label` (`flagged` / `unflagged`), `proof`, `cut`;
  - `t0`: the window start. **Every other time in the card is in ms after `t0`.**
- `reports`: each test, its value, its time and the target slot.
- `shot`: for SILENTHB / NOSPREAD only.
  - the screen view before the shot (`P`), the shot command (`S`), the real bullet with spread (`B`) and the view
    after (`A`);
  - margin and spread;
  - `selfcheck` (`ok`, or the mismatch).
- `outline`: the target's hitbox per body part, as 4 corners in world units. It is taken at the bullet's own
  moment, antilag included. `none` when no outline was taken.
  - Each part is a **flat rectangle**: the part's outline as seen from the shooter's eye, in one plane through the
    target. It is exact from his eye, but it is not a 3D box.
  - `shape` (part 4b): each part's **exact outline** on that plane: the plane (`c`, `right`, `up`), then `rows`
    1 unit apart, each `[v, [u0, u1, part], ...]`.
    - Every edge is found by the engine's own hit test, from the bullet's start at the bullet's moment, to about
      0.05 units.
    - Along a row the scan samples every 2 units, so a part thinner than 2 units that pokes out between two
      samples can be missed.
    - It is skipped (rectangles only) when the first scan already took over 7 ms. The health log counts these as
      `shape skipped N`.
  - Cards use a fast scan (2-5 ms). A body part thinner than 2 units can be missing.
  - `aimlog_showshots` still draws the full scan.
- `bullets`: every bullet he fired in the window: start, direction, impact, `enemy` / `other` / `miss`, and the
  part hit.
  - On the Windows build this is a note instead: no bullet hook there.
- `aim` and `target_aim`: one row per command, from 1 s before the moment to 1 s after the last report. WALLHACK /
  LOCK include their span. A card is at most 6 s: a report that would make it longer closes it and opens a new
  card.
  - Row: `[t, pitch, yaw, ads, x, y, z, fire, eye height, weapon]`.
  - Full rate within 1 s of a report, one row per 20 ms elsewhere.
- `cut`: empty when the window finished normally. Otherwise:
  - `left`: he disconnected;
  - `map end`;
  - `no rows`: dead or spectating.

**How long cards stay** (wsad: "14 days, proof kept")
- Cards that only hold weak signs: `rs_ac_keep_alert_days` (14).
- Cards with a proof report (SILENTHB / NOSPREAD), and all cards of a player on watch or with the cheater verdict:
  kept as long as his folder.
- Normal cards: `rs_ac_keep_days` (2).
- **Cards never cause recordings or demos to be deleted.** Cards have their own share: 10 % of `rs_ac_max_mb`
  (300 MB by default). When the cards fill it, no
  new card is written (`card dropped (full)`, plus a health-log warning) until old cards are deleted.

The health log's map line ends with `cards N dropped N failed N scan N ms`. It warns when reports came but no card
was written or dropped.

### Viewing a shot card (v2.3 part 4)

`tools/viewer.html` opens one card in 3D on your own PC. It is one file with nothing to install and no internet;
the card never leaves your PC.

1. Copy the card (`.json`) from the server to your PC. Paths are above, or in his `events.log` line.
2. Double-click `viewer.html` (Chrome, Edge or Firefox), then drop the card on the page or press **Open card**.
3. **The opening view is the shot.**
   - It looks along his screen view **P** at the frame of the bullet whose outline is in the card. The crosshair
     is where his screen pointed.
   - The view starts on that line, moved forward so the target is big enough. The wheel slides along the line; at
     0 it is his eye.
4. **Colours**, as in-game `aimlog_showshots`:
   - green = bullet that hit, red = miss;
   - blue = his screen view P, dashed white = the shot angles S, faint blue = his view after the shot A;
   - orange = the target and his path; the part the bullet hit is yellow.
5. **The white dot** is where the bullet crosses the outline's plane, and **the blue dot** is where his screen view P
   crosses it (on the shot's own frame).
   - Cards from part 4b on carry the **exact outline**, drawn as thin strips. The panel checks both dots against
     it:
     - `inside head`;
     - `on the edge between head and neck`;
     - `on the edge of the head`;
     - `outside, at least 1.2 units from the head`;
     - `screen view at least 3.2 units (0.40°) outside the head`.
   - Between two rows 1 unit apart the true edge is unknown. A dot there is "on the edge", and every distance is a
     minimum: the real gap can only be bigger.
   - Older cards only have rectangles, which can overlap. The panel lists them all, and names the part the server
     hit.
   - This is the check, not the picture: the impact dot sits on the real body, not on the plane.
6. **Keys and mouse:**
   - ← / → step one command; **Space** plays (1x, 0.25x or 0.1x); **Home** goes back to the shot.
   - Drag rotates around the target; wheel zooms; right-drag pans.
   - **His eyes** goes back to his view; **Reset** restores the opening view.
7. **What is not shown.**
   - The outline exists only on its own frame. On every other frame the target is a grey line, `position only`.
   - Orbiting shows the outline flat, because it is flat (see `outline` above).
   - No walls: cards hold none.
   - Windows-build cards have no bullets or outline. The viewer says so and shows the two paths.

## 4e. Data for learning (v2.3 part 2d)

Every threshold and every `judge.txt` point is a starting guess. To check them on real players, the plugin writes
down the facts behind every decision it makes **or almost makes**, without names. wsad downloads the files and
Claude improves the tool from them (thresholds, points, new tests, bug fixes).

**The file**
- One file per day and server: `aimlog/export/learn_<YYYY-MM-DD>_p<port>.txt` (server-local date). Two servers
  sharing one `aimlog/` write two files.
- One JSON object per line. Every line has `k` (its type) and `lt` (the level time in ms).
- Each file stands on its own. Its first line (`day`) holds the format version, the port, whether bullets are
  traced (0 on Windows), and every admin verdict (`[P-id, "cheater" | "legit"]`). A `cfg` line at every map
  start holds the `judge.txt` values and every test line in force then.
- Written from memory every 3 s, at map end and at `unloadplugin` / `quit`: never one file open per event.

**Line types**
| `k` | When | Holds |
|---|---|---|
| `day` | first line of the file | `v` 1, port, plugin version, `bullets`, `verdicts` |
| `cfg` | every map start (and a new file) | judge points + caps, watch rule, pre-aim + form settings, `lock_ms`, `wh_sec`, each test's rule as text |
| `map` | map start / end | map, players, bots; at the end the length and the health counters |
| `kill` | every kill | attacker, victim, weapon, means of death, hit location, distance, `ads` (0 hip, 1 ADS, 2 quick), `ttk` ms (-1 unknown), bot / watch flags |
| `shot` | every traced bullet (Linux) | `id`, person, weapon, ADS, spread, residual, `on` / `off` his hitbox (deg), hit kind + part, victim, distance |
| `shotjudge` | one command after a judged shot | `shot` (its id), the SILENTHB / NOSPREAD inputs: margin, step, agree, offAfter (-1 = not measured), blip; `fired` 1 SILENTHB, 2 NOSPREAD |
| `selfcheck` | a self-check mismatch | shooter, victim, why (no line = ok or not verified) |
| `near` | a test's measure reached >= 50 % of its line without a report | test, value, line, `pct`, step (WALLHACK: episodes), target, `why` (below / agree / rest / hold / run end / episodes). One per LOCK run, one per WALLHACK episode |
| `report` | every test report | test, value, the line it beat, step, target, `card` as `{map, level, n}` (or `null`) |
| `judge` | every judge decision | `add` / `cap` / `watch_start` / `watch_renew` / `watch_end`, kind, points, text |
| `form` | each per-map form row | K/D, HS %, accuracy, distance, time to kill, the counts, `witness` (1 = the form witness fired) |
| `preaim` | map end, every player with reveals | reveals, good ones, expected, z |
| `client` | the first module list of a map, and lists taken at an alert | client version, process + module counts, BAD / ODD / RARE / NEW / NEW-AT-ALERT **counts** |
| `verdict` | `aimlog_mark` / `aimlog_clear` | person, new verdict |
| `card` | every shot card written (flagged and normal) | the card's JSON on one line |
| `health` | every health-log line | the text |
| `cut` | the day file reached its cap | (once; later lines are counted as dropped) |

**Privacy (by construction)**
- Persons appear only as their record number `P<port>-<number>` (no personal data; an admin on the VPS looks one
  up with `aimlog_person P...`). A bot without `rs_ac_idtest 1` is `bot<slot>`; a human whose record is not
  loaded yet is `slot<slot>`.
- **Never** in a day file: names, Steam IDs, CoD4X player IDs, GUIDs, IPs, DLL / process names or paths, chat.
  Copied cards have `name`, `target_name` and `demo` set to `-` (demo names contain the player's name). A report
  points at its card by map + level time instead. Judge texts of DLL kinds are `-`, `aimlog_testalert` texts are
  `TEST`.
- Players with no verdict are unknown, never "clean": the file only states verdicts that admins set.

**Size and cleanup**
- About 180 bytes per traced bullet, 150 per kill or near miss, 2-30 KB per card. A test server with 4 bots and a
  planted cheat on every hit wrote ~350 KB in 4 minutes (73 % cards); a normal server writes far less (cards are
  capped at 20 per player per map).
- The export has its own share: **10 % of `rs_ac_max_mb`** (300 MB by default), on top of the cards' share. Day
  files older than `rs_ac_learn_days` go at map load. Then the oldest go first until today has room again (as
  much room as the biggest earlier day used, at least 1 MB, at most `rs_ac_learn_mb`). Today's file is never
  deleted: when it is full anyway, it stops at a `cut` line, and the health log warns (`learn lines N dropped N`).
- A day that goes past midnight during a map: the new file starts with `day`, `cfg` and a `map` line with
  `ev` `continue` (checked every 3 s).
- The export never causes recordings, demos or cards to be deleted.

**Getting it (wsad)**: download only the days you do not have yet, one file at a time, from
`/home/cod4x/.callofduty4/aimlog/export/`. Yesterday's file is complete; today's grows until midnight.
`python3 tools/learn.py <day files...>` prints a first report (per map: kills, distance, time to kill, HS %,
hits per bullet; per test: reports and near misses at 50 / 75 / 90 % of the line; verdicts; dropped lines).
Bots are left out unless `--bots`; test-cheat lines (`"tc":1`, section 5b) unless `--test`. A `fight` line's `d` field
ends with `track_err,follow_ms` since v2.5 (older lines have none).

## 4f. Wall witnesses (v2.3 part 5a, record only)

DMA cheats (a second PC reads the game memory and moves a real mouse) leave no DLL and draw nothing on the game
screen, and screenshot cleaners hide internal wallhacks. None of them can hide **what the player shoots at**:

- **Autowall**: a bullet reaches an enemy body through a wall while that enemy was hidden from the shooter. Split by:
  never on his screen this life or seen earlier, heard (footsteps / gunfire) or silent, first bullet of a burst or
  spraying. Confirmed wallbang kills are counted on their own.
- **Cover**: a bullet stops on a wall while a hidden enemy stands within 48 units of the line behind it, even when
  nothing is hit. Shots with a visible enemy within 150 units of the bullet line do not count (he shot at someone
  he saw). Shotgun pellets count once per shot.
- "Seen" = on his screen with a clear line (the visibility logger's 45 degree cone, about the edge of the screen).
- Each player is compared with the **same map on the same server** (`aimlog/maps_wall.txt`, one row per
  `map@port`, shared safely by several servers): the never-seen silent share of his autowall shots and the
  never-seen silent share of his cover shots (near an enemy who was never on his screen this life and made no
  sound - firing into cover where a target just ducked does not count), as a z. Suspects (watched, proof this
  visit) and watch mode never feed the norm, nobody is compared with his own counts, and one player adds at most
  25 % of a map's new counts.
- "Heard" covers footsteps within 1500 units and any gunfire in the last 2 s. On small maps almost every enemy is
  heard, so the never-seen silent numbers stay low there for everyone; the hidden counts (heard or not) are kept too.
- Without the visibility logger (`rs_vislog 1`) the wall witnesses count nothing (no data must never read as
  "everyone hidden").

**Record only.** The judge kinds `autowall` and `cover` start at **0 points**: a z above `autowall_z` / `cover_z`
(with at least `autowall_min` / `cover_min` shots) writes a 0-point line in his `judge.log` and never counts toward
WATCH. Raise the points in `judge.txt` once real players' data shows where normal players sit.

Where it shows:
- `rsac <player>`: ` WALL     this map: autowall N (N hidden, N never-seen silent), cover N near (N never-seen silent) of N
  (record only)`.
- His `events.log`: `autowall kill (record only)` for a wallbang kill on a hidden, never-seen, silent enemy (no
  demo is started, no card, no folder mark).
- `aimlog/plugin/health.log` map end: `wall witness: N autowall shots, N cover eligible, N cover near, N ms`.
- Learning export: a `wall` line per player per map and an `autowall_kill` line per kill on a hidden enemy;
  `python3 tools/learn.py <day files>` prints `== wall witnesses (record only)` with the p50 / p90 / p99 per map.

Also new in part 5a: the default module rules list `bad mayhembot*` (a public CoD4 cheat injected as
`mayhembot.dll`). Existing installs keep their own `aimlog/modrules.txt`: add that line by hand.

## 4g. Aim witnesses (v2.3 part 5b, record only)

A mouse-moving cheat (DMA + KMBox) or a smooth internal aimbot still has to **aim**, and its aim looks different
from a hand's. Part 5b records one **fight** per enemy that comes into a checked player's view (the visibility
logger's 45 degree cone), until a kill, a death, the enemy out of sight for over 1 s, or 10 s. At most 4 fights per
player are open at once (a nearer enemy replaces the farthest). Per fight:

- **Reaction**: ms from the enemy appearing to the crosshair on his body, and to the first shot. Sight comes in
  100 ms ticks, so every fight starts 0-100 ms late - the same for everyone. Not measured when the crosshair was
  already within 5 degrees (that is pre-aim, its own witness).
- **Aim path** (start to on-target + 300 ms): overshoot, corrections (the aim turning back along the line to the
  target by 0.15 degrees or more - one mouse count never counts), straightness, when the peak speed comes in the
  first movement, and **prop** (how closely the speed follows the remaining error - an aimbot that moves a fixed
  share of the error every tick scores about 1.0, a hand starts slow while the error is largest). The movement is
  spread over a fixed 8 ms time grid before speeds are read, so fps (30 to 1000) and the mouse's polling rate (125
  or 1000 Hz) do not change these numbers (unit test `t_polling_fps`). The step-timing spread is not measured:
  frame timing drives it.
- **Aim point**: where on the enemy's body the first shot on target sits (height share of his body). Per map the
  spread of those heights: an aimbot aims at the same height every time.
- **Trigger**: ms from the crosshair entering the body (moving at 60 deg/s or more, fire up) to the shot.
- **Lead side** (shot.inc.c, every hit where his screen was off the hitbox): was the crosshair **behind** the
  enemy's sideways movement (lag - normal) or **ahead** of it (the silent-aim side)? Counted, never judged.
- **Lock-on** (v2.5, wsad 11-20: "when it locks on it stays there like a laser"; "some aimlocks just softly adjust
  the aim towards the hitbox"). From the first moment the crosshair is on the enemy, 2 s of his view and the enemy's
  movement on the 8 ms grid:
  - `track_err`: while on the enemy and the enemy crosses the view at 10 deg/s or more, how far his view's movement
    differs from the enemy's, per degree the enemy moved. An aimlock follows exactly (about 0); a hand wobbles and
    lags (about 1).
  - `follow_ms`: the enemy changes direction (a strafe: 20 deg/s one way, then 20 deg/s back) while he follows him:
    ms until his view turns too. A human sees it and then reacts (about 150-300 ms); an aimlock reads the position
    and turns within 1-2 commands, however smooth it is.
  Unit-test models: hard lock 0.00 / 0 ms, soft lock 0.19 / 40 ms, a hand with 200 ms reaction 1.30 / 176 ms
  (60, 125 and 333 fps). Only fights where he really tracked a moving enemy count - an instant one-shot gives nothing.
  `rsac <player>` shows ` LOCK-ON  track error X, turns with a strafe after Y ms` for this map (`-` = not enough yet).
- **Recoil** (Linux, every real bullet from the shot hook): how far the view lifts in the 150 ms after the shot.
  Under 0.3 degrees = a no-kick bullet. A weapon switch in that window (qs / switch binds) is never counted. Per map
  and weapon class with 10+ bullets: his **share** of no-kick bullets (`nokick`) against other players' shares -
  a human pulls down and some presses fire no round, so about 15 % no-kick is normal; a no-recoil cheat is near 100 %.

Every number is kept **per weapon class** (`sniper` = M40A3, R700, Barrett, Dragunov, M21; `auto` = other rifles,
SMG, LMG; `other` = pistols, shotguns) and compared three ways. **Windows server build:** the weapon cannot be
read, so fights are only exported (class -1), never compared or added to the norm. A round restart (S&D rounds)
drops open fights; the map's numbers go on.
1. **The server's players** (`aimlog/aim_norm.txt`, one histogram per number per `port@class`, shared safely by
   several servers). Same rules as the wall norm: suspects, watch mode and rig cheat bots never feed it, nobody is
   compared with his own fights, one player adds at most 25 %. A player's map median is compared with the
   **other players' medians** (one per player and map with 15+ fights), so a player who is simply good stays inside
   the spread of good players. Until a class has **500 fights** (`aim_norm_min`) and **20 player-maps**
   (`aim_norm_players`) nothing is compared: `rsac` shows `norm learning: N / 500 fights, N / 20 players`.
2. **His own past** (`aim.txt` in his folder, one line per map and class with 10+ fights): 2 or more numbers far
   better than his own last 30 maps -> `aimjump`.
3. **Bursts** (a cheat switched on for some fights only): 3 of his last 8 fights each robot-like in 2 of 3 groups
   (reaction, path, trigger) while his map overall looks normal -> `aimburst` and an `events.log` line.

**Record only.** The judge kinds `react`, `aimpath`, `aimpoint`, `trigger`, `aimjump`, `aimburst`, `lockon` start at
**0 points** (judge.log lines only, never WATCH). judge.txt keys: `react_z`, `aimpath_z`, `aimpoint_z`, `trigger_z`,
`lockon_z` (3), `aimjump_z` (3.5), `aim_min` (15 fights of one class on the map), `aim_norm_min` (500), `aim_norm_players` (20), `burst_n` (3),
`burst_win` (8), `burst_score` (2).

**Rapid fire (v2.11, `rapidfire 3`, `rapidfire_min 20`):** fire pressed again within 5 ms of the last press. On a week
of UPT data one mayhembot user did it 407 times, all 115 other recorded players together twice (a worn mouse
chatters at 6-15 ms). The engine still fires only when the gun is ready, so it is a weak sign, not proof.
**Forged module list (v2.11, `dll_forged 5`):** every one of 2198 real answers (240 PCs, CoD4X 21.1-21.8, CodTV, Wine)
had ntdll, kernel32, user32, d3d9, mss32, ws2_32, winmm, a CoD4X/CodTV client module, 63+ modules and 10+
processes; a list without them is edited. Note: the new mayhembot (manual-mapped) leaves NOTHING in the list -
behaviour checks catch it. **aimpath (v2.11):** its numbers have two groups of honest players, so the scale is now
at least the 99 % tail of the other players (no more z 20-240 on ordinary maps); still record only.

**Recoil gives points since v2.10** (`recoil 3`, `recoil_z 5`, `recoil_min 20`): on a week of real UPT data (230 players,
~80 000 sniper fights) a map with z above 5 on 20+ fights came only from no-recoil users - none of ~1440 other
player-maps. Recoil alone never makes WATCH (one kind); recoil + silent on one map does. An old judge.txt that still
has the untouched `recoil 0` / `recoil_z 3` lines is updated once at map start (health.log says so); edited lines stay.

Where it shows:
- `rsac <player>`: ` AIM      this map: N fights, reaction N ms (class), outside norm: <kinds> (record only)`.
- `aimlog/plugin/health.log` map end: `aim witness: N fights, N capped, N bursts, N ms`.
- Learning export: a `fight` line per fight and an `aim` line per player, class and map;
  `python3 tools/learn.py <day files>` prints `== aim witnesses (record only)` with p1 / p50 / p99 per number.

Test results (wsad on the test server, 2026-11-16, sniper mod):
- **The server sees the kick**: a sniper shot lifts the view 6.9-8.9 degrees unscoped, 1.5-4.2 scoped, spread over
  about 150 ms (mouse untouched). About 15 % of a human's shots lift under 0.3 degrees.
- **Fake KMBox** (`tools/rig/kmfake.py`, test server only): at its default setting the aim point gave it away
  (spread 0.024 against 0.085-0.137 for wsad); a humanised setting (0.3 degree jitter) was not caught by the aim
  point. The aim path is read from the **last sub-movement** before on-target, because a DMA aimbot only pulls once
  the hand has brought the crosshair close.
- wsad's switch binds (qs, Mouse4 fire + weapon switch) looked normal.

## 4h. Screenshot cleaners (2026-11-20)

A screenshot is made by the **player's own game**, so a cheat can hide itself before the picture ("ss cleaner").
The server cannot stop that. RS-AC makes the picture **prove when it was taken** - without showing the player anything.

### Taking a screenshot (only on command)
`rsac ss <player>` (console / rcon, admins) - a screenshot of his screen. Taking one makes his game stutter a
little, so RS-AC takes **none by itself** (wsad 11-20): no alert / watch screenshots unless `set rs_ac_ss 1`, no
probes unless `set rs_ac_ss_probe <min>`. A new one waits until his last picture has arrived.
**Timed to a fight:** `rsac ss` waits until he is in a fight (an enemy within 30 deg of his view for 0.5 s), at most
30 s, then sends the request - so every screenshot tells the behaviour check something (`set rs_ac_ss_fight 0` =
send at once). `aimlog_client <slot> ss` still sends at once.

### The state check (invisible, on by default)
Nothing is drawn: the player sees nothing and cannot tell he is being checked (wsad 11-20). Every picture already
carries a clock and fingerprints the server knows: the **round timer** (bottom left), the **compass / minimap**
(his view direction), where he stands, his weapon, kill messages. From the moment a request leaves, RS-AC writes
15 s of those values, 20 a second, to `aimlog/ss_state/<date>_<time>_s<slot>.txt`:
```
# RS-AC screenshot state: wasd (slot 4), probe request left 2026-11-20 09:38:22, his timer 5:14
# ms_after;timer_ms;timer;yaw;pitch;x;y;z;weapon
0;314120;5:14;-42.8;12.2;687;2407;28;35
400;313720;5:13;-101.3;6.7;713;2422;28;35
```
How to check a picture: its `arrived` line in `aimlog/ss.log` names the state file. Read the timer in the picture
and find the rows with that timer; the compass there must match `yaw` (0 = E, 90 = N, -90 = S, 180 = W) and the
place / weapon must fit.
| Picture shows | Means |
|---|---|
| a timer in the file and a matching view | a fresh capture, taken at that row (to ~0.5 s) |
| a timer **above** the first row (more time left) | taken **before** the request: an old / prepared picture |
| the timer fits but the view / place never occurred in those rows | not his screen at that moment |

wsad's test (official client 21.8, 11-20): 4 of 4 pictures matched, captured 0.4-2.75 s after the request (timer
5:13 + compass S-SW + a fresh kill; timer 6:05 + on a ladder + compass SE-S). The timer counts like the file
(whole seconds, rounded down). Limits: no timer without a time limit, no HUD at all in **hardcore** (then only the
view and place in the 3D picture, by eye). Off switch: `set rs_ac_ss_state 0`.

**One picture at a time:** the official client answers two requests close together with ONE picture, so a new
request now waits until the last picture has arrived (or 2 min), and until he plays (a full-screen menu covers
the HUD - the watch screenshot at map start waits until he has spawned + 3 s).

### The yellow picture code (test servers only, off by default)
`set rs_ac_ss_code 1` shows the player a yellow number top right (under the money) before each request:
**R x 1000 + k** (R new per request, k = 50 ms frames since it appeared); `ss.log` says at which frame the request
left. Exact to 50 ms and works in hardcore, but the player SEES it - so only for testing clients. Needs the new
`_aclog.gsx` in the mod (source mod/_aclog.gsx, in a release install/_aclog.gsx -> the mod's crazy/_aclog.gsx);
ss.log says `NOT shown` without it. `rs_ac_ss_code_ms` = how long it stays (15000). Tests 11-20: CodTV 4 of 4,
official client 9 of 9 right with the final version (captures 1.0-4.8 s after the request).

### The behaviour check (cleaners that switch the cheat off - czBypass type)
A cleaner like czBypass sends a fresh, real picture: it switches its cheat off around the capture. Then the cheat
plays "human" in exactly the seconds after a screenshot request. RS-AC measures, 20 times a second, for every
player whose screenshot is taken:
- **on target**: his view within 1.5 deg of a visible enemy (aimbots / aimlocks push this up),
- **behind-wall tracking**: his view within 4 deg of an enemy hidden behind a wall (wallhack; needs `rs_vislog 1`),
both counted only while an enemy is within 30 deg of his view.
After each request: the 3 s after it, written to `aimlog/ss.log` (`behaviour;before ...; after ...`). Every 10-25 s
it also takes a **control moment** (the same measure, no request, no screenshot - free) to learn his ordinary 3 s.
**SSDROP** (his events.log + ss.log, record only) = in the 3 s after requests he is on target / tracking through walls
at most half his ordinary rate, in at least 3 requests and 2 of 3 of those that could tell, and so much more often
than in his control moments that chance is below 1 in 1000 (binomial) - OR (since 11-20, wsad in game) his
**average** in the 3 s after at least 8 requests is at most 0.6 of his ordinary average and far below it (z >= 4).
The second path is for a good player with a soft aimbot: while the cleaner pauses the cheat he is still often on
target by hand, so only about half his windows are low (wsad's test: 17 % after his screenshots vs 38 % ordinary,
4 of 8 windows low - the first path never flagged that).

How many screenshots it needs (`tests/ss`, 1000 simulated visits each, fights of changing intensity):
| Screenshots of him | timed to fights (`rsac ss`): aim / wall + cleaner caught | at random moments | legit flagged |
|---|---|---|---|
| 5 | 33 % / 27 % | 3 % / 2 % | 0-0.1 % |
| 8 | **87 % / 93 %** | 35 % / 33 % | 0-0.3 % |
| 12 | 98 % / 100 % | 78 % / 81 % | 0.2 % |
| 16 | 100 % / 100 % | 94 % / 97 % | 0-0.2 % |
(A strong legit player - 20 % on target, 8 % behind walls - 16 screenshots: 0.5 % flagged. It is record only: an
SSDROP line means "look at his demo", never a ban on its own.)
A soft aimbot on a good player (36 % on target with it, 17 % by hand while it pauses - wsad's numbers), timed:
8 screenshots 15 %, 16 screenshots 53 %, 24 screenshots 81 % caught; a very good legit player (25 %), 24
screenshots: 0.2 % flagged; the same aimbot without a cleaner: 0 %. It tests players who are on target at least 8 % /
track behind walls at least 5 % of the time normally; chance must be below 1 in 1000. Control moments are timed to
fights the same way, so the comparison stays fair.
So take **about 8 screenshots** of a suspect over a few maps (`rsac ss <player>` - one or two per map). A cheat that stays on during
screenshots is never flagged by this (0 of 1000) - the other checks catch that one. A cleaner that pauses for
less than ~2 s is mostly missed.
Found on the way (rig 11-20): comparing the 3 s after a request with the 10 s before it called legit bots cleaners
(a busy fight followed by a calmer moment happens all the time) - hence the control moments.

Test it: `rsac testcheat ssclean <player>` + e.g. `aim soft` / `wall` on him - his test cheats then pause
`rs_ac_tc_sspause` ms (4000) after each of his screenshot requests, exactly like a cleaner. Rig: 
`linux_server/ssb_rig.sh <port> <seconds> 2` (bots' aim pauses after each request) vs `... 1` (no pause).

### What it cannot catch
A cleaner that switches its drawing off and lets the real capture run (czBypass: holds the request 100 frames,
0.1-0.8 s) gives a fresh picture - its extra delay is smaller than the client's own random 1-5 s, so the picture
alone cannot show it; the behaviour check above can, if the cheat's aim / wall tracking pauses too. A cleaner that
hides only drawn boxes (ESP) and keeps the aim on gives an honest-looking picture and no behaviour drop - for that
one the other RS-AC checks (wall witnesses, aim witnesses) have to do the work.

### Timing lines (research data only)
After each request RS-AC also watches 5 s of his frame times and writes when his game stalled (taking the picture
stalls it ~50-60 ms). Matches the picture code within 0.1 s (wsad 11-20), but a clean client stalls 1-4 s after
the request or not visibly at all, so these lines are **not** a sign of anything: no points, no judge, no alert.

Settings (rcon `set ...`, live):
| Dvar | Default | Meaning |
|---|---|---|
| `rs_ac_ss_state` | 1 | the invisible state check: 15 s of timer / view / place / weapon per screenshot request |
| `rs_ac_ss_fight` | 1 | `rsac ss` / probes wait for a fight (max 30 s); 0 = send at once |
| `rs_ac_ss_code` | 0 | 1 = the yellow picture code (test servers - the player sees it; needs the new `_aclog.gsx`) |
| `rs_ac_ss_code_ms` | 15000 | how long the number stays on his screen (ms) |
| `rs_ac_ss_probe` | 0 | 0 = off. N = an extra screenshot at a random moment every ~N minutes (0.5-1.5 N) |
| `rs_ac_ss_probe_all` | 0 | 0 = probes only for players on watch; 1 = everyone (test servers) |

Where to look: `aimlog/ss.log` (all requests, codes, arrivals), `players/<folder>/ss.txt` (his), `rsac <player>`
(`SCREENSHOTS ...` row). Pictures: `screenshots/`. Cropping the corner for reading: `python3 linux_server/ss_crop.py <jpg>`.

Rig check (WSL, NOKEY build only): `bash linux_server/ss_rig.sh [port] [seconds]` - test-only switch
`rs_ac_ss_testbots 1` sends bots through the whole path (probe, marker, code shown + confirmed, ss.log / ss.txt).
In game: `bash linux_server/ss_play.sh` (port 28995, probes every ~1 min) + `ss_watch.sh`.

## 5b. Testing on your own server: test cheats and drawing (v2.5)

You do not need real cheats to test RS-AC (public cheat packs carry trojans - wsad's "Mombot" did). The server
can **make cheat-like play itself**: every command a player sends passes the server before the game runs it, and
RS-AC can change it there - exactly what a cheat in the player's game would have sent. The server never sees a
cheat, only commands (view angles, buttons, timing) and the DLL list, so this tests every RS-AC check that looks
at play. It cannot test the DLL-list check (no cheat DLL) or screenshot cleaners.

**Locked.** Test cheats only work when ALL of these hold - so they can never run by accident on a real server:
1. `rsac mode test` (rs_ac_mode test),
2. `set rs_ac_testcheats 1` (off by default; not set by any mode),
3. the command comes from the server console / rcon, or from an admin (admins.txt or CoD4X power 80),
4. a Linux server (the Windows build says so and does nothing).
If any of them stops holding, every test cheat switches off at once. They also switch off at every map change and
when the player leaves.

**Everyone knows.** While any test cheat is on, every player sees `TEST CHEATS ON - an admin is testing the
anti-cheat on this server` once per map and when he joins. A real player it is switched on for is told privately
(`RS-AC: an admin switched a TEST cheat ... ON/OFF for you`). Every switch goes to `aimlog/plugin/health.log` and
his `events.log` (`TEST CHEAT;silent ON;by wsad`).

**Detected as usual, marked TEST** (wsad 11-19/20). RS-AC judges a test-cheat player exactly like anyone else -
alerts, admin messages, points, even WATCH - so you see the whole chain. Everything it writes about him **for the
rest of that map** is marked:
- `alerts.log` and his `events.log` lines end with `;TEST`, admin chat says `[RS-AC][TEST]` / `[RS-AC digest][TEST]`;
- his `judge.log` lines end with `;TEST`, and a watch started by them says `TEST: ...`;
- shot cards and learning-export lines get `"tc":1` (`tools/learn.py` leaves them out unless `--test`);
- the judge counts TEST points only on their own map; test maps never become his own-past rows (`aim.txt`,
  `form.txt`) and never feed the aim / wall norms of other players.
**Cleaned by itself.** At the next map start RS-AC cleans every player who had a test cheat that map: his TEST lines
in `judge.log` and `events.log`, his TEST cards and the watch the test started go; one line stays in his `events.log`
and in health.log (`TEST CHEAT;clean: 3 judge lines, 4 events, 3 cards, test watch;by auto at map change`).
`alerts.log` and the learning export keep their TEST-marked lines, so you can still see what was caught. During the
map everything is there to look at (`rsac <player>`). Want to keep the TEST lines for longer? `set rs_ac_tc_autoclean 0`,
then clean by hand when you are done: **`rsac testcheat clean <player>`** (after the map ended - lines written at map
end are TEST too).
Since v2.6.1 a test map never reaches his long-term score (`players/scores2.txt`: the HISTORY line, `aimlog_top`) -
before, the TEST alerts stayed there after the clean (VPS 11-20). Old TEST counts from v2.5 / v2.6 stay in that
file; `aimlog_clear <player>` hides him from `aimlog_top`. To keep a test for later: `set rs_ac_tc_autoclean 0`, then
copy `aimlog/players/<his folder>/`, `aimlog/export/`, `aimlog/ss.log`, `demos/`, `screenshots/` before cleaning.

### Words (`<player>` = slot, part of a name or P-id. Left out: yourself when typed in game as an admin; by rcon -
the server cannot tell who sent it - the only real player online. With several players online, name him:
`rcon rsac testcheat silent wsad`)
| Type | What it does |
|---|---|
| `rsac testcheat` | what is on, for whom, and what each cheat did so far (commands, aimed, silent / nospread shots, trigger presses), the settings |
| `rsac testcheat help` | every word, short |
| `rsac testcheat aim snap [player]` | **aimbot, instant**: the view jumps onto the nearest enemy inside `rs_ac_tc_fov` and stays locked |
| `rsac testcheat aim soft [player]` | **aimlock, smooth**: each command turns `rs_ac_tc_smooth` (15 %) of the way to the target - curved, human-looking |
| `rsac testcheat aim closet [player]` | **closet aim**: only when he already aims within 3 deg, a small pull after a random 30-120 ms |
| `rsac testcheat silent [player]` | **silent aim**: only the shot looks at the target; his screen never moves |
| `rsac testcheat trigger [player]` | **trigger bot**: fires when his crosshair is on an enemy (after `rs_ac_tc_delay` ms) |
| `rsac testcheat nospread [player]` | **no-spread**: every bullet flies exactly to the crosshair centre, also hip-fire, moving and jump-scoped |
| `rsac testcheat wall [player]` | **wallhack**: red markers over every living enemy's head, through walls, only for him (needs the new `crazy/_aclog.gsx` in the mod; no `developer 1`). Aim / silent then also take enemies behind walls |
| `rsac testcheat <mode> off [player]` | one mode off (e.g. `rsac testcheat aim off wsad`) |
| `rsac testcheat off [player]` | every mode off. By rcon without a player: **off for everyone** |
| `rsac testcheat clean <player>` | remove his TEST lines, cards and test watch now (normally done by itself at the next map start; a player is always needed) |

Modes add up (`aim soft` + `trigger` + `wall` = a typical "legit" cheat config).

### Settings (rcon `set ...`, live)
| Dvar | Default | Meaning |
|---|---|---|
| `rs_ac_testcheats` | 0 | 1 = test cheats allowed (with `rs_ac_mode test`) |
| `rs_ac_tc_fov` | 30 | aim / silent only take enemies within this many degrees of the view |
| `rs_ac_tc_smooth` | 0.15 | `aim soft` / `closet`: share of the remaining angle per command (smaller = slower, more human) |
| `rs_ac_tc_bone` | 0 | aim at 0 head, 1 neck, 2 chest, 3 the closest of the three. Real bones from the server's skeleton (the same the hitbox traces use); `rsac testcheat` shows how many aim points came from real bones |
| `rs_ac_tc_delay` | 50 | trigger bot: ms on target before it fires (0 = at once) |
| `rs_ac_tc_key` | 0 | aim only while 0 always, 1 holding ADS, 2 holding fire (like most real aimbots' hold key) |
| `rs_ac_tc_show` | 1 | 1 = aim also **turns his screen** (the server changes the view offset it sends him); 0 = only the server's view locks, his screen stays (bullets still go to the target) |
| `rs_ac_tc_autoclean` | 1 | at the next map start, clean every player who had a test cheat (0 = keep the TEST lines; clean by hand) |
| `rs_ac_tc_debug` | 0 | 1 = one server-console line per test-cheat bullet: his own view, the view the cheat sent, where it wanted the bullet, where the bullet really went (`bullet-want 0.00 deg` = perfect) |

### How they work (for the curious)
- The bullet of a command is made from the view **before** the game runs that command (CoD4: `ps->viewangles` +
  sway, in `ClientThink_real` before `Pmove`). Silent, no-spread and the trigger therefore put the shot view there too.
- No-spread uses the engine's own spread: the same seed (the command time) and spread size the game will use, and
  calls the engine's `Bullet_Endpos` to know where the bullet would go - then turns that one command the other way.
  Measured in game (wsad, jump-scopes): 1.2-7.7 deg off without, 0.00-0.13 deg with.
- Bot Warfare bots set their own view from their script every frame, so on **bots** silent / no-spread / aim show
  little. Test with a human (yourself).

### What RS-AC caught in wsad's first runs (11-20, sniper mod)
| Test cheat | RS-AC |
|---|---|
| aim snap | SNAP alerts (5-20 deg snaps onto the head) |
| silent | SILENT + SILENTHB (proof: hits while the screen was 1.4-1.8 deg off the real hitbox) |
| nospread | NOSPREAD (proof) on hip-fire; scoped / jump shots show as SILENT + SILENTHB (the turned command looks like silent aim) |
| wall | WALLHACK once (tracking a hidden enemy for 5 s) |
| aim soft / closet, trigger | no alert - only the record-only witnesses (reaction 406 ms vs 972 ms for players; the lock-on witness, section 4g) |

### Seeing shots and hitboxes in your game (drawing)
For checking single shots, not needed for detection: `aimlog_showhb <your slot> <slot|all|off>` (the exact hitboxes
a bullet was tested against) and `aimlog_showshots <your slot> <slot|all|off>` (every bullet: green hit, red miss,
blue = the same bullet from his screen view). Section 5 has the details.
- Needs `set rs_ac_drawtools 1` on the server (`rsac mode test` sets it once) and a Linux server.
- **Depends on the client:** wsad saw the lines on the VPS in **CodTV 1.1.0 without** `developer 1`; the official
  CoD4X client on the local test server needed `developer 1` (start the game with `+set developer 1` - the RS mod
  blocks it in the console; `linux_server/join_test.bat` does it). `developer 1` is not `sv_cheats`.
- Your slot: `rcon status` (the `num` column).
- Each picture freezes ~3 s; at most one per second (every line is a network message and costs the watcher ping).
- **Off:** `set rs_ac_drawtools 0` stops all drawing at once (read every frame) - also type `aimlog_showhb <your slot> off`
  / `aimlog_showshots <your slot> off`, or drawing resumes when drawtools is switched on again.
- Wall markers (above) are different: live waypoint icons, no `developer 1`, from the mod's GSC.
- Detection never needs `developer 1` or drawtools - only the drawing does.

## 5. Advanced and older commands, single settings

Everything here is optional: the menu and the `rsac` words (section 0) cover daily work. The older
`aimlog_*` commands below still work exactly as before (`rsac help all` lists them).

New admins: `rsac` (section 0) covers normal work. Everything below still works and gives every number.

**All of these work live by rcon** (`rcon set <dvar> <value>`), no restart, and also as `set ...` lines in
`server.cfg`. A value set by rcon is lost at a server restart; put it in `server.cfg` to keep it.

### On/off switches
| Dvar | Default | Meaning |
|---|---|---|
| `rs_ac` | 1 | **master switch.** 0 = the whole anti-cheat idle: nothing judged, recorded or sent. 1 = back on at once |
| `rs_ac_record` | 1 | 0 = no `aim_*.bin` recordings (live tests, alerts, scores and `alerts.log` keep working) |
| `rs_ac_alerts` | 0 | 0 = **shadow mode** (log only); 1 = private messages to online admins |
| `rs_ac_demo` | 1 | suspect demos: a player's first alert in a map starts a server demo of him only |
| `rs_ac_ss` | 0 | 1 = automatic screenshots (first alert in a map + every map while watched). Default 0 since 11-20: a screenshot stutters his game a little, so take them by hand: `rsac ss <player>` |
| `rs_ac_ss_state` | 1 | invisible state check per screenshot (section 4h) |
| `rs_ac_ss_code` | 0 | 1 = yellow picture code, test servers only (section 4h) |
| `rs_ac_ss_probe` | 0 | extra screenshots every ~N min for players on watch (section 4h); 0 = off |
| `rs_ac_ss_probe_all` | 0 | 1 = probes for everyone, not only watched players (section 4h) |
| `rs_ac_clean` | 1 | the plugin's own cleanup at every map change (0 if a cron job does it instead) |
| `rs_ac_cards` | 1 | shot cards (section 4d). 0 = none written. Read at map load |
| `rs_ac_learn` | 1 | the learning export (section 4e). 0 = no day file written (old ones are still cleaned up). Read at map load |
| `rs_vislog` | 0 | 1 = the GSC visibility logger runs (`crazy/_aclog.gsx`); needed for WALLHACK + the scores. Read at map load. (The same file also holds the test-cheat wall markers, section 5b - they run without `rs_vislog`, only when a test cheat asks for them) |
| `sv_autodemorecord` | 0 | CoD4X built-in: demo of **every** player (~1 GB/hour). Not needed any more - suspect demos replace it |

### Tuning
| Dvar | Default | Meaning |
|---|---|---|
| `rs_ac_lock_ms` | 500 | LOCK alert: one locked-on run this long (humans: ~24 ms) |
| `rs_ac_wh_sec` | 5 | WALLHACK alert: seconds of real hidden tracking per 30 min alive on the map, at least this (then every +10 s) |
| `rs_ac_wh_ep_ms` | 300 | WALLHACK: a moment counts only once it follows the hidden enemy this long (0 = every brush, the old test) |
| `rs_ac_keep_days` | 2 | days to keep recordings / demos without an alert |
| `rs_ac_rec_keep` | 1 | v2.8: which map recordings stay: 0 alert only, 1 alert or watched player, 2 every map with players |
| `rs_ac_keep_proof_days` | 30 | v2.21: days a map recording with a proof (`aim_..._P.bin.gz`) is kept; the size cap `rs_ac_max_mb` takes them last |
| `rs_ac_shared` | (empty) | v2.20: one folder that ALL your servers on this host can write (absolute path, the same on each). Every proof is noted there; when a player with proof on one of your other servers joins, the admins online hear it and `#ac` shows it on his page. Information only - staff decide. Empty = off. |
| `rs_ac_rec_pack` | 1 | v2.8: packed `.bin.gz` recordings (0 = old raw `.bin`) |
| `rs_ac_keep_alert_days` | 14 | days to keep recordings / demos with an alert |
| `rs_ac_max_mb` | 3000 | size cap for aimlog + demos together. Shot cards get their own 10 % share of it and never cause deletions |
| `rs_ac_cards_map` | 20 | flagged shot cards per player per map (more are counted as dropped). Read at map load |
| `rs_ac_cards_normal` | 6 | normal kill cards per map (at most 8, one per player). Read at map load |
| `rs_ac_learn_days` | 30 | days a learning day file is kept (section 4e). Read at map load |
| `rs_ac_learn_mb` | 200 | cap per day file; never more than the export's share (10 % of `rs_ac_max_mb`). Read at map load |
| `rs_ac_learn_testday` | (empty) | TEST ONLY: `YYYY-MM-DD` used as today's date for the day file (midnight test) - never on a live server |
| `rs_ac_top_min` | 10 | minutes alive before `aimlog_top` ranks a player |
| `rs_ac_joinnote` | 1 | 0 = no "is on watch" join notes (they also need `rs_ac_alerts 1`) |
| `rs_ac_digest_min` | 15 | minutes between admin digests (only with `rs_ac_alerts 1`) |
| `rs_aimlog_full` | 0 | 1 = record every command (tests only - big files). Read at map load |
| `rs_ac_bots` | 0 | 1 = also judge bots (test rig only) |
| `rs_ac_hbdebug` | 0 | 1 = one console line per hitbox-checked kill (on / how far off the real hitbox) |
| `rs_ac_modules` | 0 | 1 = ask every player for his program + DLL list (20 s after joining, every `rs_ac_modules_min`, at alerts, and since v2.16 at his first proof on a map) and flag it (section 2d). The install config sets 1 |
| `rs_ac_modules_min` | 10 | minutes between list requests while he plays |
| `rs_ac_mod_rare` | 2 | RARE = this many players or fewer have the item |
| `rs_ac_mod_minplayers` | 30 | RARE only once this many players are recorded (before: numbers only) |
| `rs_ac_modtest` | 0 | 1 = allow `aimlog_modules <slot> <file>` (test servers only) |
| `rs_ac_drawtools` | 0 | 1 = allow `aimlog_showhb` / `aimlog_showshots` (test servers only) |
| `rs_ac_drawtime` | 30 | how long the lines from `aimlog_showshots` stay on screen (engine units; raise it if they vanish too fast) |
| `rs_ac_hbplant` | 0 | TEST ONLY: every verified kill becomes a planted silent shot turned this many degrees off (self-test of the hitbox chain) - never on a live server |

### Console / rcon commands (need CoD4X admin power 80, or rcon)
| Command | What it does |
|---|---|
| `aimlog_stats` | status (anti-cheat / recording / alerts), and per player: team, aim commands, silent/snap/wall/lock hits, hidden tracking this map, longest lock, pre-aim at reveal this map, `[admin]`, `[WATCH until ...: reasons]`, the judge's points (this map / 24 h), `id` / `steam` / `guid` |
| `aimlog_top [N]` | the N (10) most suspicious players over **all games**: pre-aim at reveal (silent: hits/reveals and z vs. the same maps; audible), hidden tracking s/h, in view s/h, alerts S/N/W/L, IDs |
| `aimlog_player <slot or id>` | one player's whole picture: every score explained, flick-shot timing, his last 5 odd moments (his `events.log`), his demos |
| `aimlog_person <slot \| P-id \| steam id \| player id>` | (v2.3) who he is: person ID, every name / Steam ID / player ID, verdict, his folder, and **who he is probably the same as** (and why) |
| `aimlog_link <slot \| P-id> <P-id>` | (v2.3) the two are one person: the second becomes part of the first (final; `players/merges.log` keeps both records) |
| `aimlog_unlink <slot \| P-id> <P-id>` | (v2.3) not the same person: the suggestion goes for good |
| `aimlog_clear <slot or id>` | admin verdict: checked, legit (watch ends, old weak signs stop counting, hidden in `aimlog_top`) |
| `aimlog_mark <slot or id> cheater\|legit\|none` | admin verdict: cheater = permanent watch (announced + recorded whenever he joins); legit = as `aimlog_clear`; none = undo the verdict |
| `aimlog_top all` | `aimlog_top` including cleared players |
| `aimlog_hitbox <slot>` | (Linux server) the engine's bullet trace from that player's view right now: which player and hitbox part it hits, plus his checked kills (on the hitbox before the shot / off / not verifiable / scoped shots whose angles miss). `aimlog_hitbox <eye slot> <target slot>` (was `aimlog_hbcheck`): fast hitbox outline vs a brute-force scan |
| `aimlog_shotlog <slot\|all\|off>` | (v2.0, Linux) one **server console** line per bullet: `shot wsad -> botb head \| 329 units \| spread 0.58 deg (scoped) \| screen OFF his hitbox by 0.26 deg`. A miss shows `MISS` |
| `aimlog_shots <slot>` | (v2.0, Linux) his last 12 bullets: hit / miss, victim, hitbox part, distance, spread, screen on/off the hitbox; plus bullets, enemy hits, hits with the screen off the hitbox, no-spread shots, average hip-fire spread |
| `aimlog_showhb <your slot> <slot\|all\|off>` | (v2.2, Linux, **test servers only**, needs `set rs_ac_drawtools 1` and `developer 1` in your client) **freeze-frame**: at a shot of that player, draws the **exact hitboxes the bullet was tested against** (inside the bullet, antilag included), one outline per body part (red head, orange neck, yellow torso, cyan arms, green legs), edges found with the engine's own hit test to ~0.1 unit. The picture stays ~3 s while the player runs on, so it shows **that shot**, not where he is now. At most one per second (every drawn line is a network message; more made wsad stutter). On a miss it outlines the enemy nearest the bullet (within 5 deg). On the real server use `aimlog_shots` / `aimlog_shotlog` |
| `aimlog_showshots <your slot> <slot\|all\|off>` | (v2.0, Linux, **test servers only**, needs `set rs_ac_drawtools 1` and `developer 1` in your client) draws every bullet of that player for you: **green** = hit, **red** = miss, **blue** = the same bullet fired from his screen view, plus the freeze-frame hitboxes (as `aimlog_showhb`). On silent aim, green goes to the head and blue goes somewhere else |
| `aimlog_modules <slot\|id> [all]` | (v2.1) his flagged programs / DLLs, with how many players have each; `all` = the whole list |
| `aimlog_modfind <text>` | (v2.1) every stored list containing `<text>` (who else has this DLL) |
| `aimlog_modules <slot> <file>` | (was `aimlog_modtest`) test servers only (`rs_ac_modtest 1`): feed a saved list reply as that player's |
| `aimlog_client <slot> [ss\|modules]` | (v2.0) his client version (`xver`), protocol, userinfo, screenshots answered or not, and modules reported. `ss` requests a screenshot now, `modules` requests his DLL list with the corrected id (section 2d) |
| `aimlog_clean` | run the cleanup now and print what it deleted and the folder size |
| `aimlog_testalert <slot>` | a clearly marked **TEST** alert for that player through the real path (alerts.log, admin message if alerts on, suspect demo) - checks the chain, never a verdict |
| `aimlog_testalert <slot> <kind> [text]` | (v2.3 part 2b, test servers) a weak sign of that kind (`silent snap wallhack lock preaim dll_odd dll_rare dll_new dll_newalert form`) for the judge, marked TEST in his `judge.log`. Proof kinds are refused |
| `aimlog_admin` | prints "you have RS-AC admin access" |

CoD4X keeps at most **20 commands per plugin** and does not check it (a 21st overwrites the plugin's memory
table - part 2a had 21). RS-AC registers all 20 (the 20th is `rsac`); a 21st is refused with an error. New words go into `rsac` (e.g. `rsac testcheat`). Test-only commands are folded into
others (`aimlog_testalert <slot> <kind>`, `aimlog_hitbox <eye> <target>`, `aimlog_modules <slot> <file>`).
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
3. **Only if you want to build it yourself instead** (same result):
   ```
   git clone https://github.com/callofduty4x/CoD4x_Server.git && (cd CoD4x_Server && git checkout 184d3b4)
   # put the src/ folder (main.c + the *.inc.c files) next to CoD4x_Server/ and name it rs_aimlog
   sudo apt install gcc-multilib     # once, for -m32
   cd rs_aimlog
   gcc -m32 -std=gnu11 -Wall -O1 -fPIC -c main.c -o main.o
   gcc -m32 -shared -o rs_aimlog.so main.o -lm
   ```
   (`-std=gnu11` matters on a new gcc: without it gcc 15 links glibc 2.38 functions an older VPS lacks.)
4. **Copy** `rs_aimlog.so` into the server's `plugins/` folder, next to `b3hide.so`.
5. **Config:** stop the server (plugins folder: `/home/cod4x/rs-server-files/plugins/`), add to `server.cfg`
   **before** the map loads:
   ```
   loadplugin rs_aimlog
   set rs_ac_alerts 0      // shadow mode first
   set rs_vislog 1         // once the GSC visibility logger is in the mod
   ```
6. **Admins:** create `/home/cod4x/.callofduty4/aimlog/admins.txt` (the folder is `<fs_homepath>/aimlog`,
   NOT inside `rs-server-files/mods/...`; `fs_homepath` in the console shows it). One ID per line, any of the three:
   ```
   76561198278850276                  # wsad (Steam ID)
   2310346613243576114                # CoD4X player ID
   0123456789abcdef0123456789abcdef   # GUID as `status` / B3 show it (the last 8 characters are enough)
   ```
   Get them from `aimlog_stats`: under every player it prints `id ...  steam ...  guid ...`.
   **Read at map LOAD only** - `map_restart` does not reload it, use `map_rotate` / `map <name>`. The console then
   says `rs_aimlog: N admin ID(s) from aimlog/admins.txt`, and `aimlog_stats` shows `[admin]` next to admins.
7. **Key (v2.4):** start the server, type `rsac key`, send wsad the line with the server code, then
   `rsac key set RSAC1-...` and change map once (section 0b). Until then RS-AC checks nothing.
   **Check:** `rsac key` says `OK`, the console shows `rs_aimlog: license: ON - OK`,
   `rs_aimlog: hitbox silent-aim test ON (engine hitbox trace found)`, `rs_aimlog: shot tracing ON` and
   `rs_aimlog: loaded v2.4 (license key OK; ...)`, and `aimlog_stats` lists players.
8. **Cleanup:** nothing to set up - the plugin cleans `aimlog/` and `demos/` itself at every map change
   (section 4). `aimlog_clean` shows the folder size. If you
   run your own cleanup instead, `set rs_ac_clean 0`.
9. **Demos:** leave `sv_autodemorecord 0` - the plugin records a demo of a suspect from his first alert
   (`demos/RSAC_...`). If you turn `sv_autodemorecord 1` on anyway, a flagged player's own demo is kept and
   renamed `RSAC_..._auto.dm_1` (it then holds the moment itself), the rest is deleted after 2 days.
   Server demos are 20 snapshots/s: a one-command silent-aim snap can fall between two; the plugin's numbers
   in `alerts.log` are the proof, the demo is the context.

**Wallhack test:** the visibility logger is in the mod (`crazy/_aclog.gsx`, started from `_general.gsx`, OFF
unless `rs_vislog 1`). It only traces enemies within 45 deg of the crosshair. Measured locally: ~0.3 % of
one CPU core with 8 players (13.8 s vs 13.2 s CPU over 200 s); still about 1-2 % with 18.

## 7. Optional tools (`tools/`, Python 3; numpy for the recording tools)

Not needed to run the anti-cheat - only for a deeper look at a recording.
| Tool | Use |
|---|---|
| `read_aimlog.py <file>` | quick first look at one `aim_*.bin` recording |
| `learn.py <day files> [--bots] [--test]` | first report from the learning export (section 4e); Python 3 only, no numpy |
| `analyze.py <files>` | every test per player for recordings; `--plant-silent N` plants N fake silent-aim shots into a real recording and checks they are found (self-test) |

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
- **Self-check + freeze-frame (v2.2) on the VPS's server binary (Linux, 2026-11-15):** legit bots 5 min:
  0 SELFCHECK, 0 SILENTHB / NOSPREAD (every traced enemy hit confirmed by the game's damage). Planted 4 deg
  silent shots: 70 SILENTHB alerts (3.3-3.9 deg off the real hitbox), 0 SELFCHECK. The first soak found
  wallbang kills the plugin had traced as misses (bullet through a wall) -> the wallbang rule above. Freeze-frame:
  53 drawn in a 3-min run, slowest outline 14 ms (test servers only). Legit bots still raise the older
  command-based SILENT / LOCK alerts (bots turn in 50 ms jumps; the same before v2.2, wsad as a human: 0).
- Bots are not a human control (they aim like bots). **The real proof is shadow-mode data from real players**;
  the pre-aim-at-reveal score especially can only be judged on humans.

## 8b. Getting the VPS data for tuning

**Since v2.3 part 2d the tuning data comes as day files** (section 4e): `aimlog/export/learn_<day>_p<port>.txt`,
one file per day, no names, each complete on its own. Download the days you do not have yet, one file at a time;
nobody on the VPS has to pack anything. Admin verdicts (`aimlog_clear` / `aimlog_mark`) are in every file and are
the labels.

The rest stays on the VPS in `/home/cod4x/.callofduty4/aimlog/` for admins: `scores.txt`, `maps.txt`,
`alerts.log`, the player folders and the raw `aim_*.bin` recordings (2 days; maps with an alert 14 days). Those
hold names and IDs, so they are not for sharing.

## 9. Rollout

1. **Shadow mode** on the VPS (`rs_ac_alerts 0`) for a few weeks: record + score, nobody is told anything.
   Measure the honest players' real spread, the CPU cost of the visibility logger, and the disk use.
2. Tune thresholds so honest players stay far below them; check every flagged player in demos.
3. Turn on admin messages (`rs_ac_alerts 1`).
4. Later, once proven: private admin Discord channel.

## 10. Build on Windows (local test server)

```
D:\Games\cod4x_dev\mingw32\bin   (MinGW i686 8.1)    CoD4x_Server @ 184d3b4    implib\libcom_plugin.a
gcc -m32 -Wall -O1 -mtune=core2 -c main.c -o main.o
gcc -m32 -shared -s -static-libgcc -o rs_aimlog.dll main.o -L../implib -lcom_plugin   (-s: v2.4, no internal names)
copy rs_aimlog.dll "D:\Games\Call of Duty 4 Server Test\plugins\"
```
The import library is generated from the server exe: `gendef cod4x18_dedrun.exe` then
`dlltool -d cod4x18_dedrun.def -D cod4x18_dedrun.exe -l libcom_plugin.a`.

## Lag witness (v2.25, record only)

A fake-lag switch (IW3SR's "artificial latency / packet loss", lag macros) holds a player's own commands back for
100-500 ms and then sends them in one burst: on the server he freezes, then jumps, and is harder to hit. Every
command carries the time his game made it; the server knows when it arrived. A command made on time but delivered
late is a **hold**. A frozen game (alt-tab, loading) makes no commands, so it is never a hold; a stall of the server
itself delays everyone and is skipped.

Real lag comes at random; a switch is used in fights. Each second counts as **fight** when he fired, killed or died
within 2 s, else **calm**. At map end (or when he leaves, 2+ min played) one line per player goes to
`aimlog/lag.log`, and a `lag:` line to `clients.log` when he had any holds:

`lag: ping 48; calm 412 s 0 holds (0.0/min); fight 171 s 37 holds (13.0/min); hold ms med 252 p90 270 max 410; regular 86%; server stalls skipped 0; HOLDS MOSTLY IN FIGHTS (record only)`

- `regular` = share of holds within 25 % of the median length: a switch set to a fixed value repeats itself.
- `HOLDS MOSTLY IN FIGHTS` = 6+ holds, 1+ min of fights, and the fight rate at least 3x the calm rate + 0.5/min.
- No points, no alert, no judge: the numbers first have to show where honest connections end. Holds shorter than
  100-240 ms (depends on his packet rate) are not counted. The cost is a few additions per command; nothing is sent.

## Hit registration tally (v2.26, record only)

"Some players are harder to hit." For every fully scoped bullet RS-AC already knows the shooter's screen (the view
he clicked on, with the bullet's own spread) and the exact hitboxes at that moment (antilag on). Per TARGET per map
it now counts:

- screen on his hitbox, bullet hit him;
- screen on his hitbox, bullet hit **no player** (the case players complain about);
- bullet hit him with the screen off his hitbox.

At map end (or when he leaves) one line per target goes to `aimlog/hitreg.log`, with who missed him:

`2026-12-11 20:14:03;mp_toujane_beta;Bella;pid 123;model playermodel_dnf_duke;scoped shots with the shooter's screen on his hitbox 14: bullet hit him 11, missed 3 (21%); hits on him with the screen off his hitbox 2; missed by wasd x2, aR x1`

The model is his body model at his last tallied shot (UPT VIP / prestige skins are custom models, and a model
carries its own hitboxes). One extra trace per missed scoped bullet (a few thousand a day). No points, no alert: the numbers first show how
often it happens, on which days and against which players (compare with `aimlog/lag.log` for the same map).

## Skin hitbox audit (v2.27, Linux, record only)

Custom player skins carry their own hitboxes, and some are broken. On UPT (12-10) `boba_fett` and `darth_maul` have
NO hitbox on the torso bones back_low and back_mid, so chest shots pass through; `carnage`, `mandalorian` and `ash`
have boxes far bigger than the body. Since v2.27:

- The first time a body model is seen on a player in a map, RS-AC reads its hitbox table (body + attached head) and
  writes one line to `aimlog/skins.log`, measured against the stock body (body_mp_usmc_sniper):

  `2026-12-11 20:14:03;mp_toujane_beta;model boba_fett;hitboxes 17;torso 2384 in3 (46% of a stock body);biggest box 19x9x8 in (0.6x the biggest stock box);all boxes 9407 in3 (79% of stock);SMALL TORSO (chest shots can pass through)`

  Verdicts: `normal`, `SMALL TORSO` (torso boxes under 60% of stock), `OVERSIZED` (one box over 3x the biggest stock
  box, or all boxes over 2x stock). Abnormal skins are also printed in the server console.
- `hitreg.log` (v2.26) only sees shots that were on the server's own hitbox, so it was blind to a skin with no torso
  boxes. A fully scoped bullet that hit nobody is now also tested against the stock torso boxes placed on the nearest
  enemies' own back_low / back_mid bones. Passing through one is counted per target (`bullets that hit nobody but went
  through a stock body's torso on his bones N` in `hitreg.log`) and per skin at map end in `skins.log`.

Cost: a distance check per enemy per missed scoped bullet, and two bone matrices for an enemy within 40 in of the
line. No points, no alert, nothing sent to players. The fix for a broken skin is in the mod (its model files), not in
RS-AC. Windows servers: not available (the engine functions it needs are Linux only).

## 11. Version history

What changed in each release (moved here from the README, 2026-12-18).

Since v2.8 map recordings are packed (5-8x smaller) and kept only for maps with an alert or a watched player
(`rs_ac_rec_keep`, `docs/GUIDE.md` section 4) - a 24/7 server no longer piles up files.
Since v2.9 a cheat that fires on every shot writes one `burst +N more` line instead of hundreds, and a cheater
who spoofs his player ID / GUID (mayhembot) is merged into one person when his PC, name and cheat DLL match.
Since v2.9.1 WALLHACK counts only moments that follow a hidden enemy for 300 ms or more, and its limit grows
with the player's time alive on the map (5 s per 30 min) - sniper players no longer trip it by sweeping angles.
PC fingerprints skip standard folders and stock user names (fewer false same-PC links).
Since v2.10 (tuned on a week of real UPT data) **no recoil** gives judge points, and an admin who joins gets ONE
chat line with everything caught since his last visit (even weeks ago); the list is on the `#ac` **Missed** screen.
Old `aimlog/judge.txt` files are updated by themselves (only the untouched recoil lines).
Since v2.12 cheat rules are **shared**: one catch on any RS-AC server flags that DLL / tool on every server within a
day (signed, with the key list - no update needed).
Since v2.11 `rsac suspects` says in plain words what was found and what to do (`rsac suspects full` = the old
table); new signs **rapid fire** (fire pressed again within 5 ms - a macro) and **forged module list**; admins get
a private **suspicious this map** note (2+ kinds of signs, not proof); a spoofed-ID cheater with silent-aim or
no-spread proof is merged into one person even without a cheat DLL; the aim-path numbers no longer give z 20+.
Since v2.13 the **ghost test** (off by default, `rsac ghost on`): a hidden bot only the tested player is sent,
jumping to spots behind walls - a wallhack / autowall aimbot aims there, a clean player cannot know. Each player is
judged against his own luck (sham jumps with nothing there). See `docs/GUIDE.md` section 2e, with its honest limits.
Since v2.14 the **twin command proof** (on by itself): the mayhembot cheat sends every silent-aim / no-spread shot in
an extra command 1 ms after the one before - the server sees it, even with the cheat DLL hidden. 8 on one map =
proof (`twincmd_min` in judge.txt). Real data: the 3 known mayhembot users 37-4208 on a map, every other player at
most 1. See `docs/GUIDE.md` section 2f. Ghost test: a shot near the ghost now needs the 200 ms lock too.
Since v2.15 the ghost test also catches **silent aim**: the view of a silent-aim cheat never moves, but its bent
shots (in the twin commands) pointing at the hidden ghost on 2 jumps = ghost proof (mayhem's silent aim + auto shoot
+ autowall shoots it through the wall by itself). See `docs/GUIDE.md` section 2f.
Since v2.16 the DLL lists flag two more odd cases (a user's Desktop / Downloads / Documents / Temp on any drive, and a
renamed Windows system DLL outside Windows - 0 of 240 clean PCs), ask for a fresh list at a player's first proof on a
map, and copy his list to `aimlog/export/cheater_lists/` - send those files to wsad to grow the shared cheat rules.
Since v2.17 the **rapid fire tap proof** (on by itself): the new mayhembot v1.2 Rapid Fire presses fire for one frame
every 120-150 ms while the button is held - no 1 ms re-press, so the older rapid fire sign missed it. 8 such taps
on one map = proof (`rapidtap_min` in judge.txt). Real data: the 2 known v1.2 users 9-42 on a map, every other
player at most 3 (mouse-wheel fire binds tap 10-60 ms apart and never count). See `docs/GUIDE.md` section 2g.
Since v2.18 fewer wrong "probably the same" hints: a Windows user / game folder that players with 3 or more
different Steam IDs share (an install folder many people use) no longer counts as "same pc", and old hints
are worked out again when the server starts (real data: 941 hints -> 136; almost all were such folders).
Since v2.19 those old hints really stay gone (v2.18 removed them, but the next save brought them back from the
file: real data 1367 hints -> 247). And when the server cannot write files in its home folder (`fs_homepath`),
the console says so once per map and every admin gets one private chat line - before, the only sign was
"could not open" in the console and no recordings at all.
Since v2.20, if you run several servers on one host: set `rs_ac_shared` (one folder all of them can write) and a
player with proof on one of your servers is announced to the admins when he joins another (info only, staff decide).
See `docs/GUIDE.md` section 4b.
Since v2.21 a map with a proof keeps its recording 30 days (`aim_..._P.bin.gz`, `rs_ac_keep_proof_days`) - the
proof itself can be looked at again weeks later; the size cap deletes these last.
Since v2.22 the DLL check also notices when `MSVCP140` + `VCRUNTIME140` appear in a player's game mid-visit
(mayhem v1.2 started inside the running game): a `# RUNTIME:` line in `aimlog_modules`, a weak sign for the judge, never proof.
Since v2.23 a file that cannot be written is named in `aimlog/plugin/health.log` (`write error:` lines: file, place, reason)
and the last one in `rsac health` - not just a count.
Since v2.24 known client mods are named, not flagged: a player with IW3SR (speedrun client: bunny-hop script,
fake-lag option) gets one yellow admin chat line per visit and a `# CLIENT MOD:` line in `aimlog_modules`. Add your own
with `mod <pattern>|<name>` in `aimlog/modrules.txt`.
Since v2.25 a lag witness records held-then-bursted packets (fake-lag switches) per player per map in
`aimlog/lag.log`, split into calm vs fight time - record only, no alerts, nothing sent to players.
Since v2.26 `aimlog/hitreg.log` counts per target how often a scoped shooter's screen was on his hitbox but the bullet
hit no player (record only) - for "some players are harder to hit".
Since v2.27 `aimlog/skins.log` audits every player skin's hitboxes against a stock body (missing torso boxes,
oversized boxes) and counts missed scoped bullets that went through a stock torso on a broken skin (Linux, record only).
Since v2.28 the ghost test also works from chat: `#ac ghost`, `#ac ghost on` / `off`, `#ac ghost test <player>`.
v2.28 is also the first release whose plugin files really contain v2.24 to v2.27 above (they stayed at v2.23): update yours.
Since v2.29 the DLL check also flags MSVCP140 + VCRUNTIME140 + usp10 loaded as three modules in a row (how mayhem loads them),
on the join list too: a `# TRIO:` line in `aimlog_modules`, a `TRIO` line in `modflags.log` and a weak sign `dll_trio`
(5 points, counts as a DLL kind, never proof). UPT data: 11 players with the pattern, all cheaters or the tester; 0 of ~3600 other lists.
