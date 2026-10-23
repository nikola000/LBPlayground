# Android movement/shooting lag diagnostic - 2026-10-23

Baseline: 957c36f. User reported intermittent skipped motion on local PC hotspot;
a later manual pass was smooth, with possible shooting delay. VPS behavior was
not tested or assumed to improve this issue.

Connected Xiaomi lisa/2109119DG via wireless ADB 192.168.137.83:42057. First check
found the app in background. Later it was foreground but disconnected; rejoined
the selected 192.168.137.1 server for solo practice (1/8), UDP 2456. No multiplayer
match, damage/score modification, installation or VPS changes were performed.

Live HUD samples showed 91 then 90 FPS, frame 11.1 ms, ping 23 then 11 ms.
The later HUD showed session maximum snapshot gap 333 ms and maximum snapshot
handler work 4.89 ms. These are session maxima, not shooting-only measurements;
no temporal correlation with a user-visible hitch has been established. A gap
may come from server scheduling, delivery, or client packet processing; it does
not by itself establish UDP loss or a hotspot fault.

Frame measurement used SurfaceFlinger --latency on the game's BLAST SurfaceView,
sampled repeatedly and deduplicated by actual-present timestamp (second column).
Compared 3 seconds idle, an 8-second scripted held FIRE at native (2080,890), and
3 seconds after release. Cadence statistics exclude phase-boundary intervals.
This is solo scripted input, not a complete manual moving/aiming/firing duel.

| Phase | Presented samples | Median ms | p95 ms | Max ms | Intervals >33.3 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| idle | 253 | 11.105 | 11.125 | 11.222 | 0 |
| held_fire | 738 | 11.105 | 11.134 | 11.239 | 0 |
| after_release | 293 | 11.106 | 11.126 | 11.268 | 0 |

Raw timing data: tests/android-shooting-frame-result.json (ignored local evidence).
Final HUD screenshot: tests/android-lag-current.png (ignored local evidence).
Earlier capture attempts failed on remote shell quoting/non-numeric diagnostic
lines before recording valid timing data; only the completed capture is used.

No rendering freeze was reproduced in this short sample. It does not rule out
intermittent stutter, first-use effects, damage/explosions or two-player load.
The measurement is not input-to-photon latency and does not prove the subjective
shooting delay resolved.

Code review: inputs send at 20 Hz, server simulation at 30 Hz, snapshots at 15 Hz.
Local movement waits for authoritative snapshots and then interpolates. Shooting
waits for accepted input and server-confirmed reliable effects; held FIRE has an
intentional 0.65-second cooldown (roughly 0.667 seconds at 30 Hz). Projectile
positions also follow snapshots. These paths can feel delayed with steady FPS.
No networking, authority, cooldown, visual or input code has been changed here.

Next evidence needed: distinguish first-shot response from normal repeated-shot
cadence or an actual frame freeze, then capture the relevant press/ack/effect
or server/client snapshot timing. Do not assume a VPS will remove this delay;
internet routing may increase latency. No new APK or deployment is justified by
these measurements alone. The phone was left in local solo practice after test.
