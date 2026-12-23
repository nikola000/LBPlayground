# Sprint 04 — Stabilnost, Mreža, Osećaj igre, Napredak (plan)

Baseline: `main` @ `f634272` (`v1.0.30`, `code 50`, `PROTOCOL_VERSION=8`; P5 bumps `PROTOCOL_VERSION=9`).
Status: **IN PROGRESS** — P1–P4 završeni (`v1.0.30`), P5–P6 merged i objavljeni (`v1.0.31`, `PROTOCOL_VERSION=9`), P7 (`feat/s04-p7-aim-assist`) i P8 (`feat/s04-p8-wrecks-tracks-music`) implementirani na feature branchovima.

Pravila koja važe za svaki paket:
- Poseban branch po paketu (`feat/s04-pN-...`) iz `main`; merge tek kad `tools/verify.ps1` prođe bez grešaka.
- Svaki paket dobija nove automatske provere (u `tests/`) i izmene u odgovarajućim `docs/*.md` u istom commit-u.
- Fizičko testiranje na Android telefonu se beleži posebno (sekcija na kraju), odvojeno od headless testova.
- Release (`tools/release.ps1`) i VPS deploy **samo uz izričito odobrenje**.
- Server ostaje jedini autoritet (kretanje, sudari, granate, šteta, rezultat). UDP `2456`, `30 Hz` fizika, `~15 Hz` snapshot-i se ne menjaju.

Redosled i release tačke:

| Paket | Tema | Branch | Release kandidat |
| --- | --- | --- | --- |
| P1 | UI test za telefon (sprečava pokvarena dugmad) | `feat/s04-p1-phone-ui-tests` | — |
| P2 | Logovi sa uređaja + „Pošalji izveštaj“ | `feat/s04-p2-device-logs` | — |
| P3 | Podela `main.gd` i `hud_builder.gd` (bez promene ponašanja) | `feat/s04-p3-split-monoliths` | — |
| P4 | Osvežena Android checklista + server hardening | `feat/s04-p4-qa-hardening` | **v1.0.30** |
| P5 | Glatko prikazivanje tuđih tenkova (interpolacioni bafer) | `feat/s04-p5-interp-buffer` | — |
| P6 | Lag compensation za pucanje | `feat/s04-p6-lag-comp` | **v1.0.31** |
| P7 | Aim assist + camera shake po klasi | `feat/s04-p7-aim-assist` | — |
| P8 | Olupine, tragovi gusenica, muzika | `feat/s04-p8-wrecks-tracks-music` | **v1.0.32** |
| P9 | Činovi + skinovi koji se otključavaju | `feat/s04-p9-ranks-skins` | — |
| P10 | Tutorijal za prvo pokretanje | `feat/s04-p10-onboarding` | **v1.0.33** |

---

## P1 — UI test za telefon

**Problem:** više puta su na telefonu izašla dugmad koja ne reaguju, modali koji ne mogu da se skroluju i klikovi u lobby-ju koji aktiviraju palicu/minimapu. Postojeći testovi proveravaju logiku, ne i da li se nešto stvarno može kliknuti.

**Šta pravimo:** `tests/ui_phone_checks.gd` (pokreće se iz `tools/verify.ps1`).
- Učitava `main` scenu i redom otvara svaki ekran: Main Menu, Mode picker + preview, Create/Join, Lobby (svi tabovi: Match Rules, Players/Teams, Tank Loadout, class picker), Settings (svi tabovi), hamburger meni, Leave dijalog, in-match HUD, Tank Forge picker, Death recap, spectator traka, reconnect overlay, kraj meča/rematch.
- Za svaku od rezolucija telefona: `2400×1080`, `2340×1080`, `1600×720` (mali Android), plus `1920×1080` (PC — isti UI).
- Provere za svako vidljivo dugme / slider / opciju:
  1. Ceo element je unutar ekrana (safe area).
  2. Dodirna površina je ≥ 44×44 px u logičkoj rezoluciji.
  3. **Stvarni klik:** šalje se `InputEventScreenTouch` (press+release) u centar elementa i proverava da se okinuo `pressed` / `value_changed` / `item_selected`. Tako se hvata i element koji je pokriven nekim drugim `Control`-om.
  4. Klik na UI **ne aktivira** virtuelnu palicu, nišan ni minimapu (regresija iz ranijih bugova).
  5. `ScrollContainer`: ako sadržaj prelazi visinu, mora da postoji skrol i poslednji element mora da se može doskrolovati i kliknuti prevlačenjem (touch drag).
  6. Širina/visina modala je ista pre i posle promene moda / opcije (hvata „treperenje“ i modal koji menja veličinu).
