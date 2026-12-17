# Istraživanje: Kako napraviti 3D game mapu koja liči na pravi reljef (Labudovo Brdo / Godot 4)

Ovaj dokument služi kao trajna tehnička referenca za **LBPlayground / LBTanks** (Godot 4.7.2, `GL Compatibility` renderer, Android-first + PC, 30 Hz headless Linux server na skromnom VPS-u).

---

## 1. Zašto je urbani reljef (blok od ~130×205 m) specifičan?

Naša trenutna mapa (`maps/labudovo_brdo.json`) pokriva realan urbani prostor dimenzija oko **130 m × 205 m** (škola, školsko dvorište, okolna ulica i blokovi zgrada sa gornjim i donjim platoima).

Ključna stvar koju mnogi promaše kada prave mape pravih mesta:
- **Makro-reljef** je opšti nagib brda (npr. pad Labudovog Brda ka dolini i uzvišenje oko škole).
- **Mikro-reljef** su veštački, „čovekom napravljeni“ oblici: ravni gornji/donji platoi ispred zgrada, potporni zidovi od 1.5–3 m, stepenice, prilazne rampe, ravni sportski tereni i ulice sa ivičnjacima.

Javni satelitski modeli visine (DEM) imaju rezoluciju **25–30 m po pikselu**. Na mapi od `130×205 m`, to je samo **4×7 piksela** — dovoljno za opšti pravac brda, ali **potpuno nedovoljno** za platoe, ulice i potporne zidove. Zato skoro svi uspešni game dev projekti koriste **hibridni pristup**.

---

## 2. Izvori pravih podataka o reljefu za Srbiju / Beograd / Labudovo Brdo

| Izvor | Rezolucija | Tip | Dostupnost | Za šta je koristan |
| :--- | :--- | :--- | :--- | :--- |
| **GeoSrbija (RGZ)** (`geosrbija.rs`) | Visoka (ortofoto, izohipse, katastar, tačke visine) | Nacionalni GIS portal | Besplatan web pregled (WMS/WFS); sirov LiDAR samo na zahtev RGZ-u | **Najbolja referenca za Labudovo Brdo** — ručno očitavanje tačnih nadmorskih visina ključnih tačaka (škola, ulica, gornji/donji platoi) + ortofoto podloga |
| **Copernicus DEM GLO-30** | 30 m | Globalni DSM (uključuje zgrade/krošnje) | Potpuno besplatan (Copernicus Data Space, OpenTopography, GEE) | Opšti makro-nagib terena i okolnog horizonta/pozadine van arene |
| **AWS Terrain Tiles (Mapzen Terrarium)** | ~10–30 m | RGB-kodirani PNG tile-ovi | Besplatan S3 bucket (`elevation-tiles-prod`) | Brzo povlačenje makro-reljefa preko Python/QGIS skripti |
| **OpenStreetMap (`map.osm`)** | Sub-metarski 2D vektori | Zgrade, putevi, tereni, parkovi | Potpuno besplatan (već koristimo!) | Tačni 2D oblici zgrada, ulica, dvorišta i terena |
| **Fotografije / dron / Google Earth** | Vizuelna referenca | Visinska razlika, krovovi, stepenice | Besplatno za vizuelnu referencu (*ne ripovati 3D mesh!*) | Provera odnosa visina platoa, potpornih zidova, krova škole i zgrada |

> **Zaključak za podatke:** Za blok od `130×205 m` u Beogradu, **kombinacija OpenStreetMap vektora + 15–25 izmerenih visinskih tačaka sa GeoSrbije / Google Earth-a + naših fotografija** daje 10× tačniji i igriviji rezultat od sirovog 30m satelitskog DEM-a.

---

## 3. Kako su drugi pravili 3D game mape od pravih mesta (6 metoda)

### Metoda A — Hibridni Heightmap (2D visinska mreža `256×256` + OSM + ručno „peglanje“)
- **Kako rade drugi:** Generiše se 16-bitna grayscale slika visine (`heightmap.png`) ili mreža float vrednosti. Prvo se nanese makro-nagib brda, zatim se preko OSM poligona automatski „utisnu“ (stamp-uju) ravne ulice, ravni sportski tereni i ravni gornji/donji platoi sa glatkim prelazima ili oštrim potpornim zidovima, a na kraju se ručno dotera četkicom (u Blenderu, QGIS-u ili mini-editoru).
- **Kako radi u Godot 4:**
  - Klijent pravi **jedan kontinuiran, gladak `ArrayMesh`** iz heightmap-a (nema rupa, nema prelamanja ulica pod brdom!).
  - Teksture (trava, asfalt, beton platoa, šljunak) se mešaju preko jednog laganog **splatmap / vertex-color shadera** koji radi na svakom Android GPU-u u `GL Compatibility`.
  - Server učitava isti `heightmap` i računa visinu u `O(1)` (bilinear interpolation) — troši praktično 0% CPU-a na VPS-u.

