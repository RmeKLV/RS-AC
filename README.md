<p align="center"><img src="docs/rs_logo.png" height="80" alt="RS"></p>

# RS-AC — server-side anti-cheat for CoD4X

A CoD4X server plugin that watches every player's aim (every frame, not 20/s like GSC) and privately tells
**admins only** about aim no human can do. It never kicks or bans: an admin watches the demo and decides.
Nothing to install for players, nothing visible to them.

**Catches:** silent aim (every bullet traced: checked against the server's **real hitboxes** on every hit) · no-spread · snap aimbot · lock-on aimbot · wallhack (live alerts) — plus a score per player
over all games for closet wallhackers who "act normal", and flick-shot timing for triggerbots (`aimlog_top`).
Known suspects are announced to admins and recorded when they join; a flagged player gets a demo and a
screenshot of his screen from the moment of the alert. Admins can also see which client a player runs and the
list of programs and DLLs in his game (CoD4X and CodTV both answer); the plugin flags cheat tools, DLLs
from odd places and DLLs that appear mid-game or at an alert by itself (`aimlog_modules`).

## Install (CoD4X 21.2, Linux)

1. Copy `install/rs_aimlog.so` into the server's `plugins/` folder.
2. Add the lines from `install/server_cfg.txt` to `server.cfg`.
3. Put `install/admins.txt` (with your admins' Steam IDs) into `<fs_homepath>/aimlog/`
   (VPS: `/home/cod4x/.callofduty4/aimlog/`).
4. Restart. The console says `rs_aimlog: shot tracing ON`, `rs_aimlog: hitbox silent-aim test ON` and `rs_aimlog: loaded v2.4 ...`.
5. **Key (v2.4, once):** type `rsac key` in the console / rcon. Send wsad the whole line (it has the **server code**).
   He sends back a key: type `rsac key set RSAC1-...` and change map once. `rsac key` then says `OK`.
   Without a key RS-AC checks nothing. The server needs outgoing internet (https) - see `docs/GUIDE.md` 0b.

New admins: type `rsac` - it shows what is going on and what to type next.

The mod part (`install/_aclog.gsx`, the line-of-sight logger) is already in the RS mod. Nothing else to set up:
the plugin cleans its own files at every map change.

## Commands (rcon / console, admins only)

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
