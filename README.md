<p align="center"><img src="docs/rs_logo.png" height="80" alt="RS"></p>

# RS-AC: server-side anti-cheat for CoD4X

A CoD4X server plugin that checks every player's aim and reports cheating to admins only. It never kicks or bans.
Players install nothing.

**Detects**
- Silent aim, no-spread and lock-on aimbots
- Mayhembot: twin commands and rapid fire, also when its DLL is hidden
- Wallhacks: ghost test, and a wallhack check that only records for now
- Cheat files in the game and hacking tools on the PC (CoD4X and CodTV clients)
- Players with few signs per game: a score over all games

## Install (CoD4X 21.2, Linux)

1. Copy `install/rs_aimlog.so` into the server's `plugins/` folder.
2. Add the lines from `install/server_cfg.txt` to `server.cfg`, before the first map loads.
3. Add your admins' IDs to `install/admins.txt` and copy it to `<fs_homepath>/aimlog/`.
4. Copy `install/_aclog.gsx` to your mod as `crazy/_aclog.gsx`. If the mod does not start it yet, add
   `thread crazy\_aclog::init();` to a script that runs at every map start, before its first `wait`.
5. Restart the server. The console shows `rs_aimlog: loaded v...`.
6. Type `rsac key` by rcon and send the whole line to the author, wsad. Set the key you get with
   `rsac key set RSAC1-...` and change the map once.

RS-AC checks nothing without a key. The server needs outgoing https. A Windows build with fewer checks is included.

## Use

In game, admins type **`#ac`** in chat. Only they see the line and the answer.

```
RS-AC v2.35 | LIVE | all OK | 12 players
 3 Bob CHEATING - cheat loaded into the game: mayhembot.dll (mayhem cheat) - today 20:14 on mp_crash
 1 Suspicious now (2)   2 Players   3 Server   4 Help   5 While you were away (3)
 #ac <number>   or   #ac <name>
```

By rcon:

| Command | Does |
|---|---|
| `rsac` | who is suspicious now, and problems of RS-AC |
| `rsac <player>` | one player: proof, signs, programs |
| `rsac suspects` | the worst players over all games |
| `rsac missed` | who was caught in the last 7 days |
| `rsac dlls` | bad or strange programs of everyone online |
| `rsac ss <player>` | screenshot in the player's next fight |
| `rsac watch <player>` | record a demo on every map for 7 days |
| `rsac health` | problems and how to fix them |
| `rsac help` | all commands |

By default RS-AC only logs. `rsac alerts on` turns on private messages to admins.

## Files

- [`docs/GUIDE.md`](docs/GUIDE.md): all checks, settings, commands, files and version history
- `install/`: plugin (Linux `.so`, Windows `.dll`), config lines, admin list, `_aclog.gsx`
- `tools/viewer.html`: shows a recorded shot in 3D

Support: **[ko-fi.com/rmeklv](https://ko-fi.com/rmeklv)**

## License

© RmeKLV (wsad). All rights reserved. Free to run on a server with a key from the author. No copying, sharing, selling,
changing or reverse engineering. See [LICENSE](LICENSE).
