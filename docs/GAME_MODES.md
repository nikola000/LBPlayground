# LBTanks — Game Modes, Mutators & Rooms

Source of truth: [scripts/mode_system.gd](../scripts/mode_system.gd), [scripts/room_state.gd](../scripts/room_state.gd), [scripts/upgrade_system.gd](../scripts/upgrade_system.gd)

## 1. All 11 Game Modes

| ID | Label | Short | Type | Min Players | Win Condition / Mechanics |
| --- | --- | :-: | :-: | :-: | --- |
| `ffa` | Free For All | FFA | Solo | 2 | First to `5 / 8 / 12` kills (scales with Match Length) |
| `forge` | Tank Forge | FORGE | FFA / 2–4 Teams | 2 | `12s` Build Phase + Basic tank + Upgrade Points (`5` start, up to `20` earned) across 6 stats + `Lv 5` Capstones. First to `6/8/12` (FFA) or `8/12/18` (Teams) |
| `evolution` | Tank Evolution | EVO | Solo | 2 | Gun Game: each kill upgrades through all 9 classes (manual class switching locked; HP% preserved on promotion; HUD shows `N/9` + next class) |
| `lts` | Last Tank Standing | LTS | Solo | 2 | 1 life/round + random storm center shrinking (`95m → 9m`). First to `2 / 3 / 5` round wins |
| `koth` | King of the Hill | KOTH | Solo | 2 | Moving zone rotates every `35s` with `5s` next-hill minimap warning. Hold `30 / 45 / 65s` to win |
| `juggernaut` | Boss Hunt | BOSS | Solo | 3 | 1 vs All: golden Boss (`3× HP`, `+30% DMG`, announced at start). First to `35 / 50 / 75` pts |
| `instagib` | One-Shot | 1-HIT | Solo | 2 | `1 HP`, `0.42s` reload, firing strips spawn shield. First to `5 / 7 / 12` kills |
| `tdm` | Team Deathmatch | TDM | Team | 4 | 2–4 teams spawn in formation on their sector plateaus. First team to `8 / 12 / 18` total kills |
| `capture` | Capture Zone | ZONE | Team | 4 | 2–4 teams from sector plateaus. Control center pitch for `45 / 60 / 90s` |
| `ctf` | Capture the Flag | CTF | Team | 4 | Steal enemy Flag from their sector plateau & return to your base (`15s` drop return). First to `2 / 3 / 5` |
| `vip` | VIP Escort | VIP | Team | 4 | Crowned VIP (`2.2× HP`) spawns flanked by escorts on sector plateau; `2.4s` pause between rounds. First to `2 / 3 / 5` |

- **Quick Play:** Always joins/creates public `ffa` rooms.
- **Custom / Private Rooms:** Start in Lobby where Host configures all settings; team modes show a `FILL BOTS` button if player count is below `min_players`.
- **Curated Core Modes vs DEV Mode (`ModeSystem.CORE_MODES`):** By default (DEV Mode OFF), pickers show the **6 curated core modes**: `ffa`, `tdm`, `forge`, `ctf`, `lts`, `evolution`. Enabling **DEV MODE** in *Settings → Display* unlocks the remaining **5 extra modes** (`koth`, `capture`, `juggernaut`, `instagib`, `vip`) while keeping full multiplayer compatibility if a DEV host creates a room.

---

## 2. Lobby & Room Mutators (Host-Authoritative)