### Metoda B — Blender Pipeline (`BlenderGIS` + `Blosm` → Sculpt/Model → `.glb` + baked heightmap)
- **Kako rade drugi (najpopularniji indie Godot 4 workflow):**
  1. U Blenderu se preko **Blosm** (besplatan za osnovne zgrade/puteve) ili našeg OSM-a uvezu zgrade i ulice.
  2. Teren se napravi kao mreža i ručno isklesa u Blender Sculpt/Edit modu (četkicama se glatko naprave padine, ravne ulice, tačni potporni zidovi, stepenice i rampe).
  3. Zgrade dobiju prave zelene krovove, terase, ulaze, i **baked Ambient Occlusion** (AO senke u ćoškovima daju ogroman skok u realizmu bez opterećenja mobilnog GPU-a!).
  4. Iz Blender-a se eksportuje optimizovan **`.glb`** za klijenta + mala Python skripta u Blenderu „uslika“ teren odozgo u **`256×256` heightmap** koji koristi naš headless server!
- **Zašto ga studiji vole:** Potpuna umetnička kontrola; teren i zgrade se savršeno uklapaju bez ijedne rupe ili „plutajuće“ ulice.

### Metoda C — Parametarski JSON teren (naš trenutni sistem: `hills` + `plateaus` + `ramps`)
- **Kako radi:** Visina svake tačke je formula (elipse/kutije za brda + poligoni platoa + pravougaone rampe).
- **Prednosti:** Mali JSON fajl, lako se verzioniše u Gitu, server i klijent dele isti kod.
- **Ograničenja:** Kada se više elemenata sudari (ulica + brdo + rampa + plato + zgrada), nastaju vizuelni konflikti, odsečeni prelazi i neprirodne kosine; teško je dobiti organski izgled pravog naselja.

### Metoda D — Godot Terrain Plugin (`Terrain3D` / `HTerrain`)
- **Kako radi:** C++ GDExtension (`Terrain3D`) ili GDScript addon sa ugrađenim četkicama za vajanje i farbanje tekstura direktno u Godot editoru + automatski LOD.
- **Prednosti:** Fantastično za ogromne open-world mape (2×2 km i više).
- **Zašto NIJE dobar izbor za LBTanks:**
  - `Terrain3D` koristi velike **Texture Arrays** i kompleksne uber-shadere koji prave probleme na starijim Android OpenGL ES 3.0 (`GL Compatibility`) drajverima (Mali/Adreno).
  - Dodaje C++ GDExtension binarni fajl za Windows, Android i Linux server.
  - Preteško rešenje za arenu od `130×205 m`.

### Metoda E — QGIS + Čisti satelitski DEM (Copernicus GLO-30 / AWS Terrarium → 16-bit PNG)
- **Kako radi:** U QGIS-u se iseče DEM za koordinate naselja, re projektuje u metre (UTM) i eksportuje kao 16-bitni heightmap.
- **Ograničenja:** 30m rezolucija potpuno „ispegla“ urbani blok — odlično samo kao **prvi sloj (makro-nagib)** ili za daleke planine/pozadinu (Avala, Košutnjak, Rakovica u daljini!).

### Metoda F — Photogrammetry / Google 3D Tiles (Cesium / dron)
- **Kako radi:** Direktno preuzimanje ili skeniranje stvarnog 3D mesha.
- **Zašto NIJE za nas:** Izbliza (iz tenka) geometrija izgleda „istopljeno“, ima stotine hiljada neurednih trouglova, teksture zauzimaju stotine MB (ubija Android APK i RAM), a Google 3D Tiles ToS zabranjuje ripovanje za igre.

---

## 4. Uporedna tabela metoda (za LBTanks stack)

