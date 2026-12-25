# RS-AC guide

RS-AC is a server-side anti-cheat plugin for CoD4X. It reads the commands every player's game sends to the server,
records suspicious play and reports it to admins only. It never kicks or bans. Players install nothing.

1. [Install](#1-install)
2. [License key](#2-license-key)
3. [Daily use](#3-daily-use)
4. [Detection](#4-detection)
5. [Points, watch and proof](#5-points-watch-and-proof)
6. [Admin alerts](#6-admin-alerts)
7. [Program and DLL lists](#7-program-and-dll-lists)
8. [Ghost test](#8-ghost-test)
9. [Screenshots](#9-screenshots)
10. [Files and cleanup](#10-files-and-cleanup)
11. [Player records](#11-player-records)
12. [Shot cards](#12-shot-cards)
13. [Learning export](#13-learning-export)
14. [Lag, hit registration and skin logs](#14-lag-hit-registration-and-skin-logs)
15. [Settings](#15-settings)
16. [Expert commands](#16-expert-commands)
17. [Test servers](#17-test-servers)
18. [Limits](#18-limits)
19. [Version history](#19-version-history)

---

## 1. Install

**Requirements:** CoD4X server 21.2 and outgoing https. Linux is recommended. The Windows build has no bullet tracing and
no program lists, so these are missing there: silent aim hit proof, no-spread proof, recoil, wall shots, hit
registration log, skin audit, DLL checks and test cheats.

1. Copy `install/rs_aimlog.so` (Windows: `rs_aimlog.dll`) into the server's `plugins/` folder.
   Optional check: `sha256sum rs_aimlog.so` must match `rs_aimlog.so.sha256`.
2. Add the lines from `install/server_cfg.txt` to `server.cfg`, before the first map loads.
3. Copy `install/admins.txt` to `<fs_homepath>/aimlog/` and add your admins' IDs.
4. Copy `install/_aclog.gsx` to your mod as `crazy/_aclog.gsx`. If the mod does not start it yet, add
   `thread crazy\_aclog::init();` to a script that runs at every map start, before its first `wait`.
5. Restart the server.
6. Set the license key ([section 2](#2-license-key)).

**`_aclog.gsx`** tells the plugin which enemies each player can see. Without it (or with `rs_vislog 0`) the wallhack
check, pre-aim score, wall shots and aim measurements have no data. The ghost test and the test wall markers also need it.

**Admins:** one ID per line in `admins.txt`: Steam ID, CoD4X player ID or GUID (the last 8 characters are enough).
`aimlog_stats` prints the IDs of everyone online. The file is read when a map loads, not on `map_restart`. Players with
CoD4X admin power 80 or higher are RS-AC admins too.

**Check:** `rsac key` says `OK`, `rsac health` shows no problem, and the console shows:
```
rs_aimlog: license: ON - OK
rs_aimlog: hitbox silent-aim test ON (engine hitbox trace found)
rs_aimlog: shot tracing ON
```

**First weeks:** the default `rs_ac_alerts 0` only logs. Look at the results with `rsac suspects`, then turn on admin
messages with `rsac alerts on` (`set rs_ac_alerts 1` in `server.cfg` to keep it).

**Update:** replace the plugin file, and `_aclog.gsx` when the release notes say so, then restart. The ghost test does not start with
an `_aclog.gsx` that is too old. `rsac health` tells you. The file must replace the copy your mod starts, which can be in another folder
than `crazy/`. Find all copies (Linux): `find / -name _aclog.gsx 2>/dev/null`.

**Remove:** delete `loadplugin rs_aimlog` from `server.cfg` (or type `unloadplugin rs_aimlog`) and `set rs_vislog 0`.

**Works next to B3:** RS-AC adds no `!` commands and no GSC functions. Its admin messages are not written to
`games_mp.log`.

**Changes to the server:** the plugin hooks two engine functions in memory (bullet impact and program list reply). It checks
the server build first, leaves the functions alone if it does not match, and restores them on `unloadplugin`. Bullets
and damage are never changed, except by test cheats ([section 17](#17-test-servers)).

---

## 2. License key

RS-AC needs a key for each server (public IP + port). Without one the server runs normally and RS-AC checks nothing.
Keys are issued by the author, wsad.

1. Type `rsac key`. It prints a line with the server code:
   `RS-AC v2.35 build 3f9a1c | no key | server code: XXXX-XXXX-XXXXX | send the server code to wsad | check 8KQ2`
2. Send the whole line to wsad. You get back a key that starts with `RSAC1-`.
3. Type `rsac key set RSAC1-...` by rcon, or put it in `server.cfg` as `set rs_ac_key "RSAC1-..."`. Change the map once.

Never type the key in chat: CoD4X writes chat to the game log. `#ac key set` is refused for this reason.

**Network:** at every map change the plugin looks up its public IP (`api.ipify.org`, `checkip.amazonaws.com` or
`one.one.one.one`) and downloads the signed key list (`raw.githubusercontent.com`, `cdn.jsdelivr.net` or
`rmeklv.github.io`). This takes 1-2 s during map load. The plugin uploads nothing.

| `rsac key` says | What to do |
|---|---|
| `OK` | nothing |
| `no key` | set the key |
| `typo in key (group N)` | paste the key again |
| `wrong server` | the key belongs to another IP or port: send the line to wsad |
| `server IP changed` | RS-AC keeps working for 3 days: send the new line to wsad |
| `subscription ends` / `ended` | an old monthly key: ask wsad for a new one |
| `cancelled` | the key was withdrawn |
| `no newer key list for N days`, `waiting for the first key list download` | the server cannot reach GitHub. Admins are warned after 5 days, RS-AC stops after 7 |
| `public IP not known` | allow outgoing https on the host |

The server's public status shows `rsac` with the version, key ID and key status, never the key.

---

## 3. Daily use

### In game: `#ac`

An admin types `#ac` in chat. Only that admin sees the line and the answer.

```
RS-AC v2.35 | LIVE | all OK | 12 players
 3 Bob CHEATING - cheat loaded into the game: mayhembot.dll (mayhem cheat) - today 20:14 on mp_crash
 1 Suspicious now (2)   2 Players   3 Server   4 Help   5 While you were away (3)
 #ac <number>   or   #ac <name>
```

- `#ac <number>` picks an item, `#ac back` goes back, `#ac` goes to the start.
- On a player list the number is the player's slot.
- `#ac <name>` finds a player by part of the name, offline players too.
- The menu resets after 5 minutes or a map change.
- Marking a cheater, removing a mark, alerts off, test mode and test cheats need the same command twice within 20 s.

| Screen | Content |
|---|---|
| Suspicious now | the 4 worst players online and why |
| Players | everyone online with their status. `#ac more` = next page |
| A player | findings, then 1 Screenshot, 2 Watch 7 days / Stop watch, 3 Mark legit, 4 Mark cheater, 5 Remove mark, 6 Programs |
| Server | 1 Alerts on/off, 2 Live mode, 3 Test mode, 4 Health, 5 License key. In test mode: 6 Allow/stop test cheats, 7 Test cheats |
| While you were away | who was caught or suspicious since your last visit |

Another prefix: `set rs_ac_menu "?ac"`. No menu: `set rs_ac_menu off`.

### Console and rcon: `rsac`

`<player>` is a slot number, part of a name, or a person ID such as `P28960-000017`. Offline players work too.

| Command | Does |
|---|---|
| `rsac` | who is suspicious now, and problems of RS-AC itself |
| `rsac <player>` | one player: result, proof, signs, programs, next steps |
| `rsac <player> full` | every number (below) |
| `rsac suspects [N]` | the 10 (or N) worst players over all games |
| `rsac missed [days]` | who was caught or suspicious in the last 7 (or N) days |
| `rsac players` | everyone online with their status |
| `rsac find <name>` | search everyone ever seen |
| `rsac dlls` | bad or strange programs of everyone online |
| `rsac dlls <player> [all]` | programs of one player with reasons. `all` = the whole list |
| `rsac dlls find <program>` | who else has a program |
| `rsac ss <player>` | screenshot in the player's next fight |
| `rsac watch` | who is on watch |
| `rsac watch <player> [days]` | record a demo on every map (default 7 days) |
| `rsac watch <player> off` | stop watching. Old weak signs stop counting |
| `rsac legit <player>` | mark as clean: the watch ends, old signs stop counting, new proof still alerts |
| `rsac cheater <player>` | mark as cheater: watched permanently, admins are told at every join |
| `rsac undo <player>` | remove the mark |
| `rsac health` | problems with their fix, what is on and off, disk use |
| `rsac alerts on` / `off` | tell admins in game, or only log |
| `rsac mode live` / `test` / `watch` | server mode (below) |
| `rsac ghost [on\|off\|test <player>\|cancel]` | ghost test ([section 8](#8-ghost-test)) |
| `rsac clean` | delete old recordings now |
| `rsac key`, `rsac key set <key>` | license key |
| `rsac test ...` | test cheats, test servers only ([section 17](#17-test-servers)) |
| `rsac help`, `rsac help all` | commands, with expert commands |

### Results

```
rsac 5
Bobby (slot 5, P28960-000017): SUSPICIOUS, on watch - no proof yet
 Signs:    one-frame aim jump: the view went 12 degrees away for one shot and back - 4 times on 2 maps, last today 20:14 on mp_crash
 Programs: CHECK x.dll - loaded into the game from the Desktop, no other player has it
 Watch:    until 29 Dec 20:14, a demo is recorded every map
 Do:       rsac ss 5                        take a screenshot in the next fight
           rsac watch 5 off                 stop watching
           rsac cheater 5                   mark as cheater (after watching a demo)
           rsac legit 5                     mark as clean (after watching a demo)
 More:     rsac 5 full (all numbers), files in aimlog/players/P28960-000017_Bobby/
```

| Result | Meaning |
|---|---|
| `looks normal` | nothing in the last 24 hours |
| `a few weak signs, no proof` | not enough for a watch |
| `SUSPICIOUS, on watch - no proof yet` | enough different signs, or silent aim 3 times within 24 hours |
| `HACKING TOOL on the PC - no proof of cheating` | Cheat Engine, Process Hacker, IDA or similar was running |
| `CHEATING - proof found` | one of the proof checks in [section 4](#4-detection) |
| `CHEATER, marked by an admin` / `LEGIT, cleared by an admin` | an admin's decision |

Proof stays on the page until an admin marks the player legit. Watch the demo before you decide.

**Lines of `rsac <player> full`:**

| Line | Meaning |
|---|---|
| `POINTS` | points and kinds of signs in 24 h and on this map ([section 5](#5-points-watch-and-proof)) |
| `ALERTS` | proof, one-frame jumps, snaps, aim stuck to heads |
| `GHOST` | ghost test result |
| `WALL` | shots through walls and into cover near hidden enemies. Record only |
| `AIM` | fights, reaction time, what differs from other players. Record only |
| `LOCK-ON` | track error: aimlock about 0, hand about 1. Turning with a strafe: aimlock 0-50 ms, hand 150-300 ms |
| `BEHAVIOUR`, `SCREENSHOTS` | behaviour after screenshot requests ([section 9](#9-screenshots)) |
| `WALLHACK` | wallhack check. Record only |
| `SCORE` | sorts the lists, no verdict |
| `WALLS` | seconds per hour with a silent hidden enemy beside the crosshair |
| `PRE-AIM` | how often the crosshair was already within 5 degrees of an enemy's head when the enemy appeared. `z` compares with other players on the same maps, suspicious from +3 |
| `TRIGGER` | time from crosshair on the head to the shot. A triggerbot has nearly all in the first group |

### Modes

Set `rs_ac_mode` in `server.cfg` or type `rsac mode ...`. A mode change sets these once. Each can still be changed after.

| Setting | live | test | watch |
|---|---|---|---|
| `rs_ac`, `rs_ac_record`, `rs_ac_modules` | 1 | 1 | 1 |
| `rs_ac_bots`, `rs_ac_idtest`, `rs_ac_modtest`, `rs_ac_drawtools`, `rs_ac_hbdebug` | 0 | 1 | 0 |
| `rs_ac_hbplant`, `rs_aimlog_full`, `rs_ac_learn_testday` | off | unchanged | off |
| `rs_ac_alerts` | unchanged | 1 | 1 |
| `rs_ac_only_watched` | 0 | 0 | 1 |

**Watch mode** checks only players on watch and saves CPU. Nobody else is recorded or flagged, and no learning data is
written.

---

## 4. Detection

Every client command is checked, not only the 20 server frames per second. Times are in milliseconds, so frame rate does not
matter. Spectators are never checked. Bots are not judged on live servers.

### Proof

Proof alerts admins at once and puts the player on watch.

| Proof | Stored as | What was measured |
|---|---|---|
| Silent aim hit | `silenthb` | a bullet hit an enemy's hitbox, the same bullet from the player's own screen view would have missed it, and the view was back right after the shot. Uses the server's hitboxes with antilag. Linux |
| No-spread | `nospread` | the weapon had 0.75 to 20 degrees of spread, but the bullet landed on the crosshair (within 20 % of the spread) because the shot command alone was turned against it. Hip fire only. Linux |
| Twin commands | `twincmd` | 8 shots on one map sent in an extra command 1 ms after the last one, with a different aim that is gone right after. Silent aim and no-spread of mayhembot work this way, also when its DLL is hidden |
| Rapid fire taps | `rapidtap` | 8 one-frame fire presses (25 ms at most) on one map, each 100 to 175 ms after the last. Mouse wheel binds, click software and low fps do not count |
| Ghost test | `ghostproof` | the aim, or silent shots, followed a hidden fake player ([section 8](#8-ghost-test)) |
| Cheat program | `dll_bad` | a known cheat in the program or DLL list ([section 7](#7-program-and-dll-lists)). Known hacking tools are reported as such, not as cheating |

Measured over one week with 191 players: users of mayhembot had 37 to 4208 twin commands on a map, everyone else 1 at most.
Rapid fire taps were checked on 2917 recorded player-maps: 19 of 20 maps of its users are found, and nobody else.

**Self-check:** every enemy hit the plugin traces is compared with the damage the game dealt. A shot the game does not confirm
never counts as proof. The log then shows `SELFCHECK`, which is a note about the plugin, not about the player.

### Weak signs

| Sign | Stored as | What was measured |
|---|---|---|
| One-frame aim jump | `silent` | at the shot the aim is off from the commands before and after, which agree |
| Lock | `lock` | the aim stays on a moving head for `rs_ac_lock_ms` (500 ms) without error |
| Rapid fire | `rapidfire` | fire pressed again within 5 ms, 20 times on a map |
| Ghost follows | `ghost` | the aim followed the ghost, not enough for proof |
| Program signs | `dll_odd`, `dll_rare`, `dll_new`, `dll_newalert`, `dll_trio`, `dll_forged` | see [section 7](#7-program-and-dll-lists) |

### Record only

These are measured and stored but give 0 points. Set points in `judge.txt` to use them.

| Sign | Stored as | What was measured |
|---|---|---|
| Wallhack check | `wallhack` | see below |
| Snap | `snap` | the aim rests for 100 ms, then lands on a head in one command |
| Pre-aim | `preaim` | the crosshair is already at enemies before they appear, compared per map |
| Form | `form` | a sudden jump against the player's own last 30 maps, or results that hardly vary |
| Recoil | `recoil` | share of shots without kick, compared with other players |
| Autowall, cover | `autowall`, `cover` | shots at hidden enemies through walls and into cover |
| Aim measurements | `react`, `aimpath`, `aimpoint`, `trigger`, `lockon`, `aimjump`, `aimburst` | reaction, aim path, aim height, trigger time, lock-on, jumps against the own past, short bursts of robot-like fights |

Aim measurements are kept per weapon class (sniper, automatic, other) and compared with other players on the server. The
comparison starts at 500 fights and 20 player-maps per class.

### Wallhack check

Measures whether the view turns with enemies the player can neither see nor hear. Honest players turn with them about as
often as against them (51 of 100). Each usable moment needs:
- no visible enemy from 0.5 s before to 1.3 s after, and no shot from 0.4 s before to 1 s after,
- an enemy 250 to 5500 units away, within 11 degrees of the crosshair, not visible for 2 s,
- no running within 1000 units in the last 3 s, and no UAV,
- an enemy movement of at least 0.7 degrees, with the player's own movement removed.

The newest 600 moments (about 3 hours of play) count, over all maps.

| Strength (120+ moments) | Result |
|---|---|
| below 3 | nothing |
| 3 to 5 | shown in `rsac <player> full` as a little unusual |
| 5 and more (`wallhack_z`) | the sign `wallhack`, 0 points |

Measured on 228 hours of recordings: 100 regular players stayed below 5 (two reached 3 to 4). One proven wallhack user
reached 6.9. Results need 1 to 3 hours of play. `rsac legit <player>` starts the count over.

---

## 5. Points, watch and proof

Weak signs give points. A **watch** starts when both are true:
- the points reach `watch_points` on one map or `watch_points_day` in 24 hours,
- at least `watch_kinds` different kinds of signs gave points.

One kind alone never starts a watch, with one exception: `silent_min` one-frame aim jumps within 24 hours. Each kind adds
at most `cap_<kind>` points per map (default: 2x its points).

A watch lasts `watch_days`. The player's demo is recorded on every map.

`aimlog/judge.txt` is created at the first start. Changes apply from the next map. Invalid lines keep the default and are
listed in `rsac health`. Proof cannot be configured except for the two `_min` counts.

| Key | Default | Meaning |
|---|---|---|
| `watch_points`, `watch_points_day` | 10, 20 | points for a watch: one map, 24 hours |
| `watch_kinds` | 2 | different kinds needed (minimum 2) |
| `watch_days` | 7 | length of a watch |
| `silent`, `silent_min` | 3, 3 | points, and count within 24 h that starts a watch alone (minimum 2). `silent 0` turns both off |
| `lock` | 3 | points |
| `rapidfire`, `rapidfire_min` | 3, 20 | points, presses per map |
| `ghost` | 5 | points |
| `dll_odd`, `dll_rare`, `dll_new`, `dll_newalert` | 3, 1, 2, 4 | points |
| `dll_trio`, `dll_forged` | 5, 5 | points |
| `twincmd_min`, `rapidtap_min` | 8, 8 | count per map for proof |
| `wallhack`, `wallhack_z` | 0, 5 | points, strength (minimum 3) |
| `snap`, `preaim`, `form`, `recoil` | 0 | points |
| `autowall`, `cover`, `ghostslide` | 0 | points |
| `react`, `aimpath`, `aimpoint`, `trigger`, `aimjump`, `aimburst`, `lockon` | 0 | points |
| `preaim_z`, `preaim_min` | 3, 8 | limit, enemies needed on the map |
| `form_steady_mad`, `form_steady_hs`, `form_steady_acc` | 3, 40, 35 | variation, headshot %, accuracy % for "too steady" |
| `autowall_z`, `autowall_min` | 3, 5 | limit, shots needed |
| `cover_z`, `cover_min` | 3, 20 | limit, shots needed |
| `react_z`, `aimpath_z`, `aimpoint_z`, `trigger_z`, `lockon_z` | 3 | limits |
| `recoil_z`, `recoil_min` | 5, 20 | limit, fights needed |
| `aimjump_z` | 3.5 | limit against the player's own last 30 maps |
| `aim_min`, `aim_norm_min`, `aim_norm_players` | 15, 500, 20 | fights on the map, fights and player-maps needed for a comparison |
| `burst_n`, `burst_win`, `burst_score` | 3, 8, 2 | robot-like fights, within the last N fights, groups of 3 |
| `cap_<kind>` | 2x points | most points one kind adds per map |

---

## 6. Admin alerts

Normal players never see anything. With `rs_ac_alerts 1` online admins get private chat lines:

| When | Line |
|---|---|
| proof, once per player per 2 minutes | `[RS-AC] Bob: CHEATING - silent aim: a bullet hit while the crosshair was 0.84 degrees off the enemy` |
| hacking tool | `[RS-AC] Bob: hacking tool running on the PC: ProcessHacker.exe (shows and changes running programs) - no proof of cheating` |
| a watch starts or renews | `[RS-AC] Bob: SUSPICIOUS, now on watch: the aim jumped away and back on 3 shots (no proof, please spectate)` |
| 2 or more kinds of signs on one map | `[RS-AC] Bob looks suspicious on this map: one-frame aim jumps, file from a strange place (no proof, please spectate)` |
| a player with proof or on watch joins | `[RS-AC] Bob (slot 3) joined: CHEATING - cheat loaded into the game: ...` |
| an admin joins | who of them is playing, and `While you were away (3 days): 2 players caught or suspicious - Bob, Bobby` |
| every 15 minutes | `[RS-AC] Still playing: Bob (proof of cheating), Bobby (on watch) - #ac 1` |
| proof on another of your servers | `[RS-AC] Bob joined: CHEATING proof on another server: ...` |
| known client mod, once per visit | `[RS-AC] Bob uses the CoD4QOL client mod - not a cheat, your server rules decide` |
| RS-AC has a problem | `[RS-AC] needs attention: ... (rsac health)` |
| new version, once per admin | `[RS-AC] New version: v2.35 is out, this server runs v2.34. Download: ...` |

Every finding is also written to `aimlog/alerts.log` with time, map, player, IDs and value. Repeats within 1 s are written
as one `burst +N more` line. Proof always gets its own line.

---

## 7. Program and DLL lists

CoD4X and CodTV clients send a list of running programs and of DLLs loaded in the game when the server asks. RS-AC asks 20 s after
joining, every 10 minutes, at alerts and at the first proof on a map. Linux servers only.

**Privacy:** the lists show every program a player runs. Give only admins access to `aimlog/`.

| Mark | Meaning | Effect |
|---|---|---|
| `BAD` | known cheat, injector, debugger or memory tool | admin message |
| `ODD` | DLL loaded from Temp, Downloads, Desktop or Documents, without a path, or with a Windows system name outside Windows | sign `dll_odd` |
| `NEW-AT-ALERT` | DLL that appeared right after an alert | sign `dll_newalert` |
| `NEW` | DLL loaded during play | sign `dll_new` |
| `RUNTIME` | `MSVCP140` and `VCRUNTIME140` loaded during play, as mayhem v1.2 does | counts as `NEW` |
| `TRIO` | `MSVCP140`, `VCRUNTIME140` and `usp10` loaded in a row, as mayhem does | sign `dll_trio` |
| `RARE` | 2 players or fewer have it, once 30 players are recorded | sign `dll_rare` |
| `MOD` | known client mod, such as IW3SR or CoD4QOL. Not a cheat | admin message once per visit |
| `PROXY` | game folder DLL with a name often used for injection (`d3d9.dll`, `dinput8.dll`). DXVK and ReShade use these too | stored only |
| `GAMEDLL` | unknown DLL in the game folder | stored only |

A list that no real client sends (standard Windows or game files missing) gives the sign `dll_forged`. A rare program alone never
makes a player suspicious.

**Rules:** `aimlog/modrules.txt` is created at the first start. Changes apply from the next map.

```
bad <pattern>|<name>     always flagged, wins over every other rule
ok <pattern>             never flagged
proxy <pattern>          marked PROXY
mod <pattern>|<name>     named to admins once per visit
```

`*` matches anything. `%game%` = game folder, `%client%` = CoD4X/CodTV folder, `%user%` = Windows user folder,
`%win%` = Windows folder, `#` = version number folder.

- Always active: `bad` for Karma Bot and czBypass, `mod` for IW3SR and CoD4QOL. In the game's `miles` folder only the 6
  original files are trusted.
- **Shared rules:** the signed key list adds rules for cheats found on any RS-AC server. A shared `bad` wins over your `ok`.
- **Cheater lists:** at the first proof on a map the player's list is copied to `aimlog/export/cheater_lists/`. Send these
  files to wsad to add new cheats to the shared rules. They contain player data.

---

## 8. Ghost test

A bot (the ghost) is shown only to the tested player's game, always hidden behind cover. It appears at random spots for
about 1 second. A clean player cannot know where it is. A wallhack or aimbot reads its position and the aim follows. About
1 in 3 jumps is empty (a control), so every player is compared with their own chance rate.

| Command | Does |
|---|---|
| `rsac ghost on` / `off` | test players on watch and suspects automatically, plus a few clean players per map as control. Off by default |
| `rsac ghost test <player>` | test one player now. Needs `rsac ghost on` and 2 free public slots. About 40 s, up to 12 jumps |
| `rsac ghost cancel` | stop the running test |
| `rsac ghost` | status and the clean rate of this server |

The same works in game: `#ac ghost ...`.

- **Proof:** at least 5 follows in 2 tests, with odds below 1 in a million. Before the server has 500 clean jumps the
  result says `learning` instead of proof.
- **Follow:** the aim must stay on the ghost for 200 ms. Jumps do not count while a real enemy is in view, the player takes
  damage or is already turning.
- **Silent aim at the ghost:** silent shots bent onto the ghost on 2 real jumps and no control jump are proof.
- **Visibility:** the ghost makes no sound, cannot be hit, and hides before the player could see it. It is named `[BOT]...`, as the
  CoD4X master server requires. Its scoreboard row shows only during a test.
- **Mod file:** needs the `_aclog.gsx` of v2.35 or newer. With an older file no test starts.
- **Game rules:** the mod does not count it for rounds, teams or scores. No test starts during a map or kick vote.
- **Tested game types:** dm, war, sd, sab, snr, koth, dom, kc.

Results: `aimlog/ghost.txt`, the player's page and an admin message for proof.

---

## 9. Screenshots

`rsac ss <player>` takes a screenshot during the player's next fight (waits up to 30 s). The picture arrives in
`screenshots/` after 35 to 50 s. The player's game stutters briefly, so RS-AC takes none by itself unless you set
`rs_ac_ss` or `rs_ac_ss_probe`. The game refuses while its window is not active.

**Is the picture real?** Cheats can hide during a screenshot or send an old picture. For 15 s after each request RS-AC
records the player's round timer, view, position and weapon in `aimlog/ss_state/`. The `arrived` line in `aimlog/ss.log` names the
file. Compare it with the picture:

| Picture shows | Meaning |
|---|---|
| timer, compass and place match a row (`yaw`: 0 = E, 90 = N, -90 = S, 180 = W) | taken after the request |
| a timer above the first row | taken before the request |
| a matching timer, but another view or place | not the player's screen at that moment |

Without a round timer or HUD (hardcore), compare the view and place only.

**Behaviour after requests:** some cheats switch off around a screenshot. RS-AC compares the 3 s after each request with the
player's normal play: time on target, and time following enemies behind walls. A clear drop is written as `SSDROP` (record
only, no points). Take about 8 screenshots over several maps. In simulations 8 screenshots found 87 to 93 % of such cheats and
flagged 0.3 % of clean players at most.

---

## 10. Files and cleanup

Everything is in `<fs_homepath>/aimlog/`, `<fs_homepath>/demos/` and `<fs_homepath>/screenshots/`. If `fs_homepath` is
empty, the server folder is used. **Never put `aimlog` inside a mod folder:** players can download mod files.

| File | Content | Kept |
|---|---|---|
| `aimlog/admins.txt` | admin IDs | yours |
| `aimlog/judge.txt`, `modrules.txt` | points, program rules | yours |
| `aimlog/alerts.log` | every finding | 8 MB, then one `.old` file |
| `aimlog/players/` | player records and folders ([section 11](#11-player-records)) | forever, clean players 90 days |
| `aimlog/aim_*.bin.gz` | recording of a map | 2 days |
| `aimlog/aim_*_A.bin.gz` | recording of a map with an alert | 14 days |
| `aimlog/aim_*_P.bin.gz` | recording of a map with proof | 30 days |
| `aimlog/clients.log` | client version, screenshot answers and list summary per visit | same |
| `aimlog/modflags.log` | every program mark | same |
| `aimlog/modules_db.txt` | how many players have each program | 8192 items |
| `aimlog/maps.txt`, `maps_wall.txt`, `aim_norm.txt` | what is normal per map and weapon class | forever |
| `aimlog/ghost.txt` | ghost test results | forever |
| `aimlog/ss.log` | screenshot requests | same |
| `aimlog/ss_state/` | game state per screenshot request | 30 days |
| `aimlog/lag.log`, `hitreg.log`, `skins.log` | see [section 14](#14-lag-hit-registration-and-skin-logs) | same |
| `aimlog/shots/normal/` | shot cards of normal kills | 2 days |
| `aimlog/export/` | learning export, cheater lists | 30 days (learning export) |
| `aimlog/plugin/health.log` | self-test, counters and warnings per map | last 5000 lines |
| `aimlog/plugin/catches.txt` | list behind "While you were away" | |
| `demos/RSAC_<map>_<name>_<TEST>_...dm_1` | demo of a suspect, from the first alert on a map | 14 days |
| `demos/RSAC_..._info.txt` | player, IDs, test and time of that demo | 14 days |
| `screenshots/RSAC_...jpg` | screenshots | 14 days |

Cleanup runs at every map change. `rs_ac_max_mb` (3000 MB) limits `aimlog` and `demos` together: the oldest files go first,
files with proof last. Player records and settings are never deleted.

By default only recordings of maps with an alert or a watched player are kept (`rs_ac_rec_keep`).

`sv_autodemorecord` is not needed. Server demos hold 20 frames per second, so a one-frame aim jump can be missing in the
demo. The numbers in `alerts.log` and the shot card hold the exact moment.

---

## 11. Player records

Every player gets a permanent person ID such as `P28960-000042` (server port + number). `aimlog/players/index.txt` lists all
Steam IDs, player IDs, GUIDs and names of each person.

- **Linked automatically:** same Steam ID or same CoD4X player ID, unless both records have different Steam IDs.
- **Changed IDs:** some cheats give the player a new ID at every join. If both records have proof, the same PC folder and the same
  name, and no Steam ID, they are merged.
- **Suggested only:** same IP, IP network, PC folder, GUID or name. `aimlog_person <player>` shows these.
  `aimlog_link` / `aimlog_unlink` decide.
- **IP addresses are never written.** Files hold salted fingerprints. Keep `players/salt.txt` private.

Folder of a player, `aimlog/players/<person ID>_<name>/`:

| File | Content |
|---|---|
| `summary.txt` | IDs, names, first and last visit, mark, alert counts, suggested links, last 10 events |
| `events.log` | every event with map, time, value, demo file and time in the demo |
| `judge.log` | every sign with its points |
| `watch.txt` | end, start and reasons of the watch |
| `form.txt`, `aim.txt`, `follow.txt` | results per map, aim numbers, wallhack check |
| `modules/list.txt` | latest program and DLL list |
| `ss.txt` | screenshot requests |
| `shots/` | shot cards |

**Several servers on one host:** set `rs_ac_shared` to one absolute path that all servers can write to. When a player with proof on
one server joins another, admins get one private line. Players are matched by Steam ID, or by GUID or player ID when a
Steam ID is missing. Nothing happens automatically.

---

## 12. Shot cards

A shot card is a JSON file with everything about one flagged moment: the aim of both players from 1 s before to 1 s after, every
bullet, the target's hitboxes at that moment, and the player's screen view.

- **Flagged:** `aimlog/players/<folder>/shots/`. The path is in the `events.log` line. Up to 20 per player per map.
- **Normal kills** for comparison: `aimlog/shots/normal/`. Up to 6 per map, labelled `unflagged`.
- **Kept:** weak signs 14 days, normal kills 2 days. Cards with proof, and cards of players on watch or marked as cheater,
  stay as long as the player's folder.
- Cards use at most 10 % of `rs_ac_max_mb`. When that is full, no new cards are written.

**Viewer:** open `tools/viewer.html` in a browser and drop the card on the page. It works offline.

| Colour | Meaning |
|---|---|
| green / red | bullet that hit / missed |
| blue | the player's screen view at the shot |
| dashed white | aim of the shot command |
| faint blue | view after the shot |
| orange | the target and its path. The part that was hit is yellow |

The panel states whether the bullet and the screen view were inside or outside the hitbox, and by how much.
Left / right arrow = one command, Space = play, Home = back to the shot, drag = rotate, wheel = zoom, right-drag = pan.
Walls are not shown. Cards from Windows servers have no bullets or hitboxes.

---

## 13. Learning export

`aimlog/export/learn_<date>_p<port>.txt` holds the facts behind every decision, one JSON object per line. It is used to
tune limits and find errors. The files stay on your server unless you send them.

- **No personal data:** players appear only as record numbers. Names, Steam IDs, player IDs, GUIDs, IPs, program names and chat
  are never written.
- **Lines:** `day`, `cfg`, `map`, `kill`, `shot`, `shotjudge`, `selfcheck`, `near`, `report`, `judge`, `form`, `preaim`, `client`,
  `verdict`, `card`, `wall`, `autowall_kill`, `fight`, `aim`, `health`, `cut`.
- **Size:** 200 MB per day at most, 30 days, and 10 % of `rs_ac_max_mb` in total.
- **Off:** `set rs_ac_learn 0`.

---

## 14. Lag, hit registration and skin logs

These logs are record only: no points, no alerts.

**`aimlog/lag.log`** finds lag switches. A command made on time but delivered late is a hold. One line per player and map
compares holds in fights with calm moments:

`lag: ping 48; calm 412 s 0 holds (0.0/min); fight 171 s 37 holds (13.0/min); hold ms med 252 p90 270 max 410; regular 86%; server stalls skipped 0; HOLDS MOSTLY IN FIGHTS (record only)`

- `regular`: share of holds within 25 % of the median length. A switch repeats the same length.
- `HOLDS MOSTLY IN FIGHTS`: 6 or more holds, and at least 3 times the calm rate + 0.5 per minute.
- `REFUSED COMMANDS N`: commands with a fake time stamp that the server ignored. A normal game sends none.

**`aimlog/hitreg.log`** shows how often scoped shots miss although the shooter's screen was on the target. One line per target and
map:

`2026-12-11 20:14:03;mp_crash;Bob;pid 123;model body_mp_usmc_sniper;scoped shots with the shooter's screen on his hitbox 14: bullet hit him 11, missed 3 (21%); hits on him with the screen off his hitbox 2; missed by Bobby x2, Alex x1`

**`aimlog/skins.log`** (Linux) compares the hitboxes of every player model with a stock body:

| Result | Meaning |
|---|---|
| `normal` | |
| `SMALL TORSO` | torso hitboxes under 60 % of a stock body: chest shots can pass through |
| `OVERSIZED` | one hitbox over 3x the biggest stock one, or all together over 2x |

Fix broken skins in the mod's model files.

---

## 15. Settings

Set them in `server.cfg` or live with `rcon set <name> <value>`. Values set by rcon are lost at a restart.
Settings marked (map) are read when a map loads.

**General**

| Setting | Default | Meaning |
|---|---|---|
| `rs_ac` | 1 | 0 = everything off |
| `rs_ac_key` | empty | license key |
| `rs_ac_mode` | | `live`, `test` or `watch` ([section 3](#modes)) |
| `rs_ac_only_watched` | 0 | 1 = check only players on watch (set by `rs_ac_mode watch`) |
| `rs_ac_menu` | `#ac` | chat menu prefix, `off` = no menu |
| `rs_ac_alerts` | 0 | 1 = private messages to admins |
| `rs_ac_joinnote` | 1 | 0 = no messages at joins |
| `rs_ac_digest_min` | 15 | minutes between "Still playing" messages |
| `rs_ac_ghost` | 0 | 1 = automatic ghost tests |
| `rs_ac_lock_ms` | 500 | length of a lock |
| `rs_ac_top_min` | 10 | minutes played before `rsac suspects` ranks a player |
| `rs_ac_shared` | empty | shared folder for several servers |
| `rs_vislog` | 0 | 1 = visibility log from `_aclog.gsx` (map) |

**Programs**

| Setting | Default | Meaning |
|---|---|---|
| `rs_ac_modules` | 0 | 1 = ask for program lists (set by `rs_ac_mode`) |
| `rs_ac_modules_min` | 10 | minutes between requests |
| `rs_ac_mod_rare` | 2 | RARE = this many players or fewer have it |
| `rs_ac_mod_minplayers` | 30 | players recorded before RARE is used |

**Recordings and disk**

| Setting | Default | Meaning |
|---|---|---|
| `rs_ac_record` | 1 | 0 = no map recordings |
| `rs_ac_demo` | 1 | demo of a suspect from the first alert |
| `rs_ac_rec_keep` | 1 | recordings kept: 0 = maps with an alert, 1 = also with a watched player, 2 = all |
| `rs_ac_rec_pack` | 1 | 0 = unpacked `.bin` |
| `rs_ac_keep_days` | 2 | days without an alert |
| `rs_ac_keep_alert_days` | 14 | days with an alert |
| `rs_ac_keep_proof_days` | 30 | days with proof |
| `rs_ac_max_mb` | 3000 | size limit for `aimlog` and `demos` |
| `rs_ac_clean` | 1 | 0 = no cleanup by the plugin |
| `rs_ac_cards` | 1 | shot cards (map) |
| `rs_ac_cards_map` | 20 | flagged cards per player per map (map) |
| `rs_ac_cards_normal` | 6 | normal cards per map, 8 at most (map) |
| `rs_ac_learn` | 1 | learning export (map) |
| `rs_ac_learn_days`, `rs_ac_learn_mb` | 30, 200 | days kept, MB per day (map) |

**Screenshots**

| Setting | Default | Meaning |
|---|---|---|
| `rs_ac_ss` | 0 | 1 = automatic screenshots at alerts and of players on watch |
| `rs_ac_ss_fight` | 1 | 0 = `rsac ss` does not wait for a fight |
| `rs_ac_ss_state` | 1 | state file per screenshot |
| `rs_ac_ss_probe` | 0 | extra screenshot about every N minutes for players on watch |
| `rs_ac_ss_probe_all` | 0 | 1 = for everyone |

**Test servers only.** Never set these on a live server.

| Setting | Default | Meaning |
|---|---|---|
| `rs_ac_testcheats` | 0 | 1 = allow test cheats (with `rs_ac_mode test`) |
| `rs_ac_tc_fov` | 30 | aim only at enemies within this many degrees |
| `rs_ac_tc_smooth` | 0.15 | `aim soft` / `closet`: share of the angle per command |
| `rs_ac_tc_bone` | 0 | 0 head, 1 neck, 2 chest, 3 closest |
| `rs_ac_tc_delay` | 50 | trigger delay in ms |
| `rs_ac_tc_key` | 0 | aim 0 always, 1 while aiming down sights, 2 while firing |
| `rs_ac_tc_show` | 1 | 0 = the player's screen does not turn |
| `rs_ac_tc_sspause` | 4000 | `ssclean`: pause in ms after a screenshot request |
| `rs_ac_tc_autoclean` | 1 | 0 = keep TEST data after the map |
| `rs_ac_tc_debug` | 0 | 1 = one console line per test bullet |
| `rs_ac_bots` | 0 | 1 = judge bots |
| `rs_ac_idtest` | 0 | 1 = player records for bots |
| `rs_ac_modtest` | 0 | 1 = `aimlog_modules <slot> <file>` loads a saved list |
| `rs_ac_drawtools` | 0 | 1 = drawing commands |
| `rs_ac_drawtime` | 30 | how long lines stay on screen |
| `rs_ac_hbdebug` | 0 | 1 = one console line per checked kill |
| `rs_ac_hbplant` | 0 | turns every confirmed kill into a fake silent shot, N degrees off |
| `rs_ac_ss_code`, `rs_ac_ss_code_ms` | 0, 15000 | 1 = a yellow number on the player's screen dates the screenshot. Visible to the player |
| `rs_aimlog_full` | 0 | 1 = record every command, large files (map) |
| `rs_ac_learn_testday` | empty | date used for the learning export |

---

## 16. Expert commands

For the console, rcon, or admins with power 80.

| Command | Does |
|---|---|
| `aimlog_stats` | status and numbers of everyone online, with IDs |
| `aimlog_top [N\|all]` | number table over all games. `all` includes cleared players |
| `aimlog_player <player>` | all scores, last 5 events, demos |
| `aimlog_person <player>` | names, IDs, folder, suggested links |
| `aimlog_link <player> <P-id>` | join two records. Final |
| `aimlog_unlink <player> <P-id>` | never suggest this link again |
| `aimlog_mark <player> cheater\|legit\|none`, `aimlog_clear <player>` | older forms of `rsac cheater` / `legit` / `undo` |
| `aimlog_client <slot> [ss\|modules]` | client version, or request a screenshot / list now |
| `aimlog_modules <player> [all]`, `aimlog_modfind <text>` | older forms of `rsac dlls` |
| `aimlog_shots <slot>` | last 12 bullets: hit, distance, spread, screen on or off the hitbox (Linux) |
| `aimlog_shotlog <slot\|all\|off>` | one console line per bullet (Linux) |
| `aimlog_hitbox <slot>` | what the player's view hits right now (Linux) |
| `aimlog_testalert <slot> [kind] [text]` | send a TEST alert through the whole chain |
| `aimlog_clean` | cleanup now, with folder size |
| `aimlog_admin` | tells you whether you are an RS-AC admin |

---

## 17. Test servers

### Test cheats

The server can change a player's commands the way a cheat would, to show what RS-AC detects. Linux only.

**Needs all of these:** `rsac mode test`, `set rs_ac_testcheats 1`, and an admin or rcon. Test cheats switch off at every map
change and when the player leaves. While one is on, everyone sees `TEST CHEATS ON` in chat, and the player it is used on is
told.

`rsac test <word> [player]` (or `rsac testcheat`). Without a player: yourself in game, or the only player online by rcon.

| Word | Effect |
|---|---|
| `aim snap` | jumps to the nearest enemy and stays locked |
| `aim soft` | turns smoothly to the target |
| `aim closet` | small pull when already within 3 degrees |
| `silent` | only the shot goes to the target, the screen does not move |
| `trigger` | fires when the crosshair is on an enemy |
| `nospread` | every bullet goes to the crosshair |
| `wall` | markers on enemies through walls. Aim and silent then use hidden enemies too |
| `ssclean` | the other test cheats pause after a screenshot request |
| `twin` | shots go out in an extra command, for `silent` and `nospread` |
| `autoshoot` | fires whenever there is a target |
| `rapid` | held fire becomes one-frame taps. Needs a real player, not a bot |
| `<word> off`, `off` | one off, all off. By rcon without a player: off for everyone |
| `clean <player>` | delete the player's TEST data now |
| `help` | all words |

Findings during a test are marked `TEST` everywhere, never count toward long-term scores, and are removed from the player's record at the
next map start. `alerts.log` and the learning export keep the marked lines. Bot Warfare bots set their own view, so test with
a real player.

### Drawing

Needs `rs_ac_drawtools 1`, a Linux server and, on most clients, `developer 1` in the game of the admin who watches.

| Command | Draws |
|---|---|
| `aimlog_showshots <your slot> <slot\|all\|off>` | every bullet: green hit, red miss, blue = from the player's screen view |
| `aimlog_showhb <your slot> <slot\|all\|off>` | the hitboxes a bullet was tested against, frozen at the shot |

---

## 18. Limits

- No finding does not mean a player is clean.
- Program lists are made by the player's game. Manually mapped DLLs, kernel cheats and DMA hardware do not appear in them. The
  aim checks cover these.
- The ghost test finds cheats that react to hidden enemies. It does not find players who see through walls and do not move their aim,
  or aimbots that only use visible enemies.
- The wallhack check needs hours of play and does not find a careful user who never follows enemies with the aim.
- A screenshot shows only what the player's game sends.
- Aim measurements and logs marked record only are not evidence on their own.

---

## 19. Version history

| Version | Changes |
|---|---|
| 2.35 | Rapid fire proof: mouse wheels, click software and low fps no longer count, older notes of this kind are ignored. Ghost test: does not start with an old `_aclog.gsx`, `rsac health` says so. Program lists: Windows on another drive than C: is no longer reported as fake. New `_aclog.gsx` |
| 2.34 | Commands with a fake time stamp are skipped and counted (`REFUSED COMMANDS` in `lag.log`) |
| 2.33 | Ghost test: no longer holds rounds open, pauses during votes, continues after the ghost was kicked. New `_aclog.gsx` |
| 2.32 | New wallhack check, record only. `rs_ac_wh_sec` and `rs_ac_wh_ep_ms` removed |
| 2.31 | Silent aim alone starts a watch (3 within 24 h). No-spread proof limited to 20 degrees of spread. Snap, pre-aim, form and recoil are record only |
| 2.30 | Answers in plain words. New: `rsac missed`, `rsac watch`, offline players by name, fixes in `rsac health`, new version notice. A rare program alone no longer makes a player suspicious. Fixes for cut rcon answers, `judge.txt`, `admins.txt` and false plugin warnings |
| 2.29 | DLL check: three runtime files loaded in a row (`TRIO`) |
| 2.28 | Ghost test from chat (`#ac ghost`). First build that contains 2.24 to 2.27 |
| 2.27 | Skin hitbox audit (`skins.log`) |
| 2.26 | Hit registration log (`hitreg.log`) |
| 2.25 | Lag log (`lag.log`) |
| 2.24 | Known client mods are named, not flagged (`mod` rules) |
| 2.23 | File write errors with file and reason in `rsac health` |
| 2.22 | DLL check: runtime files that appear during play (`RUNTIME`) |
| 2.21 | Recordings with proof are kept for 30 days |
| 2.20 | Proof shared between servers on one host (`rs_ac_shared`) |
| 2.19 | Old wrong links stay removed. Warning when the server cannot write files |
| 2.18 | Shared install folders no longer link players |
| 2.17 | Rapid fire tap proof |
| 2.16 | DLL check: user folders on any drive, renamed system DLLs, fresh list at proof, cheater list export |
| 2.15 | Ghost test detects silent aim |
| 2.14 | Twin command proof |
| 2.13 | Ghost test |
| 2.12 | Shared cheat rules |
| 2.11 | Signs for rapid fire and forged program lists. "Suspicious on this map" message. Records with changed IDs are merged after any proof |
| 2.10 | "While you were away" message |
| 2.9 | Repeated alerts are written as one line. Records with changed IDs are merged |
| 2.8 | Packed recordings, kept only for maps with an alert or a watched player |
| 2.7 | `#ac` chat menu |
| 2.5 | Test cheats, lock-on measurement |
| 2.4 | License keys |
| 2.3 | Player records, points and watch, shot cards, learning export, health log, `rsac` command |
| 2.2 | Self-check of every hit |
| 2.1 | Program and DLL lists are checked by the plugin |
| 2.0 | Every bullet is traced (Linux) |