| Setting | Snapshot Key | Values | Default |
| --- | --- | --- | --- |
| Mode | `mode` | 10 modes above | `ffa` |
| AI Bots | `bots` | `0..7` (`OFF`, `1..7`; Lobby `+ ADD BOT` adds 1 at a time) | `0` |
| AI Difficulty | `bdiff` | `0=EASY`, `1=NORMAL`, `2=HARD`, `3=INSANE` | `2` (`HARD`) |
| Powerup Freq | `pfreq` | `off`, `low`, `normal`, `high` | `normal` |
| Match Length / Goal | `mlen` | `short` (2m), `normal` (5m), `long` (8m) — also scales mode score targets | `normal` |
| Win Rule | `wrule` | `both` (`TIME+SCORE`), `score` (`SCORE ONLY`), `time` (`TIME ONLY`) | `both` |
| Class Rule | `crule` | `all`, `random`, `sniper`, `heavy` | `all` |
| Friendly Fire | `ff` | `false` / `true` | `false` |
| Sudden Death | `sd` | `true` / `false` — tied leaders only enter 1-HP tie-breaker | `true` |
| Time of Day | `tod` | `0=DAY`, `1=SUNSET`, `2=NIGHT` | `0` (`DAY`) |
| Minimap | `mmap` | `true` (`MAP: ON`) / `false` (`MAP: OFF`) | `true` |
| Arena Layout | `lay` | `0=STD` (10 covers/6 barrels), `1=OPEN` (4/4), `2=CQB` (18/8) | `0` (`STD`) |
| Repair Pads | `rpad` | `false` (`REPAIR: OFF`) / `true` (`REPAIR: ON`) | `false` |
| Team Count | `tc` | `2`, `3`, or `4` teams (`TDM` & `CAPTURE`; `FORGE` supports `FFA / 2 / 3 / 4`; `CTF`/`VIP` use 2) | `2` (`0` in `FORGE`) |
| Team Building Colors | `tcol` | Per-team Labudovo Brdo sector: `0=ZUTE`, `1=PLAVE`, `2=CRVENE`, `3=ZELENE` | `[1, 2, 0, 3]` |
| Privacy | `priv` | `PUBLIC` / `PRIVATE` (4-digit room code `#XXXX`) | depends on create button |

- **Lobby Roster Controls (Updated Sprint 05 P3):** Displays each player's class, ping/BOT tag, and Ready status. In team modes, players (for themselves) and the Host (for any player or bot) pick a team directly via color-coded active-sector buttons (`ZUTI` / `PLAVI` / `CRVENI` / `ZELENI`, matching mode team count: `2` for CTF/VIP, `2–4` for TDM/Capture/Forge Teams; `set_team_color` swaps colors to prevent duplicate team colors). The Host can kick any non-host participant — **including AI bots** (`kick_player` with `target_id < 0` removes the bot, cleans up its shells/mines/CTF carry/Boss/VIP references, decrements `bot_target_count`, and broadcasts a lifecycle snapshot). `INVITE` copies a shareable room code message to clipboard.
- **1-Tap Lobby Presets (`CLASSIC`, `TURBO CHAOS`, `HARDCORE`):** `ModeSystem.detect_lobby_preset` reads snapshot `"mlen"` (with `"ml"` fallback), normalizes minute values (`5m == normal`, `3m == 3m`), ignores `ff` in solo modes, and highlights the active preset button in bright green (`btn_green` + `✓`).

---

## 3. Pre-Round Prep Phase, Team Plateau Bases & Post-Match Systems
- **Pre-Round Prep Phase (`prep_t`):** Every Lobby/Rematch round begins with a server-authoritative buffer where movement/firing/timer are paused: `12s` **BUILD PHASE** in Tank Forge (auto-opens the Forge drawer + `READY` skip when all humans ready up) and `3s` **GET READY** countdown with role/base briefing in all other modes.
- **Per-Mode Death Cooldowns & Spawn-Swap Window (`sswap`):**
  - Mode-tuned respawn timers (`ModeSystem.respawn_seconds_for`): **One-Shot** `3.0s`, **FFA / Evolution** `4.0s`, **TDM / Forge / KOTH / Boss Hunt** `5.0s`, **Capture Zone / CTF / VIP** `6.0s`, **LTS** round-locked (`999s`, spectate until round ends).
  - During death cooldown, players automatically spectate living tanks (`< PREV` / `NEXT >` with HP & index readout) and can pick their next tank class via the visual icon bar (except in `evolution`, `forge`, or locked `class_rule`).
  - After spawning, players can still freely hot-swap tank classes until they move `>1.5m` from their spawn point, dash, fire, or take damage (`spawn_swap_ok` / `sswap` snapshot list).
