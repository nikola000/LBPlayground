# Android server-address input fix

Date: 2026-10-22. Branch: sprint01/mobile-address-input.
Godot 4.7.2. Local project: D:/LB/LBPlayground.

## Root cause

The earlier stabilization disabled pointing/emulate_mouse_from_touch globally.
This prevented taps from focusing/editing the native LineEdit server-address field.
This was a regression introduced during the joystick hardening.

## Changes

- project.godot: re-enabled touch-to-mouse emulation for native GUI controls.
- scripts/virtual_stick.gd: ignore InputEventMouse events whose device is
  InputEvent.DEVICE_ID_EMULATION; raw touch indices still own each stick.
- scripts/main.gd: explicit virtual keyboard support, select-all on focus, clear
  button and address placeholder. FIRE button-up preserves any raw touch owner.
- tests/menu_touch_checks.gd: real GUI tap -> focus -> text replacement -> exactly
  one CONNECT press. --without-emulation reproduces the old setting.
- tests/input_checks.gd: emulated mouse press/release must not steal/reset a
  touch-owned drive stick while the second finger holds aim.

Reference: [Godot InputEvent emulation ID](https://docs.godotengine.org/en/4.7/classes/class_inputevent.html).
The user-added Android texture-import setting and export preset were preserved.
No RPC, UDP port, authoritative simulation or VPS change.

## Verification

- main.gd and virtual_stick.gd --check-only: PASS.
- The first headless menu test was invalid: the headless display stays 64x64,
  so taps missed the menu even after requesting a larger window. It was not
  counted as proof. The corrected test uses a real Windows/OpenGL 1280x720 window.
- Real GUI regression, mouse emulation disabled: expected FAIL, exit 1.
- Same GUI regression, emulation enabled: PASS, exit 0; address replaced and
  CONNECT pressed exactly once.
- Synthetic joystick/finger/FIRE/focus/keyboard checks: INPUT_TEST failures=[].
- tools/check_project.py: 17 supplemental structural/resource checks PASS.
- Short solo network regression: PASS, 19.8 seconds including timeout/reconnect,
  297 snapshots. Two-client remote movement/aim regression: PASS, 17 ms RTT each.
  These clients used the already-running trusted local server on UDP 2456
  (PID 17436, launched from this same project); only newly created client
  processes were cleaned up. The user's local server remained running.
- Export: --headless --path . --export-debug LBTanks build/android/LBTanks-ip-fix.apk,
  exit 0; APK signed and verified. Exporter also emitted the existing non-fatal
  missing-project-icon error and used template icons. No icon was added in this fix.
- APK installed with adb install -r: Success on model 2109119DG/lisa, Android 14.
- Physical on-screen keyboard/touch typing is NOT yet verified. A screen overlay
  obstructed inspection and a subsequent foreground-window probe was inconclusive.
  No obstructed screenshot was retained. User should tap/edit the field and confirm.

## APK

Path: build/android/LBTanks-ip-fix.apk
SHA-256: bc020eeb154da8f6b10dd9692a8c325aad65f7f973c8f22cb18773e5938ecb3d
The user's previous build/android/LBPlayground.apk remains available.

## GUI reproduction output

Before (expected failure):
```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
OpenGL API 3.3.0 NVIDIA 582.78 - Compatibility - Using Device: NVIDIA - NVIDIA GeForce GTX 960M

MENU_GEOMETRY root=(1280, 720) field=[P: (50.0, 159.0), S: (424.0, 48.0)] window=0
MENU_TOUCH_TEST emulation=false focused=false address=127.0.0.1 failures=["touch tap did not focus server address", "focused address did not accept text input"]
```
After:
```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
OpenGL API 3.3.0 NVIDIA 582.78 - Compatibility - Using Device: NVIDIA - NVIDIA GeForce GTX 960M

MENU_GEOMETRY root=(1280, 720) field=[P: (50.0, 159.0), S: (424.0, 48.0)] window=0
MENU_TOUCH_TEST emulation=true focused=false address=192.168.72.182 failures=[]
```

## Network regression output

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

CLIENT_CONNECTED peer=1312722755
CLIENT_CONNECTED peer=888333680
SOLO_TEST seconds=19.8 snapshots=297 coverage={ "forward": true, "reverse": true, "steer": true, "aim": true } stale=true reconnect=true failures=[]

Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

BEGIN status=Connecting to 127.0.0.1:2456 ... dedicated=false
CLIENT_CONNECTED peer=957470169
LOCAL_TEST moved=true ack=true two=true remote=true aim=true ping=17 failures=[]

Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

BEGIN status=Connecting to 127.0.0.1:2456 ... dedicated=false
CLIENT_CONNECTED peer=1847163440
LOCAL_TEST moved=true ack=true two=true remote=true aim=true ping=17 failures=[]
```

## Manual next step

Open LBTanks Test, tap Server IP, replace the selected address with
192.168.137.1 while the phone is connected to this PC's hotspot, then CONNECT.
Verify the Android keyboard, clear button and simultaneous drive/aim/FIRE.
Use the PC's LAN address instead if the phone changes networks.
