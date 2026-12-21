# LBTanks — Testing, Releases & VPS Operations

> **Rule:** Never deploy or modify the VPS / PM2 apps without explicit user authorization. Always record physical Android testing separately from synthetic/headless tests.

## 1. Local Tool Paths (Windows)
- **Godot 4.7.2:** `C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe`
- **GitHub CLI:** `C:\Program Files\GitHub CLI\gh.exe`
- **ADB:** `C:\Users\Bogdan\AppData\Local\Android\Sdk\platform-tools\adb.exe` (test device: Xiaomi `41c9021f`, package `org.lbplayground.lbtanks.test`)
- **VPS SSH:** `ssh -i "$env:USERPROFILE\.ssh\id_ed25519_ninja_tower" -o BatchMode=yes root@87.106.165.69`

---

## 2. Verification Suite (`tools/verify.ps1`)

**One-command full verification (scripts + structural + 4 unit suites + solo & 2-client ENet):**
```powershell
powershell -ExecutionPolicy Bypass -File tools\verify.ps1
```

**Fast check during iteration (skips live ENet tests, ~25s):**
```powershell
powershell -ExecutionPolicy Bypass -File tools\verify.ps1 -Quick
```

---

## 3. Daily Development Workflow
1. **Start fresh per feature/release:** Read `docs/INDEX.md` + `docs/BACKLOG_AND_KNOWN_ISSUES.md` (use `/compact` or a new session after shipping a release).
2. **Small commits + living docs:** Commit each feature cleanly and update the matching `docs/*.md` + `docs/DECISIONS.md` in the same task.
3. **Fast phone debugging (skip GitHub Release):** Export APK locally and run:
   ```powershell
   & "C:\Users\Bogdan\AppData\Local\Android\Sdk\platform-tools\adb.exe" install -r build\releases\vX.Y.Z\LBTanks-vX.Y.Z-Android.apk
   ```
4. **Grouped Release & VPS Deploy:** Once 1–3 features are verified, publish a single GitHub Release (`publish_release.ps1`) and (when explicitly authorized) deploy the Linux Server binary to VPS.
5. **Periodic merge to `main`:** After physical Android + PC playtest passes, merge `feat/nine-tank-classes` into `main` so `main` stays a verified golden baseline.

---

## 4. Export Presets & GitHub Release
Export preset names in `export_presets.cfg`:
- `"Windows Desktop"` → Windows `.exe`
- `"LBTanks"` → Android `.apk`
- `"Linux Server"` → Linux dedicated server (`terrace-tanks.x86_64` + `terrace-tanks.pck`)

**One-command client release (Windows + Android + GitHub tag/release):**
```powershell
powershell -ExecutionPolicy Bypass -File tools\publish_release.ps1 -Version 1.0.19 -Code 39
```
*(Afterward, commit the `APP_VERSION` bump in `scripts/main.gd` and push to `origin`.)*

---

## 4. VPS Deploy & Rollback (Only When Explicitly Authorized)
- **Service:** `terrace-tanks.service` (systemd), binary path `/opt/terrace-tanks/terrace-tanks.x86_64` + `.pck`.
- **Upload safely (avoid ETXTBSY on running binary):** upload to `.new` files, back up previous build to `/opt/terrace-tanks/backup-prev/`, atomically `mv -f`, `chmod +x`, then `systemctl restart terrace-tanks.service`.
- **Verify:** `systemctl is-active terrace-tanks.service`, `ss -ulnp | grep 2456`, `journalctl -u terrace-tanks.service -n 10 --no-pager`, `df -h /`.
- **Rollback:** `cp -f /opt/terrace-tanks/backup-prev/* /opt/terrace-tanks/ && systemctl restart terrace-tanks.service`.