- Izlaz: `UI_PHONE_CHECKS=<broj>` i `failures=[...]` kao ostali testovi.
- Dodatno (ne headless, ručno pokretanje): `tools/ui_screens.ps1` pravi screenshot svakog ekrana u `build/ui-shots/<rezolucija>/` da možeš za 1 minut da pregledaš sve ekrane bez telefona.

**Gotovo kad:** test prolazi na trenutnom `main`, i namerno pokvaren primer (dugme ispod drugog panela) ga obara.

---

## P2 — Logovi sa uređaja + „Pošalji izveštaj“

**Problem:** kad nešto pukne na tvom telefonu, nemam nikakav trag.

**Šta pravimo:**
- `scripts/device_log.gd` (autoload): ring buffer poslednjih ~500 linija + upis u `user://logs/lbtanks.log` (rotacija 2 fajla × 256 KB).
  - Beleži: verziju, model uređaja, OS, rezoluciju, FPS/graphics podešavanja, `push_error`/`push_warning`, promene stanja konekcije, reconnect pokušaje, ulazak/izlazak iz sobe, prosečan FPS i ping na svakih 30 s.
  - Uključiti Godot `debug/file_logging/enable_file_logging` i za Android.
- Dugme **SEND REPORT** u Settings → About (i u hamburger meniju):
  - Šalje poslednjih ≤ 64 KB log-a preko postojeće ENet konekcije (RPC `submit_client_report`), bez novog HTTP servera.
  - Server: limit 1 izveštaj / 60 s po igraču, maks. 64 KB, čuva u `user://reports/` pored server binary-ja, maks. 200 fajlova (najstariji se brišu — VPS disk je 87%).
  - Klijent dobija kod izveštaja (npr. `R-7F3A`) koji mi samo pošalješ.
- Automatski zapis neuhvaćene greške u log pre gašenja.

**Gotovo kad:** test proverava rotaciju, limit veličine i rate limit; izveštaj iz lokalnog 2-client testa stiže na lokalni server.

---

## P3 — Podela velikih fajlova (bez promene ponašanja)

**Problem:** `main.gd` (6386 linija, 337 funkcija) i `hud_builder.gd` (5431) — svaka izmena UI-a lako pokvari nešto drugo.

**Kako:** izvlačenje po jedan modul, jedan commit po modulu, posle svakog ceo `verify.ps1` + P1 UI test. Bez preimenovanja RPC-ova (RPC-ovi ostaju na `main` čvoru zbog ENet putanja), moduli dobijaju referencu na `main` (isti obrazac kao postojeći `combat_sim.gd`, `bot_ai.gd`).

`main.gd` →
- `net_session.gd` — connect/disconnect, session token, 90 s reconnect, cold start, Android resume.
- `room_lobby_controller.gd` — lobby RPC logika (presets, pravila, timovi, klase).
- `snapshot_client.gd` — prijem snapshot-a, jitter, (kasnije P5 bafer).
- `spectator_controller.gd`, `scope_controller.gd`.

`hud_builder.gd` →
- `lobby_ui_builder.gd`, `settings_ui_builder.gd`, `match_hud_builder.gd`, `mode_picker_ui.gd`.

**Status (2026-12):** **DONE** na branchu `feat/s04-p3-split-monoliths` — `main.gd` spušten sa `6506` → `3485` linija (`net_session.gd`, `room_lobby_controller.gd`, `snapshot_client.gd`, `scope_controller.gd`, `spectator_controller.gd` + proširen `room_manager.gd`), a `hud_builder.gd` sa `5461` → `1074` linije (`mode_picker_ui.gd`, `lobby_ui_builder.gd`, `settings_ui_builder.gd`, `match_hud_builder.gd`). Svaki modul komitovan pojedinačno i prošao pun `tools/verify.ps1` (`UI_PHONE_CHECKS=4367`, solo + 2-client ENet). `docs/ARCHITECTURE.md` ažuriran.

---

## P4 — Android checklista + server hardening

