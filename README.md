<p align="center"><img src="docs/rs_logo.png" height="80" alt="RS"></p>

# RS-AC — server-side anti-cheat for CoD4X

A CoD4X server plugin that watches every player's aim (every frame, not 20/s like GSC) and privately tells
**admins only** about aim no human can do. It never kicks or bans: an admin watches the demo and decides.
Nothing to install for players, nothing visible to them.

**Catches:** silent aim (every bullet traced: checked against the server's **real hitboxes** on every hit) · no-spread ·
snap aimbot · lock-on aimbot · wallhack (live alerts) — plus a score per player over all games for closet cheaters who
"act normal" (`rsac suspects`). Players on watch get a demo every map. Screenshots of a player's screen only when an
admin asks (`rsac ss <player>`) - nothing automatic, no spam. RS-AC also reads every player's list of programs and
DLLs (CoD4X and CodTV both answer) and flags cheat tools, DLLs from odd places and DLLs that appear mid-game
(`rsac dlls <player>`).

## Install (CoD4X 21.2, Linux)

1. Copy `install/rs_aimlog.so` into the server's `plugins/` folder (exactly that name).
2. Add the lines from `install/server_cfg.txt` to `server.cfg`, **before** the first map - so a restart loads it again.
3. Put `install/admins.txt` (with your admins' Steam IDs) into `<fs_homepath>/aimlog/`
   (VPS: `/home/cod4x/.callofduty4/aimlog/`).
4. Copy `install/_aclog.gsx` over your mod's `crazy/_aclog.gsx` (line-of-sight logger, test-cheat wall markers).
5. Restart. The console says `rs_aimlog: loaded v2.28 ...`.
6. **Key (once per server):** type `rsac key` in the console / rcon. Send wsad the whole line (it has the **server code**).
   He sends back a key: type `rsac key set RSAC1-...` **by rcon** and change map once. `rsac key` then says `OK`.
   Without a key RS-AC checks nothing. The server needs outgoing internet (https) - see `docs/GUIDE.md` 0b.

The plugin cleans its own files at every map change. Nothing else to set up.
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

## Start here: type `#ac` in chat

In game, an admin types **`#ac`** in the normal chat. Nobody else sees that line, and only he sees the answer:

```
RS-AC v2.28 | LIVE | all OK | 6 players
 1 Suspicious now (1)   2 Players   3 Server   4 Help   5 Missed (2)
 #ac <number>   or   #ac <name>
```

Type `#ac` and a number to pick what the screen shows. `#ac back` goes back, `#ac` alone always goes home.

| Screen | What you can do |
|---|---|
| **1 Suspicious now** | players online with signs, on watch or marked cheater - `#ac <slot>` opens one |
| **2 Players** | everyone online (`!` signs, `W` watched, `C` cheater) - `#ac <slot>` opens one |
| **A player** (`#ac <slot>` or `#ac <part of his name>`) | 1 Screenshot · 2 Watch 7 days / Stop watch · 3 He's legit · 4 Cheater · 5 Undo verdict |
| **3 Server** | alerts on/off · live mode · test mode · health · key · (test mode) allow test cheats · test cheats |
| **4 Help** | how it works in four lines |
| **5 Missed** (only when there is something; also `#ac missed`) | everyone caught since your last visit, newest first, 4 a page (`#ac more`); `#ac <P-id>` opens one |

Cheater, Undo, turning alerts off and switching to test mode ask once more ("type the same again within 20 s").
A number on a player list is his **slot** - the same number `status` and rcon use.

**Another prefix:** `set rs_ac_menu "?ac"` in server.cfg if `#` is taken on your server; `set rs_ac_menu off` turns the
menu off. B3 needs nothing: it never treats `#ac` as one of its commands.

## The same by rcon / console: `rsac <word>`

Every menu entry is one of these words, so `/rcon rsac <word>` does the same (with longer answers).
`<player>` = slot number, part of his name, or his P-id.

| Word | Does |
|---|---|
| `rsac` | overview: is it working, who looks suspicious, who is on watch |
| `rsac suspects` | who looks suspicious now and over all games (also offline), one plain line each: what was found -> what to do. `rsac suspects full` = the detailed table |
| `rsac players` | everyone online with the menu's marks |
| `rsac <player>` / `rsac <player> full` | one player / every number about him |
| `rsac ss <player>` | a screenshot of his screen, taken in his next fight |
| `rsac watch <player> [days]` / `rsac unwatch <player>` | a demo every map for him (default 7 days) / stop |
| `rsac legit` / `cheater` / `undo <player>` | your verdict after watching his demo |
| `rsac find <text>` | everyone ever seen with that text in a name (also players who left) |
| `rsac dlls <player>` / `rsac dlls find <name>` | his flagged programs and DLLs / who else has one |
| `rsac alerts on` / `off` | private admin messages / log only |
| `rsac ghost on` / `off` | ghost test (wallhack / aimbot proof), off by default |
| `rsac ghost test <player>` · `rsac ghost` | test one player now · status |
| `rsac mode live` / `test` / `watch` | real server / test server / check only players on watch |
| `rsac health` · `rsac key [set <key>]` · `rsac clean` | is every part working · license · free disk space now |
| `rsac test ...` | test cheats on a test server (below) |
| `rsac help` / `rsac help all` | these words / also the advanced and old commands |

The older commands still work exactly as before; they are listed in `docs/GUIDE.md` section 5 and in `rsac help all`.

## Testing RS-AC on your own server

No real cheats needed: on a **test server** the server itself makes cheat-like play, and RS-AC judges it like a real
cheater (alerts, points, watch) but marks everything **TEST** and cleans it from the player's record at the next map.
In the menu: **3 Server -> 3 Test mode -> 6 Allow test cheats -> 7 Test cheats**, pick a player, pick a cheat.
Every player sees `TEST CHEATS ON`. When you are done: **3 Server -> 2 Live mode**.

By rcon: `rsac mode test`, `set rs_ac_testcheats 1`, then

| Word | What it does |
|---|---|
| `rsac test` | what is on and what each cheat did |
| `rsac test aim snap\|soft\|closet [player]` | aimbot: instant lock / smooth lock / small pull near the target |
| `rsac test silent [player]` | silent aim: only the shot looks at the target |
| `rsac test trigger [player]` | fires when the crosshair is on an enemy |
| `rsac test nospread [player]` | every bullet exactly to the crosshair centre |
| `rsac test wall [player]` | red markers over every enemy, through walls, for him only |
| `rsac test ssclean [player]` | screenshot cleaner: his other test cheats pause 4 s after each screenshot request |
| `rsac test <cheat> off [player]` / `rsac test off [player]` | one cheat off / all off (by rcon without a player: everyone) |
| `rsac test clean <player>` | clean his TEST data now (normally automatic at the next map) |

(`rsac testcheat ...` is the same.) Test cheats work on Linux servers. Full details: `docs/GUIDE.md` section 5b.

## Screenshots

RS-AC takes **no screenshots by itself** - a screenshot stutters the player's game a little, so they are only taken
when an admin asks (menu: player -> 1, or `rsac ss <player>`):
- It waits for his next fight (an enemy near his crosshair, at most 30 s), then asks his game for a picture. It
  arrives ~30-60 s later in the screenshots folder. One at a time per player, so asking again never floods him.
- **Invisible check:** every picture is matched against what the server recorded (round timer, compass, place) -
  an old or prepared picture shows up in `aimlog/ss.log`. The player sees nothing.
- **Cleaner check (record only):** some cheats switch off for a few seconds when a screenshot is asked for. RS-AC
  compares his aim in the 3 s after each screenshot with his ordinary moments; a clear drop writes `SSDROP` in his
  `events.log` (look at his demo). It needs about **8-24 screenshots** of one player, over several maps.
- Settings: `rs_ac_ss 0` (default; `1` = also automatic at the first alert of a map + for watched players),
  `rs_ac_ss_state 0` = no invisible check. Details: `docs/GUIDE.md` section 4h.

## Folders

| | |
|---|---|
| `install/` | everything you need: the plugin (Linux `.so`, Windows `.dll`), config lines, admin list, the mod's `_aclog.gsx` |
| `docs/GUIDE.md` | full guide: how each test works, all settings, files, rollout |

## Support

If RS-AC helps your server, you can buy me a coffee: **[ko-fi.com/rmeklv](https://ko-fi.com/rmeklv)**

Private — RS team only. Built and ready to install; the source is not part of this repository.
