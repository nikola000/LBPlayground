# LBTanks — Testing, Releases & VPS Operations

> **Rule:** Never deploy or modify the VPS / PM2 apps without explicit user authorization. Always record physical Android testing separately from synthetic/headless tests.

## 1. Local Tool Paths (Windows)
- **Godot 4.7.2:** `C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe`
- **GitHub CLI:** `C:\Program Files\GitHub CLI\gh.exe`
- **ADB:** `C:\Users\Bogdan\AppData\Local\Android\Sdk\platform-tools\adb.exe` (test device: Xiaomi `41c9021f`, package `org.lbplayground.lbtanks.test`)
- **VPS SSH:** `ssh -i "$env:USERPROFILE\.ssh\id_ed25519_ninja_tower" -o BatchMode=yes root@87.106.165.69`

---

## 2. Verification Suite (PowerShell 5.1 — use `;`, not `&&`)

```powershell
$g = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'

# 1. Parse-check all GDScript files
Get-ChildItem scripts\*.gd | ForEach-Object { & $g --headless --path . --check-only --script ("res://scripts/" + $_.Name) }

# 2. Structural & headless unit tests
python tools/check_project.py
& $g --headless --path . --script res://tests/rooms_checks.gd -- --server
& $g --headless --path . --script res://tests/modes_checks.gd -- --server
& $g --headless --path . --script res://tests/v04_ux_checks.gd
& $g --headless --path . --script res://tests/release_checks.gd

# 3. Live local ENet tests (solo + 2-client)
python tools/test_solo.py --seconds 16
python tools/test_local.py
```

---

## 3. Export Presets & GitHub Release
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