- `docs/BACKLOG_AND_KNOWN_ISSUES.md`: zameniti zastarelu v1.0.18 listu novom checklistom za v1.0.30 (reconnect u pozadini, gašenje aplikacije < 90 s, presets, FPS/graphics, ability dugme, ping, death recap, profil, SEND REPORT).
- Server:
  - **AFK:** bez inputa 90 s tokom aktivnog meča → igrač prelazi u spectator; još 90 s → izbačen (ne važi u lobby-ju i za vreme death cooldown-a).
  - **Rate limit po igraču** za chat, ping, preset, lobby promene (token bucket), i odbacivanje prevelikih / nevalidnih RPC argumenata.
  - Ograničenje broja soba i igrača po IP-u.
- Testovi: AFK prelaz, rate limit odbacuje spam, legitimni input nikad nije odbačen.

**Status (2026-12):** **DONE** na branchu `feat/s04-p4-qa-hardening` (`scripts/server_hardening.gd`, `tests/hardening_checks.gd`, osvežena `v1.0.30` checklista u `docs/BACKLOG_AND_KNOWN_ISSUES.md`).

**Release kandidat v1.0.30** (P1–P4).

---

## P5 — Interpolacioni bafer za tuđe tenkove

**Trenutno:** tuđi tenkovi se izglađuju eksponencijalno + blago predviđanje iz poslednjeg snapshot-a (`main.gd` ~4155). Na 4G sa jitter-om to „kliza“ i trza.

**Šta pravimo:**
- Server u svaki snapshot dodaje `st` (server tick, int). `PROTOCOL_VERSION` → `9`.
- Klijent čuva poslednjih ~1 s snapshot-a po tenku i crta poziciju/ugao u trenutku `render_tick = najnoviji_tick − delay`, gde je `delay` adaptivan: `1.5 × snapshot interval (~100 ms) + jitter`, ograničen na 80–200 ms.
- Interpolacija između dva snapshot-a koja okružuju `render_tick`; ako bafer presuši, kratko predviđanje (maks. 150 ms) pa zamrzavanje.
- Sopstveni tenk ostaje kao do sada (lokalna predikcija + reconciliation).
- Tuđe granate: crtaju se po istom `render_tick` da se poklope sa tenkovima.
- HUD (dev mode): `INTERP 110ms • BUF 7`.

**Merenje / test:** `tools/test_local.py` sa ubačenim kašnjenjem 120 ms ± 40 ms i 3% gubitkom paketa; metrika „trzanje“ (skokovi pozicije > X po frejmu) pre/posle — mora da bude značajno manja.

---

## P6 — Lag compensation za pucanje

**Trenutno:** server proverava pogodak prema trenutnom stanju; sa 100 ms pinga igrač gađa tamo gde je meta bila.

**Šta pravimo:**
- Server čuva istoriju pozicija svih tenkova (ring buffer 1 s = 30 tickova).
- `submit_input` dobija polje `vt` (koji `render_tick` je klijent gledao kad je pucao).
- **Obične granate (putuju):** server stvara granatu „premotanu unapred“ za pola RTT-a (maks. 150 ms) duž putanje, tako da stigne kao što je igrač video. Klijent odmah prikazuje svoju granatu iz cevi.
- **Sniper / vrlo brze granate:** provera pogotka prema pozicijama mete u trenutku `vt` (rewind), maks. 200 ms unazad.
- Zaštita: preko limita se koristi limit (nema gađanja iza zaklona sa ogromnim pingom); zaklon/zid se proverava u sadašnjem stanju.
- Testovi: sa 120 ms simulacije, pogodak na metu koja se kreće bočno se priznaje kao što je klijent video; preko 200 ms se ne priznaje.

**Urađeno (P6):** `scripts/lag_comp.gd` + `CombatSim.step_shell` (fast-forward), `submit_input(..., vt)`, istorija po sobi (`RoomState.lag_hist`). Odstupanje od plana: rewind se primenjuje na SVE granate (ne samo sniper), jer klijent uvek vidi tuđe tenkove `oneway + interp delay` u prošlosti; sopstvena granata se i dalje crta iz snapshot-a + lead (poklapa se sa fast-forward-om). Splash koristi trenutno stanje. Test: `tests/lag_comp_checks.gd` (120 ms: pogodak priznat, bez komp. promašaj; 400 ms: ne priznaje se; zid blokira i uz maks. rewind + 150 ms fast-forward).

