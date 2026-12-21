# LBTanks — Game Modes, Mutators & Rooms

Source of truth: [scripts/mode_system.gd](../scripts/mode_system.gd), [scripts/room_state.gd](../scripts/room_state.gd)

## 1. All 10 Game Modes

| ID | Label | Short | Type | Min Players | Win Condition / Mechanics |
| --- | --- | :-: | :-: | :-: | --- |
| `ffa` | Free For All | FFA | Solo | 2 | First to `5` kills |
| `evolution` | Tank Evolution | EVO | Solo | 2 | Gun Game: each kill upgrades through all 9 classes |
| `lts` | Last Tank Standing | LTS | Solo | 2 | 1 life/round + shrinking zone (`95m → 9m`). First to `3` round wins |
| `koth` | King of the Hill | KOTH | Solo | 2 | Moving zone rotates every `35s`. Hold `45s` to win |
| `juggernaut` | Boss Hunt | BOSS | Solo | 3 | 1 vs All: golden Boss (`3× HP`, `+30% DMG`). First to `50` pts |
| `instagib` | One-Shot | 1-HIT | Solo | 2 | `1 HP`, `0.42s` reload, instant kills. First to `7` kills |
| `tdm` | Team Deathmatch | TDM | Team | 4 | Blue vs Red (2v2+). First team to `10` kills |
| `capture` | Capture Zone | ZONE | Team | 4 | Blue vs Red. Control center pitch for `60s` |
| `ctf` | Capture the Core | CTF | Team | 4 | Steal enemy Energy Core & return to base (`15s` drop return). First to `3` |
| `vip` | VIP Escort | VIP | Team | 4 | Crowned VIP (`2.2× HP`) per team; eliminate enemy VIP. First to `3` |

- **Quick Play:** Always joins/creates public `ffa` rooms.
- **Custom / Private Rooms:** Start in Lobby where Host configures all settings; team modes show a `FILL BOTS` button if player count is below `min_players`.

---

## 2. Lobby & Room Mutators (Host-Authoritative)

| Setting | Snapshot Key | Values | Default |
| --- | --- | --- | --- |
| Mode | `mode` | 10 modes above | `ffa` |
| AI Bots | `bots` | `0..4` (`OFF`, `1..4`) | `0` |
| AI Difficulty | `bdiff` | `0=EASY`, `1=NORMAL`, `2=HARD`, `3=INSANE` | `2` (`HARD`) |
| Powerup Freq | `pfreq` | `off`, `low`, `normal`, `high` | `normal` |
| Match Length | `mlen` | `short` (2m), `normal` (5m), `long` (8m) | `normal` |
| Class Rule | `crule` | `all`, `random`, `sniper`, `heavy` | `all` |
| Friendly Fire | `ff` | `false` / `true` | `false` |
| Sudden Death | `sd` | `true` / `false` | `true` |
| Time of Day | `tod` | `0=DAY`, `1=SUNSET`, `2=NIGHT` | `0` (`DAY`) |
| Minimap | `mmap` | `true` (`MAP: ON`) / `false` (`MAP: OFF`) | `true` |
| Arena Layout | `lay` | `0=STD` (10 covers/6 barrels), `1=OPEN` (4/4), `2=CQB` (18/8) | `0` (`STD`) |
| Repair Pads | `rpad` | `false` (`REPAIR: OFF`) / `true` (`REPAIR: ON`) | `false` |
| Team Count | `tc` | `2`, `3`, or `4` teams (`TDM` & `CAPTURE`; `CTF`/`VIP` use 2) | `2` |
| Team Building Colors | `tcol` | Per-team Labudovo Brdo sector: `0=ZUTE`, `1=PLAVE`, `2=CRVENE`, `3=ZELENE` | `[1, 2, 0, 3]` |
| Privacy | `priv` | `PUBLIC` / `PRIVATE` (4-digit room code `#XXXX`) | depends on create button |

- **Lobby Roster Controls:** Displays each player's class, ping/BOT tag, and Ready status. In team modes, players can cycle their own team and the Host can assign any player/bot (`set_player_team`) or kick non-host humans (`kick_player`). `INVITE` copies a shareable room code message to clipboard.

---

## 3. Mid-Match & Post-Match Systems
- **Supply Drop:** Periodic high-value drop (`sdrop` in snapshot); bots actively contest it.
- **Post-Match Stats & MVP:** End-match table displays Rank, Name + Badges (`YOU`, `MVP`, `TOP DMG`, `MEDIC`), `K / D`, `DMG (ACC%)`, `Taken`, `Healed`, and `Rematch` ready status + auto-rematch countdown.
- **Public Room Browser:** Lists open public rooms with `#CODE`, Mode, Host + Time of Day, `humans/max (+bots diff)`, and one-click `JOIN`.
