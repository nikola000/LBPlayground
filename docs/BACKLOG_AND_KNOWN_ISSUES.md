# LBTanks — Backlog, Pending Tests & Known Issues

## 1. Physical Android Verification Status (`v1.0.42+`)
*(Automated/headless checks all PASS including `tests/bot_checks.gd` inside `tools/verify.ps1`; physical device testing is tracked separately per `AGENTS.md`.)*
- [x] `v1.0.42` general Android playtest passed ("cini se ok" — tactical bots, `+ ADD BOT` / per-bot difficulty, 4-faction selection, cover rubble vs clean barrel blast, stylized low-poly fire). Follow-up requested & implemented: tighter Aim floating zone + `EDIT HUD` zone resizing.
- [ ] Verify tightened Aim floating zone (`22% × 36%`) and `EDIT HUD` `AIM ZONE` / `DRIVE ZONE` resizing (`55%–165%`) on physical Android.
- [ ] Reconnect after backgrounding app (home screen / switch apps and return `< 90s`) and cold-start reconnect prompt (`NO` / `RECONNECT`).
- [ ] Settings → Display: `FPS LIMIT` (`30` / `60`) and `GRAPHICS` (`LOW` / `HIGH`) persistence and thermal impact.
- [ ] Team tactical ping (tap enlarged minimap in team modes → minimap marker + 3D beam + bot rally + sound for teammates).
- [ ] `SEND REPORT` in Settings → Display and Hamburger menu sends device log over ENet and displays `R-XXXX` code.
- [ ] AFK handling: 30s pre-AFK countdown banner → AFK Spectator + `I'M BACK — REJOIN` → public-room kick reason (never triggers in lobby, death cooldown, or private/solo rooms).

## 2. Known Limitations & Tech Debt
- **VPS Disk Space:** `/dev/vda1` is at `87%` (`1.2 GB` free) on `87.106.165.69`; keep only `/opt/terrace-tanks/backup-prev/` as rollback and audit old logs/files before future growth. Reports in `user://reports/` are capped at `200` files × `64 KB`.
- **Large Core Scripts:** `scripts/main.gd` (~147 KB), `scripts/arena_visuals.gd` (~115 KB), and `scripts/match_hud_builder.gd` (~103 KB) remain large; split incrementally on future feature work.
- **Orphaned Leaderboard Panel:** `leaderboard_panel` & `request_leaderboard` remain wired in code after Settings → Match was streamlined to `GUIDE`; decide whether to surface it inside `PROFILE` / `☰` menu or retire it.

## 3. Future Roadmap Candidates (Not Scheduled Yet)
- Unlocking vetted modes/classes from DEV mode into the default player roster.
- Second arena / map layout (e.g. tight urban CQB block or real Yellow-sector geographic assets per `ROADMAP.md` v0.5).
- Global leaderboard / match history tab inside `PROFILE`.
