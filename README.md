<p align="center"><img src="docs/rs_logo.png" height="80" alt="RS"></p>

# RS-AC — server-side anti-cheat for CoD4X

A CoD4X server plugin that watches every player's aim (every frame, not 20/s like GSC) and privately tells
**admins only** about aim no human can do. It never kicks or bans: an admin watches the demo and decides.
Nothing to install for players, nothing visible to them.

**Catches:** silent aim (every bullet traced: checked against the server's **real hitboxes** on every hit) · no-spread · snap aimbot · lock-on aimbot · wallhack (live alerts) — plus a score per player
over all games for closet wallhackers who "act normal", and flick-shot timing for triggerbots (`aimlog_top`).
Known suspects are announced to admins and recorded when they join; a flagged player gets a demo. Screenshots of
a player's screen only when an admin asks (`rsac ss <player>`) - nothing automatic, no spam. Admins can also see which client a player runs and the
list of programs and DLLs in his game (CoD4X and CodTV both answer); the plugin flags cheat tools, DLLs
from odd places and DLLs that appear mid-game or at an alert by itself (`aimlog_modules`).

## Install (CoD4X 21.2, Linux)

1. Copy `install/rs_aimlog.so` into the server's `plugins/` folder.
2. Add the lines from `install/server_cfg.txt` to `server.cfg`.
3. Put `install/admins.txt` (with your admins' Steam IDs) into `<fs_homepath>/aimlog/`
   (VPS: `/home/cod4x/.callofduty4/aimlog/`).
4. Restart. The console says `rs_aimlog: shot tracing ON`, `rs_aimlog: hitbox silent-aim test ON` and `rs_aimlog: loaded v2.6.1 ...`.
5. **Key (once per server):** type `rsac key` in the console / rcon. Send wsad the whole line (it has the **server code**).
   He sends back a key: type `rsac key set RSAC1-...` and change map once. `rsac key` then says `OK`.
   Without a key RS-AC checks nothing. The server needs outgoing internet (https) - see `docs/GUIDE.md` 0b.

New admins: type `rsac` - it shows what is going on and what to type next.

The mod part (`install/_aclog.gsx`, the line-of-sight logger) is already in the RS mod. **v2.6.1:** copy the new
`install/_aclog.gsx` over the mod's `crazy/_aclog.gsx` - it also holds the test-cheat wall markers (they only ever
show on a test server, when an admin asks for them) and the yellow screenshot code (`rs_ac_ss_code 1`, test servers). Nothing else to set up: the plugin cleans its own files at
every map change.

## Start here: `rsac` (rcon / console, admins only)

`<player>` = slot number, part of his name, or his P-id. Every screen ends with **Next:** - what to type next.

| Command | What it does |
|---|---|
| `rsac` | overview: is it working, who looks suspicious, who is on watch |
| `rsac <player>` | one player: verdict, watch, live tests, signs, aim (incl. lock-on), DLLs, his folder |
| `rsac find <text>` | everyone ever seen with that text in a name (also players who left) |
| `rsac watch <player> [days]` / `off` | demo every map and shot cards for him / stop |
| `rsac ss <player>` | one screenshot of his screen, taken in his next fight (max 30 s) - see Screenshots below |
| `rsac legit <player>` / `rsac cheater <player>` / `rsac undo <player>` | your verdict after watching his demo |
| `rsac health` | is every part of the plugin working |
| `rsac alerts on` / `off` | private admin messages / log only |
| `rsac mode live` / `test` / `watch` | real server / test server / check only players on watch |
| `rsac key` / `rsac key set <key>` | license key state, server code, set the key wsad sent |
| `rsac testcheat ...` | **test servers only** - see below |
| `rsac help` | all words, short |

### Testing RS-AC on your own server (v2.5+)

No real cheats needed: on a **test server** the server itself makes cheat-like play, and RS-AC judges it like a real
cheater (alerts, points, watch) but marks everything **TEST** and cleans it from the player's record by itself at the
next map. Only works with `rsac mode test` + `set rs_ac_testcheats 1` + an admin; every player sees
`TEST CHEATS ON`. By rcon, name the player (`rcon rsac testcheat silent wsad`) unless you are the only one online.

| Command | What it does |
|---|---|
| `rsac testcheat` | what is on and what each cheat did |
| `rsac testcheat aim snap\|soft\|closet [player]` | aimbot: instant lock / smooth lock / small pull near the target |
| `rsac testcheat silent [player]` | silent aim: only the shot looks at the target |
| `rsac testcheat trigger [player]` | fires when the crosshair is on an enemy |
| `rsac testcheat nospread [player]` | every bullet exactly to the crosshair centre |
| `rsac testcheat wall [player]` | red markers over every enemy, through walls, for him only |
| `rsac testcheat ssclean [player]` | screenshot cleaner: his other test cheats pause 4 s after each screenshot request (v2.6) |
| `rsac testcheat <mode> off [player]` / `rsac testcheat off [player]` | one mode off / all off (by rcon without a player: everyone) |
| `rsac testcheat clean <player>` | clean now (normally automatic at the next map; `set rs_ac_tc_autoclean 0` keeps the TEST lines) |
| `rsac testcheat help` | all words and settings (`rs_ac_tc_fov`, `_smooth`, `_bone`, `_delay`, `_key`, `_show`, `_debug`) |

Full details: `docs/GUIDE.md` section 5b.

## Screenshots (v2.6)

RS-AC takes **no screenshots by itself** - a screenshot stutters the player's game a little, so they are only taken
when an admin asks:
- `rsac ss <player>` - waits for his next fight (an enemy near his crosshair, at most 30 s), then asks his game for
  a picture. It arrives ~30-60 s later in the screenshots folder. One at a time per player: a new request waits
  until his last picture has arrived, so asking again and again never floods him.
- **Invisible check:** every picture is matched against what the server recorded (round timer, compass, place) -
  an old or prepared picture shows up in `aimlog/ss.log`. The player sees nothing.
- **Cleaner check (record only):** some cheats switch off for a few seconds when a screenshot is asked for. RS-AC
  compares his aim in the 3 s after each screenshot with his ordinary moments; a clear drop writes `SSDROP` in his
  `events.log` (look at his demo). It needs about **8-24 screenshots** of one player, over several maps - the tally
  is kept in his folder.
- Off switches: automatic screenshots are off (`rs_ac_ss 0`; `1` = first alert of a map + watched players);
  `set rs_ac_ss_state 0` = no invisible check. Details: `docs/GUIDE.md` section 4h.

## Older detailed commands (rcon / console, admins only)

| Command | What it does |
|---|---|
| `aimlog_stats` | everyone online: hits this visit, `[admin]`, `[known suspect]`, IDs |
| `aimlog_top` | most suspicious players over all games |
| `aimlog_player <slot or id>` | one player's whole picture: scores, flick timing, alerts, demos |
| `aimlog_hitbox <slot>` | which hitbox that player's view hits right now (self-test) |
| `aimlog_clear <slot or id>` | you checked him: legit (no more notes) |
| `aimlog_mark <slot or id> cheater` | you checked him: cheater (announced + recorded whenever he joins) |
| `aimlog_shots <slot>` | his last 12 bullets: hit or miss, body part, was his screen on the hitbox |
| `aimlog_shotlog <slot\|all\|off>` | one console line per bullet (testing) |
| `aimlog_showhb <your slot> <slot\|all\|off>` | draws the real hitboxes in your game (test servers only: `set rs_ac_drawtools 1` + client `developer 1`) |
| `aimlog_showshots <your slot> <slot\|all\|off>` | draws his bullets in your game: green hit, red miss, blue = his screen (test servers only, as above) |
| `aimlog_client <slot> [ss\|modules]` | his client version; `ss` = screenshot now, `modules` = his program + DLL list (`aimlog/modules/`) |
| `aimlog_modules <slot\|id> [all]` | his flagged programs / DLLs (BAD, ODD, PROXY, GAMEDLL, RARE, NEW, NEW-AT-ALERT); `all` = whole list |
| `aimlog_modfind <text>` | every stored list containing `<text>` (one cheater caught -> who else has his DLL) |
| `aimlog_clean` | clean old files now, show disk use |
| `aimlog_testalert <slot>` | send a TEST alert to check alerts reach you |
| `rcon set rs_ac 0` / `1` | anti-cheat off / on, live, no restart |
| `rcon set rs_ac_alerts 1` | admin messages on (`0` = record only) |

## Folders

| | |
|---|---|
| `install/` | everything you need: the plugin (Linux `.so`, Windows `.dll`), config lines, admin list, the mod's line-of-sight logger (`_aclog.gsx`, already in the RS mod) |
| `docs/GUIDE.md` | full guide: how each test works, all settings, files, rollout |

Private — RS team only. Built and ready to install; the source is not part of this repository.
