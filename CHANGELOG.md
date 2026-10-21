# Changelog

## v0.2 stabilization (2026-10-21)

- Removed shield visibility blinking and enabled authoritative solo practice.
- Hardened physical keyboard actions, finger ownership, outside release and focus reset.
- Added sequenced input acknowledgements, stale-input timeout, ping and HUD diagnostics.
- Defaulted to localhost; added Godot input and two-client ENet test harnesses.
- See STABILIZATION.md for verification and remaining manual checks. No deployment performed.

## v0.2

- Replaced directional network-test input with throttle, steering, world-space aim and held fire.
- Added authoritative tank-vs-world and tank-vs-tank collision and moving shells.
- Added hit points, cooldown, deaths, respawning, spawn protection and 5-kill win logic.
- Added five-minute round clock, end-of-round scoring and unanimous rematch voting.
- Added runtime low-poly tank meshes, independent turrets, shot visuals, hit flashes and generated WAV effects.
- Added two-thumb joystick UI, Android fire button, client scoreboard and camera-follow.
- Same ENet UDP 2456 / headless Godot deployment as v0.1; RPC protocol **incompatible** with v0.1.

## v0.1 (previous)

- Headless multiplayer server and 2-client movement prototype, empirically tested by user.