| Metoda | Brzina izrade | Lakoća korišćenja | Realizam reljefa | Android `GL Compatibility` performanse | Kompatibilnost sa našim 30 Hz VPS serverom |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **A. Hibridni Heightmap + OSM stamp + Splats** | Brza (1–2 dana) | Srednja (kod + alati) | Visok (8/10) | **Odlične** (1 mesh, 1 lagan shader) | **Savršena** (`O(1)` lookup iz PNG/grid-a) |
| **B. Blender Sculpt (`.glb`) + Baked Heightmap** | Srednja (2–4 dana) | **Najlakša za vizuelno vajanje** | **Najviši (9.5/10)** | **Odlične** (optimizovan `.glb` + baked AO) | **Savršena** (server čita baked heightmap) |
| **C. Trenutni parametarski JSON** | **Najbrža** (sati) | Teška za fine spojeve | Nizak–Srednji (5/10) | Odlične | Savršena |
| **D. Terrain3D plugin** | Srednja | Laka u editoru | Visok (8.5/10) | Loša/Rizična (Texture Arrays na GLES3) | Komplikovana (GDExtension na Linuxu) |
| **E. Čisti satelitski DEM (30m)** | Vrlo brza | Srednja (QGIS) | Nizak za mali blok (3/10) | Odlične | Savršena |
| **F. Fotogrametrija / 3D Tiles** | Brza za uvoz, užasna za čišćenje | Teška | Loš izbliza (4/10) | Katastrofalna za mobilni | Nepraktična |

---

## 5. Presuda: Najlakši, Najbrži i Najbolji za nas

1. **Najbrži put (1 dan):** **Metoda A (Hibridni Heightmap iz Pythona + GeoSrbija visinske tačke)**
   - Napišemo Python generator koji iz realnih visinskih tačaka (makro-nagib) + OSM ulica, dvorišta i platoa izračuna glatku `256×256` heightmap mrežu (sa urezanim ravnim ulicama koje prate brdo, ravnim platoima i glatkim rampama), a u Godotu zamenimo iseckani teren jednim glatkim `ArrayMesh`-om sa vertex-color/splatmap teksturisanjem.
   - **Rezultat:** Odmah nestaju sva prelamanja, rupe i ulice koje tonu ispod brda; teren izgleda organski i prirodno.

2. **Najlakši za ručno „fino štelovanje“:** **Metoda B (Blender Sculpt + `.glb` + baked heightmap)**
   - Ako želiš da vizuelno gledaš mapu i četkicom podižeš/spuštaš padinu, praviš stepenice, zidove i krovove — Blender je 10× lakši od pisanja brojeva u JSON-u.

3. **Najbolji put dugoročno (Kombinacija A + B):**
   - **Korak 1 (osnova):** Pređemo sa krutog parametarskog terena na **jedinstveni `256×256` heightmap** (generisan iz realnih visina Labudovog Brda + OSM ulica/platoa) kao *single source of truth* za server i klijenta.
   - **Korak 2 (vizuelni skok):** U Blenderu (ili preko unapređenog generatora) dodamo realne detalje okoline: potporne betonske zidove sa ogradama, trotoare/ivičnjake, prepoznatljive zelene krovove zgrada Labudovog Brda, školske terene (linije za basket/fudbal, golovi, koševi), parkirane aute, klupe, uličnu rasvetu i **daleki horizont (skybox / niska silueta brda oko Labudovog Brda)** tako da mapa više ne „visi u praznini“.

---

## 6. Trikovi koji najviše doprinose osećaju „pravog reljefa“ (čak i na mobilnom)

1. **Kontinuirani teren sa 1–2 m mrežom + normali po tlu:** Umesto ravnih kutija, blagi nagib od 3–8° na travnjacima i ulicama odmah daje osećaj brda kada se senke i svetlo prelamaju preko njega.
2. **Nagib tenka (Pitch & Roll po normali terena):** Kada tenk ide uzbrdo/nizbrdo, njegov trup se naginje po normali terena (`surface normal`)! To je jedan od najjačih vizuelnih signala reljefa u igrama sa tenkovima (World of Tanks, War Thunder, Brawl/Tank arene).
3. **Potporni zidovi + stepenice + ograde na prelazima platoa:** Umesto „razvučenog zelenog trougla“ gde se gornji plato spušta na donji, stavi se čist betonski zid sa tamnijim dnom (AO) i metalnom ogradom na vrhu — tačno kao na fotografijama Labudovog Brda!
4. **Splatmap / Triplanar ili Vertex-Color teksture:** Trava na nagibu, tamniji šljunak/zemlja na strmijem delu, sivi asfalt sa belim linijama na ulici, behaton ploče na platoima zgrada.
5. **Okolni horizont (Out-of-bounds kulisa):** Nizak low-poly pojas zgrada, drveća i brda van igrive granice (vidi se na slikama Labudovog Brda — pad ka Rakovici i brda u daljini), sa blagom atmosferskom maglom (`Fog`), čini da se osećaš kao da si stvarno na brdu, a ne na letećoj ploči!
