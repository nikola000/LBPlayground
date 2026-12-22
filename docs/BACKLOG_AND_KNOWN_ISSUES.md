# LBTanks — Backlog, Pending Tests & Known Issues

## 1. Pending Physical Android & Live Visual Verification (`v1.0.30`)
*(Automated/headless checks all PASS; physical device testing is tracked separately per `AGENTS.md`.)*
- [ ] Reconnect after backgrounding app (home screen / switch apps and return `< 90s`)
- [ ] Cold-start reconnect after killing the app and reopening `< 90s`
- [ ] Lobby 1-tap presets (`CLASSIC`, `TURBO CHAOS`, `HARDCORE`) update rules and stay stable (no flicker/resize)
- [ ] Settings → Display: `FPS LIMIT` (`30` / `60`) and `GRAPHICS` (`LOW` / `HIGH`) persist across restarts and improve thermals
- [ ] Circular ability button replaces dash on classes with special abilities; touch bounds reliable in scope & normal view
- [ ] Team tactical ping (tap enlarged minimap in team modes → minimap marker + 3D beam + sound for teammates)
- [ ] Death Recap card (`Eliminated by <Name> (<CLASS>) • <DMG> DMG • <HP> HP left`) during death cooldown
- [ ] Local profile badge in Main Menu (kills, wins, K/D, best streak, favorite tank)
- [ ] `SEND REPORT` in Settings → About and Hamburger menu sends device log over ENet and displays `R-XXXX` code
- [ ] AFK handling: no input `90s` in active match → moved to spectator; another `90s` → kicked (never triggers in lobby or death cooldown)
- [ ] All buttons, sliders, and scroll containers work with touch across Main Menu, Mode Picker + preview, Lobby, Settings, and Tank Forge picker

## 2. Known Limitations & Tech Debt
- **WAN Jitter Monitoring:** Adaptive WAN jitter smoothing (`net_jitter_ms`, burst-safe velocity, deadband local reconciliation) is implemented; full interpolation buffer is scheduled for Sprint 04 P5.
- **VPS Disk Space:** `/dev/vda1` is at `87%` (`1.2 GB` free) on `87.106.165.69`; keep only `/opt/terrace-tanks/backup-prev/` as rollback. Reports in `user://reports/` are capped at `200` files × `64 KB`.

## 3. Future Ideas (Not Scheduled Yet)
- Sprint 04 P5–P10: interpolation buffer, lag compensation, aim assist + camera shake, wrecks/tracks/music, ranks/skins, onboarding tutorial (`docs/SPRINT_04_PLAN.md`)
- Additional map layouts / real Yellow-sector geographic assets (`ROADMAP.md` v0.5)
- Expanded match history / seasonal leaderboard