**Release kandidat v1.0.31** (P5–P6), obavezno 4G test na telefonu protiv VPS-a.

---

## P7 — Aim assist + camera shake

- **Aim assist (samo touch, samo klijent):** kada desna palica nišani unutar konusa ±8° oko neprijatelja na dometu i sa linijom vidljivosti, ugao kupole se blago privlači ka meti (sporije kretanje nišana preko mete + mali „magnet“).
  - Settings → Controls: `AIM ASSIST: OFF / LOW / MEDIUM` (default LOW na telefonu, OFF na PC mišu).
  - Ne radi u scope-u preko 50% zoom-a, ne radi na saigrače, ne radi kroz zid.
  - Server se ne menja — assist samo menja input koji klijent šalje (server autoritet ostaje).
- **Camera shake po klasi:** jačina po klasi (Artillery/Heavy jače, Scout slabije) za sopstveni pucanj, primljen pogodak i eksploziju u blizini; Settings `SCREEN SHAKE: OFF / LOW / FULL`.
- Testovi: konus, LOS i prijatelj/neprijatelj filtar, OFF ne menja input.

**Urađeno (P7):** `scripts/aim_assist.gd` + integracija u `scope_controller.gd`, `snapshot_client.gd`, `settings_store.gd`, `settings_ui_builder.gd` i `main.gd`. `AIM ASSIST: OFF / LOW / MEDIUM` (`LOW` default na telefonu, `OFF` na PC; samo analog stick/touch, bez miša/strelica; isključuje se preko `50%` scope zoom-a; `±8°` konus, LOS preko `BotAI._has_los`, ignorisanje saigrača/cloak/mrtvih). `SCREEN SHAKE: OFF / LOW / FULL` (migracija iz `camera_shake_enabled`) skalira jačinu po klasi (`Scout 0.62×` → `Artillery 1.65×`), primljen pogodak prema klasi napadača i udaljenost eksplozije (`28m`/`24m` falloff). Test: `tests/aim_assist_checks.gd` (konus, domet, filtri, pravi LOS na Labudovom Brdu, OFF/scope passthrough, friction/magnet bez overshoot-a, shake skale).

---

## P8 — Olupine, tragovi gusenica, muzika

- **Olupine:** na kill eventu ostaje spaljena kopija tenka (tamni materijal, iskrivljena kupola, dim) 5 s pa tone u zemlju. Samo vizuelno, bez kolizije. Maks. 6 istovremeno; na `GRAPHICS: LOW` 2 s i bez dima.
- **Tragovi gusenica:** `MultiMesh` ring buffer ~256 dečala po tenku u blizini kamere, nestaju za 6 s. Isključeno na `GRAPHICS: LOW`.
- **Muzika:** trenutno je nema uopšte.
  - 3 petlje: Main Menu, meč, poslednjih 30 s / sudden death (prelaz crossfade-om).
  - Izvor: CC0/royalty-free OGG (cilj ≤ 1.5 MB po stazi, ukupno ≤ 4 MB u APK-u) — biramo zajedno pre implementacije.
  - Settings → Audio: novi `MUSIC` slider (default 40%), nezavisan od SFX.
- Testovi: limit broja olupina, LOW isključuje tragove, music bus postoji i poštuje slider.

**Urađeno (P8):** `scripts/battlefield_fx.gd` (spaljene olupine bez kolizije, maks. `6`, `5 s` + dim + tonjenje na HIGH / `2 s` bez dima na LOW; `MultiMesh` ring buffer od `256` tragova gusenica sa `6 s` fade-om i gašenjem/čišćenjem na LOW) + `scripts/music_manager.gd` (proceduralna muzika, `0 MB` u APK-u: `menu`, `match`, `intense` loopovi sa `1.2 s` crossfade-om, poseban `Music` bus vezan na `Master`, default `40%` `MUSIC` slider pored `VOL` slidera u Settings → Gameplay). Test: `tests/p8_checks.gd`.

**Release kandidat v1.0.32** (P7–P8).

---

## P9 — Činovi + skinovi

