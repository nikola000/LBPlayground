# Plan unapređenja mape — Labudovo Brdo (LBTanks)

> **Status:** Nacrt za zajedničku doradu  
> **Referentno istraživanje:** [REAL_TERRAIN_RESEARCH.md](file:///d:/LB/LBPlayground/docs/REAL_TERRAIN_RESEARCH.md)  
> **Ciljni stack:** Godot 4.7.2 (`GL Compatibility`), Android-first + PC, 30 Hz authoritative Linux server (`87.106.165.69:2456`, 1 vCPU / 826 MiB RAM).

---

## 1. Trenutno stanje i glavni problemi

- **Trenutna implementacija:**
  - Podaci: `maps/labudovo_brdo.json` (34 zgrade, 8 platoa, 4 rampe, 325 dinamičkih spotova, `130 m × 205 m`).
  - Logika visine i kolizije: `scripts/map_data.gd` (`get_ground_height`, `circle_hits_map`).
  - Vizuelni prikaz: `scripts/arena_visuals.gd` (proceduralni platoi, rampe, zgrade, ulice, drveće).
- **Šta trenutno kvari osećaj pravog reljefa:**
  1. Teren je sastavljen od odvojenih geometrijskih blokova (`hills`, `plateaus`, `ramps`), pa prelazi deluju „isečeno“ i veštački.
  2. Ulice i nagibi se teško uklapaju kada treba glatko da prate padinu oko škole i između zgrada.
  3. Tenk se trenutno kreće po visini `y`, ali se trup ne naginje po nagibu terena (nema pitch/roll osećaja uzbrdice).
  4. Ivica mape se naglo završava bez okolne siluete brda i dalekih zgrada.
  5. Nedostaju sitni prepoznatljivi detalji Labudovog Brda (betonski potporni zidovi sa ogradama, stepenice, behaton platoi, obeleženi školski tereni, klupe, svetiljke, kontejneri/automobili kao taktički zaklon).

---

## 2. Arhitektonski ugovor (šta MORA ostati očuvano)

Da ne pokvarimo multiplayer ni mobilne performanse, svako unapređenje mape mora poštovati:
1. **Single Source of Truth za server i klijenta:** `MapData.get_ground_height(map_data, Vector2)` i `MapData.get_ground_normal(map_data, Vector2)` rade iz istog lakog podatka (npr. `256×256` baked heightmap), bez teške 3D fizike na VPS-u.
2. **Stabilna kolizija i kretanje:** 30 Hz fizika na serveru, `circle_hits_map` ostaje brz (`< 0.2 ms` po ticku), granice zgrada i potpornih zidova su jasne i bez zaglavljivanja.
3. **Android `GL Compatibility` budžet:**
   - Cilj: `< 60k` vidljivih trouglova na ekranu, `< 40` draw call-ova za statičnu mapu, teksture kompresovane (`ETC2/ASTC`), bez teških Texture Arrays.
   - APK veličina ostaje kompaktna (`< 75 MB`).
4. **Igrivost ispred 100% geodetske tačnosti:** Tamo gde pravi teren ima neprohodno žbunje ili preusku stazu, blago ga otvaramo za tenkove (širina prolaza min. `4.5 m`, pregledne linije vatre, pošteni prilazi svim platoima).

---

## 3. Faze unapređenja mape

### Faza 0 — Prikupljanje realnih visinskih tačaka (Referentna osnova)
- [ ] Izabrati metod izrade: **A (Hibridni Python Heightmap + Godot)** ili **B (Blender Sculpt `.glb` + Baked Heightmap)** *(odluka korisnika)*.
- [ ] Prikupiti 15–25 referentnih nadmorskih visina sa **GeoSrbije / Google Earth-a** za ključne tačke mape:
  - Kote školske zgrade i oba sportska terena (košarka / fudbal).
  - Kote ulice na 6–8 tačaka duž kružnog toka oko škole.
  - Kote gornjih i donjih platoa za sva 4 bloka zgrada.
  - Opšti pad terena ka severu/jugu/istoku/zapadu (makro-nagib).
- [ ] Definisati „skalu visine za igru“ (npr. 1:1 ili 0.7× vertikalno skaliranje da brda izgledaju ubedljivo, a tenkovi lako savladavaju nagibe).

### Faza 1 — Jedinstveni Heightmap teren (`Single Continuous Terrain`)
- [ ] Kreirati generator/alat koji pravi **`maps/labudovo_brdo_height.png`** (16-bit grayscale, `256×256` ili `384×384`) + metadata (`min_y`, `max_y`, `half_x`, `half_z`).
- [ ] Nadograditi `scripts/map_data.gd`:
  - Bilinearno učitavanje visine `get_ground_height()` iz heightmap-a.
  - Dodati `get_ground_normal()` za nagib terena.
- [ ] Nadograditi `scripts/arena_visuals.gd`:
  - Generisati jedan gladak, kontinuiran teren (`ArrayMesh`) sa preciznim normalama (nema rupa, nema prelamanja).
  - Ulice i staze iscrtati direktno preko reljefa (ili kroz splatmap/decal sloj) tako da ulica **nikada** ne tone ispod brda.
- [ ] Verifikacija: svi testovi (`map_lb_checks.gd`, `combat_rules.gd`, `test_local.py`) prolaze; tenk glatko vozi uzbrdo/nizbrdo svuda po mapi.

### Faza 2 — Osećaj reljefa u kretanju i borbi
- [ ] **Pitch & Roll trupa tenka:** U `scripts/main.gd` klijentski vizuelni trup tenka glatko prati `MapData.get_ground_normal()` (čisto vizuelno na klijentu, server ostaje 2D + heightmap).
- [ ] **Oštri potporni zidovi i rampe:** Na mestima gde gornji plato prelazi u donji, dodati prave betonske potporne zidove (sa zaštitnom ogradom na vrhu) + široke, jasno obeležene rampe i dekorativne stepenice.
- [ ] **Teren-aware teksture (Splatmap / Vertex-Color shader):**
  - Ravni platoi → svetli behaton / beton.
  - Ulice → tamni asfalt sa ivičnjacima i suptilnim oznakama.
  - Blagi nagibi → trava.
  - Strmiji nagibi → tamnija zemlja/kamen.

### Faza 3 — Prepoznatljiva arhitektura Labudovog Brda
- [ ] **Zgrade:** Preciznije fasade (svetli beton, vertikalne linije terasa/prozora, tamniji prizemni sokl) i prepoznatljivi **zeleni kosi krovovi** (kao na referentnim fotografijama).
- [ ] **Osnovna škola i dvorište:** Prepoznatljiviji oblik krova škole, linije za košarku/mali fudbal na terenima, koševi/golovi kao vizuelni orijentiri (bez blokiranja igre na lošim mestima).
- [ ] **Kvalitetno osvetljenje i dubina:** Suptilne tamnije osnove oko zgrada i zidova (fake AO / contact shadow), prilagođene za `DAY`, `SUNSET` i `NIGHT` režime.

### Faza 4 — Taktički mikro-detalji i zakloni (Props)
- [ ] Parkirani automobili duž ulice (low-poly, server-synced kolizija gde služe kao zaklon).
- [ ] Klupe, žardinjere, kontejneri, niski zidovi oko platoa i centralni zakloni za dinamičnije borbe.
- [ ] Ulične svetiljke (sa toplim svetlom u `SUNSET` / `NIGHT` modu).
- [ ] Raznovrsnije drveće i žbunje na pravim zelenim površinama (van terena, ulica i škole).

### Faza 5 — Okolni horizont i atmosfera (Out-of-Bounds)
- [ ] Dodati low-poly **okolnu kulisu** (nastavak brda, daleke siluete zgrada i drveća van igrive zone) tako da mapa izgleda kao deo pravog Beograda/Labudovog Brda, a ne ostrvo u praznini.
- [ ] Suptilna atmosferska magla (`Environment` fog) usklađena sa `DAY` / `SUNSET` / `NIGHT`.
- [ ] Završni test performansi na fizičkom Android telefonu (`60 FPS` stabilno, bez štucanja) + mrežni test na VPS-u.

---

## 4. Otvorene odluke i beleške (popunjavamo zajedno)

- **Izbor glavnog alata za Fazu 1:** Probamo prvo **Metod A (Hibridni Python Heightmap + Godot)** na branch-u `feat/python-heightmap` (sačuvan backup tag/branch `backup/map-pre-heightmap` na `37c7d58`). Ako rezultat ne bude dovoljno ubedljiv, prelazimo na Blender Sculpt `.glb` + baked heightmap.
- **Koliko strmo da bude brdo u igri:** *(trenutno blag, igriv reljef sa organskim parkovskim prevojima, ravnim platoima `0.0 / -1.8 m` i školskim brdom `+0.8 m` — fino štelujemo posle prvog testa)*
- **Specifična mesta iz kraja koja OBAVEZNO moraju da se prepoznaju:**
  - *(ovde upisujemo konkretne zgrade, prolaze, stepenice, terene, kafiće/lokale ili orijentire koje želiš da istaknemo)*
