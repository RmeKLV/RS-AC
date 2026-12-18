<p align="center"><img src="docs/rs_logo.png" height="80" alt="RS"></p>

# RS-AC — server-side anti-cheat for CoD4X

A CoD4X server plugin that checks every player's aim, every frame, and quietly tells **admins only** when something
is wrong. It never kicks or bans: an admin watches the demo and decides. Players install nothing and see nothing.

**Catches**
- Silent aim, no-spread, snap and lock-on aimbots, wallhack
- Mayhembot: twin commands and rapid fire taps (proof even when the cheat DLL is hidden)
- Cheat tools and DLLs in the player's game (programs and DLL list from CoD4X and CodTV clients)
- Closet cheaters: a score per player over all games (`rsac suspects`)

## Install (CoD4X 21.2, Linux)

1. Copy `install/rs_aimlog.so` into the server's `plugins/` folder.
2. Add the lines from `install/server_cfg.txt` to `server.cfg`, before the first map.
3. Put `install/admins.txt` (your admins' Steam IDs) into `<fs_homepath>/aimlog/`.
4. Copy `install/_aclog.gsx` over your mod's `crazy/_aclog.gsx`.
5. Restart. The console says `rs_aimlog: loaded v...`.
6. **Key:** type `rsac key` by rcon and send the whole line to wsad. Type the key you get back with
   `rsac key set RSAC1-...` by rcon, then change map once. Without a key RS-AC does nothing.

The server needs outgoing https. The plugin cleans up its own files.

## Use it

In game, an admin types **`#ac`** in chat. Only he sees the line and the answer:

```
RS-AC | LIVE | all OK | 6 players
 1 Suspicious now (1)   2 Players   3 Server   4 Help   5 Missed (2)
 #ac <number>   or   #ac <name>
```

The same by rcon:

| Command | Does |
|---|---|
| `rsac` | is it working, who looks suspicious |
| `rsac suspects` | suspicious players, now and over all games |
| `rsac <player>` | one player |
| `rsac ss <player>` | screenshot of his screen in his next fight |
| `rsac watch <player>` | a demo of every map he plays, 7 days |
| `rsac dlls <player>` | his flagged programs and DLLs |
| `rsac help` | all commands |

## More

- [`docs/GUIDE.md`](docs/GUIDE.md): how every check works, all settings and files, test cheats, version history.
- `install/`: the plugin (Linux `.so`, Windows `.dll`), config lines, admin list, `_aclog.gsx`.

Support: **[ko-fi.com/rmeklv](https://ko-fi.com/rmeklv)**

## License

© RmeKLV (wsad). All rights reserved. Free to run on a server with a key from wsad. No copying, sharing, selling,
changing or reverse engineering. See [LICENSE](LICENSE).
