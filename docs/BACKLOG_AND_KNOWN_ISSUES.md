# LBTanks — Backlog, Pending Tests & Known Issues

## 1. Pending Physical Android & Live Visual Verification (`v1.0.18`)
*(Automated/headless checks all PASS; physical device testing is tracked separately per `AGENTS.md`.)*
- [ ] Startup auto-updater flow (`v1.0.17 → v1.0.18` on Android & Windows)
- [ ] Default `50%` Master Volume slider + class-distinct cannon SFX + vibration toggle on Android
- [ ] Vertical scope panning on touch drag & PC mouse/wheel
- [ ] 4 AI Bot difficulties (`EASY / NORMAL / HARD / INSANE`) + live class switching & DPS telemetry in Solo Practice
- [ ] Destructible cover 3 damage stages, Artillery lob-over, dash-ram on damaged crates, and per-round reset
- [ ] Spectator camera `< PREV / NEXT >` when eliminated / in LTS
- [ ] HUD customization (`MINIMAP` corner, `LEFT-HAND` swap, `HUD SIZE`, `OPACITY`, `RESET HUD`)
- [ ] Lobby Time of Day sync across two clients + Leave Room confirmation dialog

## 2. Known Limitations & Tech Debt
- **Branch merge:** All recent work is on `feat/nine-tank-classes`; merge into `main` once `v1.0.18` physical playtest is accepted.
- **Untracked `.import` / `.uid` files:** Local Godot import metadata remains untracked in git working tree.
- **WAN Jitter Monitoring:** Older physical Android logs showed occasional WAN snapshot jitter spikes on mobile data; keep monitoring during longer live online matches.
- **VPS Disk Space:** `/dev/vda1` is at `87%` (`1.2 GB` free) on `87.106.165.69`; keep only `/opt/terrace-tanks/backup-prev/` as rollback.

## 3. Future Ideas (Not Scheduled Yet)
- Interactive drag-to-reposition HUD editor overlay (beyond size/opacity/handedness/minimap presets)
- Additional map layouts / real Yellow-sector geographic assets (`ROADMAP.md` v0.5)
- Expanded match history / seasonal leaderboard
