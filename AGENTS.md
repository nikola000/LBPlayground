# LBPlayground / LBTanks project rules

Read docs/INDEX.md first for fast routing to architecture, tank stats, game modes,
features, UI/settings, map/visuals, backlog, and release ops (saves tokens vs grepping large scripts).
Documentation rule: record every new change, feature, balance tweak, or design decision in the
matching docs/*.md file(s) in the same task/commit. If a new domain or topic does not fit an
existing doc cleanly, create a new focused docs/<TOPIC>.md file and add it to docs/INDEX.md.
Also read ROADMAP.md, SPRINT_01.md, README.md, project.godot, scripts/main.gd,
scripts/virtual_stick.gd and affected scenes before changing behavior.
The complete source plan is Labudovo_Brdo_Playground_Complete_Development_Plan.md.

- Work on the existing Godot 4.7.2 / GDScript project. Keep changes small.
- Preserve a Git baseline and use a dedicated issue branch. Never label an unverified baseline stable.
- Stay within v0.2.1 stabilization until the sprint exit gate passes.
- Server alone decides movement, collision, projectiles, damage, score and match state.
- Preserve ENet UDP 2456, 30 Hz physics and lightweight snapshots near 15 Hz.
- Solo players must be able to move/aim; competitive matches require two players.
- Never flash tank visibility for spawn protection.
- Touch controls own independent finger IDs and reset outside bounds/on focus loss.
- Inspect scripts with Godot; structural checks alone do not verify gameplay.
- Run solo and two-client local network checks after meaningful changes. Record real output.
- Record physical Android testing separately from synthetic/headless tests.
- No invented neighborhood map, large rewrite, new modes or matchmaking in this sprint.
- Never deploy or modify the VPS/PM2 apps without explicit authorization.
- NEVER run manual `godot --export-*`, `gh release create`, or `scp/ssh` deploy one-liners. ALWAYS use `tools/release.ps1` (which wraps `tools/publish_release.ps1` and `tools/deploy_vps.ps1`) so `--import`, debug-signed APK, `-latest-` auto-updater aliases, live URL verification, and atomic VPS backup/swap are never skipped.
- Report causes, changed files, commands, test results, limitations and next issue.
- Product names: LBPlayground is the platform; LBTanks is the tank game.
- Preserve legacy terrace-tanks.service/binary paths. The user authorized renaming the startup marker to LBPLAYGROUND_READY; keep active checks consistent. Historical reports/deployed old builds may still show TERRACE_V02_READY.
