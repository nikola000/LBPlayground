# LBPlayground roadmap

Platform: **LBPlayground**. First game: **LBTanks**.

The source plan is [Complete Development Plan](Labudovo_Brdo_Playground_Complete_Development_Plan.md).
Local stabilization was accepted in [Sprint 01](SPRINT_01.md). The user authorized
[Sprint 02](SPRINT_02.md), verification of existing v0.3 core combat. Network jitter
and release logging remain open follow-ups; no broad feature expansion is authorized.

Do not start map import, additional games, matchmaking or broad refactoring until the stabilization exit gate passes. The real Yellow-sector map requires the original geographic source assets. Production deployment needs explicit approval after local and Android checks.

## Milestones

| Version | Result | Current status |
| --- | --- | --- |
| v0.2.1 | Stable input and local networking | Local acceptance passed; deployed VPS and Android/PC internet movement smoke tests passed |
| v0.3 | Verified core combat | 38 rule checks and reliable-state snapshot-loss duels passed locally; physical acceptance pending |
| v0.4 | Android controls and UX | Bird's-eye camera, shield ring, aim guide, safe-area HUD and settings verified on Xiaomi Android 14 (0.4.0-topdown-ux, code 8); 15-min manual two-phone play pending |
| v0.5 | Real Yellow-sector map | Pending original geographic assets |
| v0.6 | Lobby, compatibility and online flow | Pending |
| v0.8 | Gameplay and audiovisual polish | Pending |
| v1.0 | Private Android release | Pending |

Deployment evidence: [VPS deployment and rollback](reports/VPS_deployment_evidence.md).
Full internet combat/endurance acceptance remains open.

Core combat evidence: [Sprint 02](reports/Sprint02_combat_evidence.md).
TANK-006 local delivery evidence: [reliable match state](reports/TANK006_reliable_state_evidence.md).
Next gate: matching new client/server builds and physical Android-versus-PC combat acceptance before rollout.

Matching local HUD candidate prepared from bf9134f: Windows and Linux exports plus
the installed Android 0.3.2-hud APK. Windows startup passed; Linux runtime and
full exported-Windows/Android match acceptance remain pending. HUD appearance and
feel accepted by user report. [Artifacts and checks](reports/HUD_release_candidate_evidence.md).
Network-gap investigation is deferred at the user's request; no new VPS deployment.

Authorized deployment of matching bf9134f builds completed on 2026-10-23.
Isolated Linux startup, two Internet PC clients and brief physical phone/PC
movement/FIRE synchronization checks passed. User-reported local full-match
acceptance is recorded; full Internet combat/endurance remains open. Temporary
SSH access revoked. [Deployment and rollback](reports/HUD_VPS_deployment_evidence.md).

374ff78 occupied-spawn fix and aim-to-fire deployed after explicit authorization.
Linux startup, Internet movement and phone controls smoke passed; repeat the
occupied-spawn case manually online. Temporary SSH access revoked.
[Deployment evidence](reports/Respawn_VPS_deployment_evidence.md).

Sprint 03 (`b4f7244`, `PROTOCOL_VERSION = 3`: `OVER-TURRET` default camera, `56×56`
polished Test Arena, tank/shooting VFX, and server-authoritative Buff & `?` Mystery
Nerf bubbles) deployed to `87.106.165.69:2456` on 2026-12-16 after explicit
authorization. PC WAN client and physical Android 14 (`0.4.2-sprint03-bubbles`,
code 10) live VPS checks passed; temporary SSH key revoked.
[Sprint 03 deployment evidence](reports/Sprint03_VPS_deployment_evidence.md).
