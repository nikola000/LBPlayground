# Sprint 03 - LBTanks v0.4.2 Arena, Polish & Buff/Nerf Bubbles

Branch: `sprint03/arena-vfx-bubbles` (from `0551f7a`).
Protocol: bumps `PROTOCOL_VERSION` to `3` with explicit client/server compatibility check.
Note: Enlarges and polishes the **Test Arena** only. The real Yellow-sector Labudovo Brdo map remains deferred to v0.5 until original Map Studio / geographic source assets are provided.

## Issues

### TANK-007 — `OVER-TURRET` default camera & Protocol Version Handshake
- [ ] Set `OVER-TURRET` as the default camera preset (`preset 0`), keeping `TOP-DOWN`, `TACTICAL`, and `ANGLED` in `SETTINGS`.
- [ ] Add bidirectional `PROTOCOL_VERSION` handshake (`hello_client`, `protocol_mismatch`, and `"proto"` in snapshots) so mismatched clients/servers disconnect cleanly with an update message.
- [ ] Automated tests for default camera, handshake acceptance, and mismatch rejection.

### TANK-008 — Enlarged & Polished Test Arena (`56×56`)
- [ ] Expand arena from `40×40` to `56×56` (`ARENA_HALF = 28.0`) with symmetric tactical cover layout (open center plaza for `?` bubble, flanking lanes, corner bunkers) and 8 safe spawns.
- [ ] Visual polish (GL Compatibility / 90 FPS mobile budget): darker asphalt/concrete floor with tactical grid and center zone ring, two-tone perimeter walls with trim, multi-tier cover blocks with top caps and accent strips.
- [ ] Verify cover blocking, swept-shell anti-tunneling, spawn safety, solo and two-client movement.

### TANK-009 — Tank & Shooting VFX Polish
- [ ] Detailed low-poly tank geometry (sloped hull armor, side track guards, rear exhaust/antenna, turret hatch) and barrel recoil animation on fire.
- [ ] Shell tracers, punchier muzzle flash, impact sparks on cover/tank hits, multi-burst tank destruction explosion, and optional subtle camera shake (toggleable in `SETTINGS`).

### TANK-010 — Server-Authoritative Buff & Mystery `?` Nerf Bubbles
- [ ] Server-owned bubble spawns, pickup radius checks, active effect timers, and snapshot/lifecycle replication:
  - Side-lane clear Buff orbs (color + 3D label):
    - `REPAIR` (Green): `+35 HP` (clamped to 100)
    - `OVERDRIVE` (Cyan, `6.0 s`): `+35%` move speed & `0.40 s` fire cooldown
    - `POWER SHOT` (Gold, `6.0 s`): `50` damage per shell (2-shot kill)
    - `SHIELD` (Sky, `4.0 s`): `4.0 s` spawn-style shield protection (uses `ShieldRing`, never flashes `root.visible`)
  - Center Mystery `?` orb (Golden/Purple): grants either a strong Buff or a personal Nerf:
    - `SLOW` (Purple, `4.0 s`): `-40%` move speed
    - `OVERHEAT` (Red, `4.0 s`): `1.15 s` fire cooldown
- [ ] HUD active-effect readout and deterministic server tests covering all 6 effects, expiry, respawn, and two-client sync.
- [ ] No VPS deployment until all Sprint 03 issues pass local + physical Android checks and user explicitly authorizes deployment.