- **Team Sector Plateau Bases (`tbases`):** In team modes (`TDM`, `ZONE`, `CTF`, `VIP`, `FORGE Teams`), teams spawn in side-by-side formation on their chosen Labudovo Brdo sector plateau (`yellow_upper`, `blue_upper`, `red_upper`, `green_upper`) marked by a glowing 3D ring and minimap indicator. Mid-match respawns prefer the team's upper plateau (falling back to lower plateau or safe spawn if enemies are within `18m`). In `VIP`, escorts flank the VIP; in `CTF`, Flags sit directly on each team's plateau.
- **Tied-Leader Sudden Death (`sda`, `sdc`):** When time expires in a tie, only the tied 1st-place players or teams enter 1-HP Sudden Death (`sd_contenders`); trailing players spectate until the next hostile kill decides the match.
- **Supply Drop:** Periodic high-value drop (`sdrop` in snapshot); bots actively contest it.
- **Post-Match Stats & MVP:** End-match table displays Rank, Name + Badges (`YOU`, `MVP`, `TOP DMG`, `MEDIC`), `K / D`, `DMG (ACC%)`, `Taken`, `Healed`, and `Rematch` ready status + auto-rematch countdown.
- **Independent Time Limit & Score Target:** Room hosts set `TIME LIMIT` (`off` / `2m` / `5m` / `8m` / `12m` via `set_match_length`) and `SCORE / KILL TARGET` (`0` = OFF or per-mode presets via `set_score_target`, snapshot key `"stgt"`, default `-1` = mode default) completely independently. Server enforces that at least one win condition remains active (turning one `OFF` while the other is `OFF` automatically restores the other). Switching game mode resets `score_target = -1` so targets fit the new mode.
- **Public Room Browser:** Lists open public rooms with `#CODE`, Mode, Host + Time of Day, `humans/max (+bots diff)`, and one-click `JOIN`.

---

## 4. Tank Forge (`forge`) Upgrade System
Source of truth: [scripts/upgrade_system.gd](../scripts/upgrade_system.gd)
- **Economy (Hybrid + Anti-Snowball):** Start with `5 UP`; earn up to `20 UP` total per match (`+2 UP` per kill, `+1 UP` per `140` damage dealt, `+3 UP` on Supply Drop, `+1 UP` catch-up every `2` deaths without a kill). Solo Practice includes `+5 UP (TEST)` and `RESET BUILD` controls.
- **6 Rebalanced Attributes (`Lv 0..5`) + `Lv 5` Capstones:**
  1. **POWER** (`+14%` DMG/lv) → *HE Splash* (`2.2m` AoE splash + heavy orange shell)
  2. **FIRE RATE** (`-9%` reload/lv) → *Twin Volley* (`2` parallel shells at `55%` DMG each = `+10%` DPS)
  3. **HEALTH** (`+22` Max HP/lv) → *Field Regen* (`+5 HP/s` after `4.5s` out of combat)
  4. **SHIELD** (`+16` regenerating Energy Shield/lv, `12/s` after `4s` delay) → *Aegis Aura* (`-12%` incoming DMG while shielded + energy shield ring)
  5. **RANGE** (`+15%` range & `+12%` shell speed/lv) → *Rail Shot* (sniper rail tracer + `+15%` crit past `26m`)
  6. **MOBILITY** (`+7%` speed & `-9%` Dash CD/lv) → *Turbo Dash* (`+35%` dash boost + `1.15s` `+18%` speed burst)
- **Controls:** Tap `UPGRADE (+N)` button (or press `U` / quick-spend keys `1–6` on PC). Enlarged touch-friendly drawer on mobile (`560px` wide, `56×46px` `+` buttons); auto-opens during the `12s` Build Phase and on death when points are unspent. Bots automatically invest points along 5 archetypes.
