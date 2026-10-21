# Folder rename and GLES3 cache recovery

Date: 2026-10-21. Branch: sprint01/cache-recovery.
Project path: D:/LB/LBPlayground. Product names: LBPlayground / LBTanks.

## Diagnosis

User reported `_load_from_cache: header != String(shader_file_header)` from
Godot 4.7.2 GLES3, then confirmed closing the editor and local server for recovery.
This is the cache-header rejection path in the engine, not a GDScript parser error.
The existing project cache files had valid GLSC headers at inspection time, so a
permanently corrupt particular file was NOT established. A transient/truncated or
stale cache remains the likely explanation; concurrent writers were not proven.

Source: [Godot GLES3 cache header validation](https://github.com/godotengine/godot/blob/master/drivers/gles3/shader_gles3.cpp).
Godot's documentation describes generated cache as disposable when the editor
is closed: [data paths](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html).

## Changes

- Corrected active README and plan paths after the user's folder rename.
- Kept the earlier report's original test location as historical evidence and noted the rename.
- Added tools/reset_shader_cache.ps1. It checks project-specific Godot processes,
  validates exact cache paths, rejects directory links and renames generated cache
  to timestamped backups. It neither closes processes nor deletes source/assets.
- Default target is .godot/shader_cache; -IncludeRuntime additionally backs up
  %APPDATA%/Godot/app_userdata/LBPlayground/shader_cache. Only shader cache is touched.
- Manual server launch instructions use a dedicated --log-file to avoid mixing
  client/server writes in the same default user log (interleaving was observed).
- User confirmed visible movement is now calm. Full five-minute manual/Android
  signoff was not inferred from that response.
- No game scripts, RPCs, movement or camera behavior changed in this follow-up.

## Verification

`powershell -NoProfile -File tools/reset_shader_cache.ps1 -IncludeRuntime`: PASS.
Project backup: .godot/shader_cache.backup-20261021-164200-348.
Runtime backup: %APPDATA%/Godot/app_userdata/LBPlayground/shader_cache.backup-20261021-164547-634.

Four real graphical starts were run, with --display-driver windows,
--rendering-method gl_compatibility, --resolution 640x360, --max-fps 30,
--quit-after 120, individual --log-file paths and hidden windows. Each exited 0:

| Startup | Result | Log |
| --- | --- | --- |
| Editor, regenerated cache | PASS | tests/gles-editor-cold.log |
| Editor, existing cache | PASS | tests/gles-editor-warm.log |
| Game, regenerated runtime cache | PASS | tests/gles-game-cold.log |
| Game, existing runtime cache | PASS | tests/gles-game-warm.log |

GPU log: OpenGL API 3.3.0 NVIDIA 582.78, Compatibility, NVIDIA GeForce GTX 960M.
No header errors, parser/runtime errors or warnings in these four logs.
9 regenerated editor-cache files and 6 runtime-cache files have GLSC headers.
The initial check looked for project-cache files after a standalone game launch;
that assertion failed because standalone games use the user-data cache. Verification
was corrected to exercise and inspect both locations separately. No headless test
is presented as GLES3 validation.

Additional checks from the renamed folder:
- main.gd Godot parser check: PASS.
- tests/input_checks.gd: INPUT_TEST failures=[], exit 0.
- python tools/check_project.py: all 17 supplemental checks PASS.
- python tools/test_solo.py --seconds 16: PASS, 19.8 seconds with timeout/reconnect,
  292 snapshots. This is a short regression; earlier five-minute evidence remains
  in reports/Sprint01_evidence.md.
- python tools/test_local.py: both clients PASS (remote movement and aim), ping 7/14 ms.

## Actual network results

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

CLIENT_CONNECTED peer=1096587812
CLIENT_CONNECTED peer=1433757969
SOLO_TEST seconds=19.8 snapshots=292 coverage={ "forward": true, "reverse": true, "steer": true, "aim": true } stale=true reconnect=true failures=[]

Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

BEGIN status=Connecting to 127.0.0.1:2456 ... dedicated=false
CLIENT_CONNECTED peer=1145439351
LOCAL_TEST moved=true ack=true two=true remote=true aim=true ping=7 failures=[]

Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

BEGIN status=Connecting to 127.0.0.1:2456 ... dedicated=false
CLIENT_CONNECTED peer=1091977760
LOCAL_TEST moved=true ack=true two=true remote=true aim=true ping=14 failures=[]
```

## Remaining work

TANK-005 toggleable development overlay remains pending. Physical Android checks
remain pending: Android SDK/ADB and 4.7.2 templates were found, but adb devices -l
returned an empty device list. No APK install or real-device session was performed.
No VPS deployment or server configuration change was made.