- **Činovi:** XP iz postojećeg `profile_store.gd` (`kills×10 + wins×50 + dmg/100`), 10 činova (Recruit → LB General). Ikonica čina pored imena u lobby-ju, scoreboard-u i kill feed-u.
  - Klijent šalje broj čina (0–9) pri ulasku u sobu; server ga samo clampuje. Kozmetika, ne utiče na gameplay.
- **Skinovi/šare:** Matte, Urban Camo, Hazard Stripes, Carbon, Gold Trim, LB Yellow — otključavaju se dostignućima (25 killova, 10 pobeda, streak 5, 100 mečeva...). Biraju se u Tank Loadout tabu (preview), primenjuju se kao override materijala u `tank_visuals.gd`; boja tima/zgrade ostaje dominantna da timovi ostanu prepoznatljivi.
- Protokol: `rank` + `skin` u join/hello, `PROTOCOL_VERSION` +1.
- Testovi: XP → čin, otključavanje, clamp nevalidnih vrednosti, skin ne skriva boju tima.

**Urađeno (P9):** `scripts/progression_system.gd` (10 činova `Recruit` → `LB General` po formuli `kills×10 + wins×50 + dmg/100`, 6 skinova: `Matte`, `Urban Camo`, `Hazard Stripes`, `Carbon`, `Gold Trim`, `LB Yellow` sa otključavanjem kroz dostignuća i dominantnom bojom tima/zgrade), proceduralne armor teksture u `scripts/stylized_materials.gd`, preview/apply u `tank_visuals`/`arena_visuals`/`menu_tank_preview`, kompaktan `SKIN` picker (3×2) u Tank Loadout (mobile i desktop), rank tag `[RCT]`..`[GEN]` u lobby-ju, scoreboard-u i kill feed-u. Protokol podignut na **`PROTOCOL_VERSION = 10`** (`hello_client`, `request_*`, `set_player_skin`, snapshot indeksi `26` i `27`; slim 15 Hz tuple ostaje 15 polja). Test: `tests/p9_checks.gd`.

---

## P10 — Tutorijal za prvo pokretanje

- Pri prvom pokretanju (`settings_store` flag `onboarding_done`): ponuda `TUTORIAL (30s)` / `SKIP`.
- Lokalni solo meč protiv 1 statičnog pa pokretnog bota, 4 koraka sa strelicom/oznakom na stvarnoj kontroli: **pomeri se → nišani → pucaj → iskoristi ability**. Svaki korak se završava kad ga igrač uradi.
- Ponovo dostupan iz Settings → Help.
- Testovi: flag, preskakanje, svaki korak napreduje tek posle akcije.

**Urađeno (P10):** `scripts/tutorial_controller.gd` (100% offline/lokalni tutorijal bez mreže i bez promene `PROTOCOL_VERSION`): pri prvom pokretanju (`onboarding_seen == false`) prikazuje ponudu **`TUTORIAL (30s)`** / **`SKIP`**, a dostupan je ponovo iz `Settings → MATCH` pored `HOW TO PLAY`. Koristi prave kontrole (`local_drive`, `local_aim`, `dash_button`) sa ne-blokirajućim pulsirajućim highlight okvirom i strelicom (`MOUSE_FILTER_IGNORE`), 4 koraka zaključana na stvarne akcije (**Move → Aim → Fire → Ability**), statičnog pa pokretnog bota na pravoj Labudovo Brdo areni, `EXIT` dugme, završnu karticu (`RETRY` / `PLAY NOW`), i čisto vraćanje u Main Menu. Test: `tests/p10_checks.gd`.

**Release kandidat v1.0.33** (P9–P10).

---

## Fizičko testiranje na Android-u (popunjava se posle svakog release kandidata)

| Release | Šta testirati na telefonu | Rezultat |
| --- | --- | --- |
| v1.0.30 | Sva dugmad/skrol u svim ekranima, SEND REPORT, AFK prelaz, reconnect | — |
| v1.0.31 | 4G vs VPS: glatkoća tuđih tenkova, osećaj pogodaka | Instalirano preko ADB (`2109119DG`), korisnik potvrdio: „čini se da je sve u redu“ (nije zabeleženo automatizovano 4G/ping merenje) |
| v1.0.32 | Aim assist LOW/MED, shake, olupine, tragovi, muzika, temperatura na LOW | — |
| v1.0.33 | Činovi/skinovi, tutorijal na čistoj instalaciji | — |
