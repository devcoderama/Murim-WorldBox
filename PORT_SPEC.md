# PORT_SPEC — Murim Pixel (web TypeScript) → Godot 2D

> Spesifikasi port Fase 1. Sumber: `~/workspace/murim-pixel/src/` (READ-ONLY,
> jangan diubah) + GDD di `docs/` (v1.3). Bahasa: Indonesia.
> **Aturan konflik: bila web dan GDD beda, GDD yang benar.** Semua perbedaan
> yang ditemukan dicatat di §0. File ini BUKAN kode game — builder
> mengimplementasikan dari sini. File data siap pakai ada di `data/`
> (`provinces.gd`, `sprites.gd`, `realms.gd`, `tools.gd`).

## §0 — Perbedaan web vs GDD (GDD menang) + koreksi angka tugas

| # | Soal | Web | GDD / keputusan | Yang dipakai Fase 1 |
|---|------|-----|-----------------|---------------------|
| 1 | 1 tahun game | `YEAR_SEC = 12` dtk (`core/rules.ts`; komentar kultivasi juga 12 dtk) | `02-world-rules.md` §2.4: **~60 dtk di 1×** | **60 dtk.** Dampak: semua laju *per tahun game* (Qi, lapar, umur) tidak berubah angkanya — yang berubah hanya laju *waktu nyata*. Laju per detik sim (mis. makan +16/dtk sim) ikut melambat 5× dalam waktu nyata karena `dtYear = dt/60`. Jangan "memperbaiki" angka per-tahun untuk mengkompensasi. |
| 2 | Kecepatan sim | Tombol 1×/2×/4×/8×/16× (web, `ui.ts`) | `02-world-rules.md`: pause, **1×/2×/5×** | **Pause + 1×/2×/5×.** 16× web tidak dibawa. |
| 3 | Jumlah tool | **27 alat** di array `TOOLS` (`tools.ts`; header file itu sendiri menulis "26 alat" — salah hitung) | GDD 08 tidak memberi angka total; "34 god power" adalah hitungan **Game-WorldBox asli** (bukan Murim Pixel) | **27 alat** di `data/tools.gd`. Jangan klaim 34; 7 alat "hilang" tidak pernah ada di Murim Pixel. |
| 4 | `Berkah Qi` | Web: sembuh + kenyang + suburkan tanah (`tools.ts` `bless`); tanpa efek Qi | GDD 08 §5.3: **kultivasi ×3 selama 1 tahun** | **Keduanya**: efek web + Qi ×3 selama 1 tahun game pada entitas di area (implementasi: `bless_until` per entitas, pengali Qi — lihat §10). |
| 5 | `Kesengsaraan Langit` | Web: petir ke sembarang titik, bunuh radius 1,6 tile | GDD 08 §5.3: petir ke **1 pendekar** — uji naik realm | Fase 1 = perilaku web (petir titik). Target-pendekar GDD dicatat sebagai Fase 2 (butuh UI pilih target). |
| 6 | Qi dasar/tahun | `QI_BASE_PER_YEAR = 4` | Usulan awal tugas web: 2 | **4** (keputusan web yang dipertahankan; GDD tidak memberi angka). Alasan web: realm 2 terjangkau bakat biasa dalam satu masa hidup. |
| 7 | Nama danau | Web: danau visual **tanpa nama kanonik** | GDD 03: sama — "bukan nama kanonik" | `LAKES` memakai label internal `Danau Barat`/`Danau Timur`; **jangan tampilkan sebagai nama kanonik**. |
| 8 | Rumah/pagoda | Web: **bukan grid string** — digambar prosedural `paintHouse()` (`objects.ts`, rect fill 15×14) | — | Grid `HOUSE_GRID_*` di `data/sprites.gd` adalah **hasil bakar** `paintHouse` yang sama (urutan rect persis). Bukan salinan literal — karena literalnya tidak ada. |
| 9 | Pohon/batu | Web: prosedural (`paintCanopyBlobs`, `paintPine`, …) + RNG objek | — | **Di luar Fase 1.** Builder render boleh memakai sprite pohon sederhana sendiri; tidak ada grid pohon di file data. |
| 10 | `project.godot` | — | — | **Belum ada** di proyek ini (hanya `export_presets.cfg` warisan 3D + folder kosong). Builder 1 membuatnya; 4 file data sudah lolos `godot --headless --check-only` (Godot 4.4, proyek sementara di `/tmp` — lihat §16). |

## §1 — Arsitektur & pembagian kerja 4 builder

### 1.1 Scene tree `Main`

```
Main (Node2D, scenes/Main.tscn)
├── World (Node2D)                  # Builder 2 — peta + tile + label peta
│   ├── Ground (TileMapLayer / Node2D)   # layer dasar 8px + layer detail
│   └── Labels (Node2D / CanvasLayer)    # label provinsi/kota/puncak/desa
├── Entities (Node2D)               # Builder 3 — entitas + desa + sim
│   ├── EntityLayer (Node2D)        # Node2D per entitas (sprite pendekar/hewan)
│   └── VillageLayer (Node2D)       # rumah + bendera + api unggun
├── Camera2D                        # Builder 4 — SATU kamera kontinu (tanpa mode)
├── HUD (CanvasLayer)               # Builder 4 — pills, toolbar dewa, panel
│   ├── TopBar, BottomDock, InspectPanel, LogPanel, ToolBar
└── Effects (Node2D)                # Builder 4 — petir, ledakan, partikel
```

### 1.2 Autoload

**SATU autoload saja: `Game`** (`scripts/core/game.gd`, Builder 1). Isinya:
state global yang dipakai lintas modul (seed, `year_float`, `paused`,
`speed`, preset aktif `jungwon`, sinyal global — lihat §3), RNG ber-seed,
dan fungsi save/load. **Tanpa autoload lain.** Semua modul lain adalah
node biasa di bawah `Main` dan berkomunikasi lewat sinyal / referensi
node (kontrak §13), bukan lewat singleton tambahan.

### 1.3 Daftar class + path + tanggung jawab

| Class / file | Builder | Tanggung jawab |
|---|---|---|
| `scripts/core/game.gd` (autoload `Game`) | 1 | Seed + RNG mulberry32, `year_float`, pause/speed, save/load JSON v1, sinyal global. |
| `scripts/core/constants.gd` | 1 | `TW=144, TH=96, CELL=8`, enum Tile 0–6, `TILE_NAMES`, `WORLD_RULES` (§5.1). |
| `project.godot` + `scenes/Main.tscn` + `export_presets.cfg` (update versi) | 1 | ProjectSettings (§11: Nearest, snap, stretch, viewport 720×1280), scene Main, preset Android: package `com.devcoderama.murimworldbox`, version `0.2.0-fase0`, version code 3. |
| `scripts/world/world.gd` (class `World`) | 2 | Grid tile `PackedByteArray` 144×96, `tile_at()`, `world_to_tile()`, redraw/chunk kotor, overlay (jalan/salju/abu/ladang/banjir — Fase 1: hanya struktur datanya; banjir & ladang boleh stub). |
| `scripts/world/world_generator.gd` | 2 | `generate_world(seed)`: fbm + falloff + `carve_jungwon()` (§6). Baca `data/provinces.gd`, jangan hardcode posisi. |
| `scripts/entities/entity.gd` (class `Entity`, `RefCounted` atau `Node2D`) | 3 | Kontrak Entity (§5.3): field persis web + `step()` (makan/gerak/kawin/kultivasi). |
| `scripts/entities/cultivation.gd` | 3 | Qi, realm/stage, `try_breakthrough()`, `terrain_qi_mult()`. Baca `data/realms.gd`. |
| `scripts/entities/village.gd` | 3 | `Village` + `found_village()`, tier, rumah, `update_villages()`, adopsi nama kota (§5.6). |
| `scripts/simulation/simulation.gd` | 3 | `step_world(dt)`: fixed timestep, kalender bulan/tahun, api, `seed_civilization()`, populasi. |
| `scripts/render/sprite_atlas.gd` | 4 | Bake `data/sprites.gd` jadi `ImageTexture` atlas sekali saat start; `get_sprite_rect(nama)`. |
| `scripts/render/world_renderer.gd` | 4 | Gambar ground + entitas + rumah + aura realm + efek; culling area terlihat; LOD jauh/dekat (§11). |
| `scripts/tools/tools.gd` (class `ToolManager`) | 4 | `apply_tool(id, tile, is_drag)`, brush, cooldown diskret, 5 tool Fase 1 (§10). Baca `data/tools.gd`. |
| `scripts/ui/hud.gd` | 4 | Pills HUD, toolbar dewa, dock zoom, panel Inspeksi + Kronik (§12). |
| `scripts/ui/camera_controller.gd` | 4 | Kamera: pinch referensi-sekali, wheel, tombol, drag pan, clamp, recenter (§5). |
| `data/provinces.gd`, `data/sprites.gd`, `data/realms.gd`, `data/tools.gd` | — | **SUDAH DITULIS (agen spesifikasi). Jangan diubah builder tanpa mencatat alasannya di laporan.** |

### 1.4 Kepemilikan file (anti-tabrakan)

- Builder 1: `project.godot`, `scenes/`, `scripts/core/`.
- Builder 2: `scripts/world/` + baca `data/provinces.gd`.
- Builder 3: `scripts/entities/`, `scripts/simulation/` + baca `data/realms.gd`.
- Builder 4: `scripts/render/`, `scripts/tools/`, `scripts/ui/` + baca `data/sprites.gd`, `data/tools.gd`.
- Tidak ada dua builder menulis file yang sama. Integrasi dilakukan di
  `scenes/Main.tscn` oleh Builder 1 setelah modul lain selesai
  (kontrak §13 adalah janji antarmuka — bila signature berubah,
  yang mengubah wajib memberi tahu semua builder).

## §2 — Sinyal antar modul

Semua sinyal didefinisikan di autoload `Game` (satu tempat, mudah dicari):

| Sinyal | Argumen | Dipakai |
|---|---|---|
| `world_generated(seed: int)` | seed | HUD reset, kamera reset, log "Dunia baru". |
| `civilization_seeded()` | — | Log + HUD. |
| `tool_selected(tool_id: String)` | id alat | HUD sorot tombol aktif + deskripsi. |
| `tool_applied(tool_id: String, tile: Vector2i)` | id, tile | Efek visual + log (khusus tool diskret). |
| `entity_inspected(entity: Entity)` | entitas | Panel Inspeksi (Builder 4 membaca field entitas). |
| `tile_inspected(tile: Vector2i)` | tile | Panel Inspeksi (tanah + makhluk sekitar + desa). |
| `village_founded(village: Village)` | desa | Log + HUD (daftar desa). |
| `village_tier_up(village: Village, tier_baru: int)` | desa, tier | Log "kini Kota Pasar/Kota…". |
| `breakthrough(entity: Entity, realm_baru: int, sukses: bool)` | entitas, realm, sukses | Log "⚡ … menembus ke …" (hanya bila sukses; gagal diam — sesuai web). |
| `era_changed(era_baru: String)` | id era | Log + HUD. |
| `year_ticked(tahun: int)` | tahun | HUD kalender + pop history. |
| `game_paused(paused: bool)` | jeda? | HUD tombol ▶/⏸ + label kecepatan. |
| `speed_changed(speed: int)` | 1/2/5 | HUD. |
| `zoom_changed(zoom_web: float)` | zoom skala web 1–7 | HUD persen + chip mode (§12). |

## §3 — Konvensi koordinat & skala

- **Dunia logis:** `TW=144`, `TH=96` tile, `CELL=8` px → **1152×768 unit dunia**.
  Koordinat tile `(x, y)`: `x` = timur, `y` = selatan (utara = y kecil).
  Posisi entitas = koordinat tile float (bukan piksel).
  Posisi piksel dunia = `tile * 8 + 4` (tengah tile).
- **Viewport:** portrait **720×1280**. `ProjectSettings`:
  `window/size/viewport_width=720`, `viewport_height=1280`,
  `window/stretch/mode="canvas_items"`, `aspect="expand"`.
- **Rumus zoom (wajib):** `zoom_fit = min(vp.x/1152, vp.y/768)`.
  Rentang zoom Godot = `zoom_fit .. zoom_fit*7` (setara web 1–7×).
  **Angka contoh 720×1280:** `zoom_fit = min(720/1152, 1280/768) = min(0.625, 1.6667) = 0.625`.
  Rentang Godot: **0.625 – 4.375**. "Zoom web" `z` (1–7, dipakai semua
  ambang di dokumen ini) = `zoom_godot / 0.625`.
  - Pada `zoom_fit` (z=1): area terlihat = 1152 × 2048 unit dunia →
    seluruh lebar peta pas 720 px; tinggi peta 768 unit = 480 px layar,
    **pita kosong 400 px di atas + 400 px di bawah** (2048−768=1280 unit
    × 0.625). Pita ini BUKAN bug: toolbar dewa + HUD menempati pita
    bawah/atas (sama seperti layout web). Jangan "memperbaiki" dengan
    fit-tinggi — itu akan memotong tepi timur-barat peta.
  - Pada zoom maks (z=7, zoom_godot 4.375): area terlihat ≈ 164,6 × 292,6
    unit ≈ **20,6 × 36,6 tile**.
- **Pixel art:** `rendering/textures/default_filters/use_nearest_mipmap_filter`
  dan texture filter **Nearest** pada semua `Texture2D` atlas;
  `rendering/2d/snap/snap_2d_transforms_to_pixel = true`
  (posisi gambar dibulatkan ke piksel dunia — sama seperti web
  `Math.round(dx)` di `drawMurimSprite`). 1 piksel sprite = 1 unit dunia.
- **Y-sort:** entitas + rumah diurutkan per baris (y) seperti web
  (makhluk di belakang pohon tertutup kanopi — Fase 1: y-sort entitas
  vs rumah saja; pohon Fase 2).

## §4 — Perilaku kamera (persis web, tanpa mode/ambang)

SATU kamera kontinu. **Tidak ada mode kamera, tidak ada ambang yang
mengubah perilaku input.** (Yang berubah di ambang zoom hanyalah
*tampilan*: label & LOD — §9/§11. Jangan membuat "mode blok" sebagai
mode input terpisah; web memakai `isDetailZoom()` hanya untuk render.)

- **State:** `cam_center: Vector2` (titik tengah dunia, px) + `zoom: float`
  (skala Godot). Awal: center `(576, 384)` (tengah dunia), zoom `0.625`.
- **Zoom atomik, tanpa lerp/smoothing.** Setiap perubahan zoom langsung
  `camera.zoom = ...` — tidak ada `lerp`, tidak ada tween, tidak ada
  smoothing. (Web: `camZoom = clamp(...)` langsung.)
- **Pinch referensi-sekali** (`pinchInfo` web): saat jari ke-2 turun,
  simpan SEKALI: `pinch_dist_awal`, `pinch_mid_world` (titik dunia di
  bawah midpoint saat itu), `pinch_zoom_awal`. Selama pinch:
  `zoom = pinch_zoom_awal * (jarak_sekarang / max(20, pinch_dist_awal))`,
  lalu `cam_center = pinch_mid_world - (mid_px - viewport/2) / zoom`
  (titik dunia di bawah midpoint dipertahankan). Jangan re-referensi
  tiap frame. Saat jari < 2: buang `pinchInfo`. Guard jarak minimum 20.
- **Wheel:** `zoom_step(exp(-delta_y * 0.0016), anchor=kursor)`.
  Godot tidak memberi `deltaY` piksel — konversi: **1 notch wheel =
  `delta_y` ∓120** (naik = −120 → faktor `exp(0.192) ≈ 1.212` per notch;
  turun kebalikannya). Anchor = titik dunia di bawah kursor (dipertahankan).
- **Tombol +/−:** faktor **1.45** per ketuk (anchor = tengah layar).
  **Keyboard:** `+`/`=` ×1.3, `-` ×(1/1.3), `0` reset, panah geser
  `40/zoom_web` unit dunia per tekan (web: `40/camZoom` px dunia).
  **Dblclick:** ×1.8 (Shift+dblclick ×(1/1.8)). **Slider zoom:** persen
  100–700 (web), center dipertahankan.
- **`zoom_step(faktor, anchor)`:**
  `zoom_baru = clamp(zoom * faktor, 0.625, 4.375)`;
  bila ada anchor: `center = anchor_world - (anchor_px - viewport/2)/zoom_baru`;
  lalu `clamp_cam()` + recenter-bila-minimum (di bawah).
- **Drag pan 1 jari:** hanya saat mode pan aktif ATAU tombol tengah mouse.
  `center -= delta_layar_px / zoom`. (Bukan saat melukis tool — pointer
  1 jari tanpa pan = melukis.) Saat pan, kursor `grab`.
- **Clamp kamera ke batas dunia** (web `clampCam`, margin `mx=90`, `my=70`
  unit dunia): `half = viewport_px / (2*zoom)`;
  bila `half.x >= 576`: `center.x = 576`, else
  `center.x = clamp(center.x, half.x - 90, 1152 - half.x + 90)`;
  sama untuk y dengan `384` dan margin `70`.
- **Recenter saat zoom minimum:** bila `zoom <= 0.625 * 1.001 = 0.625625`
  → `center = (576, 384)` (web: `camZoom <= 1.001` → tengah).
- **Layar penuh:** tombol ⛶ (Fullscreen API web → di Godot:
  `DisplayServer.window_set_mode(FULLSCREEN)`; fallback: peta tetap
  mengisi layar, kamera memotong dunia — tanpa distorsi).
- **Dunia mulai dalam keadaan JEDA** (`paused = true`); waktu jalan
  hanya sesudah pemain menekan ▶ / kecepatan.

## §5 — Spesifikasi sim

### 5.1 Aturan angka global (`WORLD_RULES`, web `core/rules.ts`)

| Konstanta | Nilai | Keterangan |
|---|---|---|
| `YEAR_SEC` | **60** (GDD; web 12 — §0.1) | 1 tahun game = 60 dtk sim di 1× |
| `SIM_STEP` | 0.05 dtk sim | Fixed timestep |
| `MAX_STEPS_PER_FRAME` | 16 | Sisa akumulator dibuang bila lag (anti-spiral) |
| `SPEED_SCALE` | 0.5 | Pengali kecepatan gerak global |
| `POP_CAP` | 850 | Batas populasi global (spawn ditolak bila penuh) |
| `MONTHS_PER_YEAR` | 12 | |
| `VILLAGE_FOUND_NEIGHBORS` | 5 | Tetangga dewasa sejenis radius 6 (total 6 termasuk pendiri) |
| `VILLAGE_JOIN_RADIUS2` | 120 | Jarak² pengembara gabung desa |
| `VILLAGE_MAX_HOUSES` | 40 | |
| `FIRE_SPREAD_SEC` / `FIRE_SPREAD_CHANCE` / `FIRE_DAMAGE` | 0.35 / 0.06 / 2.4 | Api (lihat §5.5) |
| `FIRE_DURATION_MIN/MAX` | 1.2 / 2.4 dtk sim | |
| `RETALIATE_DAMAGE_MIN/MAX` | 2 / 5 | Balasan korban |
| `REGROW_PER_SEC` | 840 | Percobaan regrowth/dtk sim (tahunan per tile — §5.5) |

Saklar Hukum Dunia Fase 1: semua `WORLD_LAWS` web default **nyala**
kecuali `peacefulWorld=false`, `newRaces=false` (mati — hanya manusia +
hewan), `godBreaksQuota=false`. Fase 1 TIDAK butuh panel Hukum Dunia;
saklar cukup sebagai konstanta (perilaku: `roles=true` tapi role hanya
data — §5.7).

### 5.2 Loop utama (web `main.ts` + `simulation.ts`)

- `requestAnimationFrame` → Godot `_process(delta)`: `dt = min(0.1, delta)`.
  Bila tidak jeda: `sim_acc += dt * speed`; selama `sim_acc >= 0.05`
  dan `steps < 16`: `step_world(0.05)`, `sim_acc -= 0.05`;
  bila `steps == 16`: `sim_acc = 0` (buang sisa).
- `step_world(dt)`: `year_float += dt / YEAR_SEC`; `step_entity()` tiap
  entitas hidup; bersihkan mati (splice); `update_villages()` tiap 1 dtk
  sim; deteksi ganti bulan → `on_month_tick()`; ganti tahun →
  `on_year_tick()`; api tiap 0.35 dtk; efek & partikel; `pop_history`
  1 entri/tahun (maks 60).
- `on_month_tick()`: ganti cuaca, salju musiman, ladang, permukiman
  (ekonomi bulanan), penyakit, diplomasi, bencana, kemampuan role.
  **Fase 1 yang wajib:** cuaca + salju musiman + permukiman/ekonomi.
  Diplomasi/penyakit/bencana/role boleh stub (tetap panggil hook kosong
  supaya Fase 2 tinggal isi).
- `on_year_tick()`: alam tahunan, ekonomi tahunan, kerajaan, role,
  bahasa, agama, budaya, diplomasi, bencana, era.
  **Fase 1 yang wajib:** alam (regrowth) + ekonomi + kerajaan + era.
  Sisanya stub.

### 5.3 Spesies (web `entities/species.ts`)

| Spesies | HP | Speed | Umur | Dewasa | Hamil | Jeda lahir | Kembar | Makan | Bangun desa? | Musuh |
|---|---|---|---|---|---|---|---|---|---|---|
| manusia | 34 | 7.5 | 55–90 th | 14 th | 0.75 th | 1.5 th | 2% | tumbuhan | **ya** | — |
| domba | 14 | 6 | 10–18 th | 2 th | 0.42 th | 0.9 th | 10% | tumbuhan | tidak | — |
| serigala | 34 | 10 | 12–20 th | 2 th | 0.2 th | 1.0 th | 40% (anak 2–4) | daging | tidak | domba |

- Spawn (`spawn_critter`): posisi ±0.4 tile acak; umur awal dewasa muda
  (`adultAge .. adultAge+10`); `max_age` undian rentang umur; lapar 65–100;
  `think` 0–0.4; `repro_cd` 0.2–1 th; jenis kelamin 50/50; sifat 0–2
  (waris 40% — §5.4); nama dari bahasa (manusia saja); `job = takada`;
  manusia: `realm=1, talent=roll_talent(), qi=0`; hewan: `realm=0, talent=0`.
  `POP_CAP` menolak spawn baru. `ever_lived_species` dicatat.
- Tahap usia (`age_stage`): `<2 bayi`, `<adultAge anak`, `>75% max_age tua`,
  sisanya dewasa. Kecepatan usia: bayi/anak ×0.6, tua ×0.75, dewasa ×1.
- Sifat (`TraitId`): kuat, lincah, subur, rakus, bijak, pemberani,
  penakut, tahanpenyakit, saleh. Bayi: waris tiap sifat orang tua 40%
  (maks 2 sifat total); lalu undi jumlah: 35% 0 sifat, 45% 1, 20% 2.

### 5.4 `step_entity` — prioritas perilaku (web `simulation.ts`)

Urutan tiap step (dt = 0.05 dtk sim, `dt_year = dt / 60`):

1. **Penuaan & lapar:** umur `+= dt_year` (bila `aging`); lapar
   `-= dt_year * 9 * (rakus ? 1.25 : 1) * (hamil ? 1.3 : 1)`.
   `atk_cd -= dt`, `think -= dt`, `repro_cd -= dt_year`, `immune_t -= dt_year`.
   Racun: `poison -= dt`, HP `-= dt*2.2`.
2. **Mati:** umur ≥ `max_age` → mati; lapar 0 → HP `-= dt*1.6`;
   HP ≤ 0 → mati; tenggelam di air (bila `drowning`): HP `-= dt*4`;
   tergenang banjir: HP `-= dt*3`.
3. **Makan di tempat:** tumbuhan + tile GRASS/FOREST + lapar < 92 →
   lapar `+= dt*16*graze_mult` (maks 100), HP `+= dt*1.2` (maks max).
   `graze_mult`: 0.45 bila >12 sejenis pemakan tumbuhan di sel yang
   sama, else 1 (dihitung tiap siklus pikir).
4. **Siklus pikir** (tiap 0.25–0.55 dtk sim, undi ulang): prioritas —
   **(a)** bahaya: prajurit dewasa cari `war_target` (Fase 1: skip bila
   tidak ada perang); predator cari mangsa terdekat (serigala utamakan
   domba; radius 9 bila lapar <55 else 5); bila ada mangsa → kejar,
   **batalkan sesi kultivasi**; **(b)** bila sedang berkultivasi → diam;
   **(c)** lapar < 55 → cari tile GRASS/FOREST radius 9;
   **(d)** kultivasi: bila `can_start_cultivation()` dan peluang 1% →
   mulai sesi duduk (§8); **(e)** bila punya desa → 60% jalan ke sekitar
   desa (±5), else acak ±7; **(f)** gelandangan → acak ±8.
   Target di-clamp ke 1..TW−2 / 1..TH−2.
   Warga desa lapar < 55 makan dari lumbung: ambil
   `ceil((55-lapar)/20)` makanan (maks stok), tiap 1 makanan = +20 lapar.
5. **Kultivasi tiap step** (§8): lapar < 30 → batalkan sesi (pikir ulang
   segera); sesi habis → `end_cultivation_session()` → cek terobosan;
   else Qi `+= qi_gain_per_year * dt_year`, update stage, diam.
6. **Berburu/bertarung:** jarak < 1.7 tile ke mangsa → serang bila
   `atk_cd ≤ 0`: `atk_cd = rand(0.5, 0.9)`, damage `rand(4, 9)`;
   korban dewasa bukan penakut membalas `rand(2, 5)` + `prey_ref` balik;
   warga desa sejenis radius 4 (maks 3) ikut membalas penyerang desa.
   Mangsa mati + pemakan daging → lapar +45, HP +4.
7. **Gerak:** kecepatan (§5.5) ke arah target; hindari air (geser
   menyamping; bila buntu → `think = 0`). `wob += dt*7` (animasi goyang).
8. **Reproduksi:** betina dewasa, `preg ≤ 0`, `repro_cd ≤ 0`,
   umur < 60% `max_age`, lapar > 58, populasi < cap, desa tidak kelaparan
   (starve ≥ 3 bulan → berhenti): cari jantan dewasa radius 3 →
   `repro_cd` betina = `gap_years`, jantan = `gap*0.5`; peluang hamil
   `0.6 * era_birth_mult * (subur ? 1.2 : 1)`; hamil `gest_years`.
   Lahir: serigala 2–4 anak, else 1 (kembar peluang `twin_chance`);
   bayi umur 0, lapar 80, desa = desa ibu, nama baru, sifat waris ibu.

### 5.5 Kecepatan, api, regrowth

- **Kecepatan** `speed_for(e) = base_speed * 0.5 * mult`, `mult` =
  medan × musim × cuaca × bencana × usia × (lapar 0 ? 0.6) ×
  (sakit fase 2 ? 0.7) × (lincah ? 1.15), dijepit **0.2–1.8**.
  Medan: GRASS 1.0, SAND 0.85, FOREST 0.75 (serigala 1.0), MOUNT 0.45,
  SNOW 0.65 (serigala 0.90), air 0.35, jalan 1.35.
  Musim dingin ×0.85 (lainnya ×1.0); cuaca bukan cerah ×0.85.
- **Api:** tiap 0.35 dtk sim, tiap tile terbakar: `fire_t` berkurang
  (hujan ×2.2 lebih cepat); makhluk di tile itu HP −2.4; menjalar ke
  4 tetangga mudah terbakar (FOREST/GRASS) peluang
  `0.06 * musim (panas 1.5, dingin 0.4, else 0.7) * cuaca (cerah 1,
  hujan 0.4) * era * (kemarau ? 2 : 1)`; api habis → tile jadi
  GRASS (dari FOREST) / SAND (lainnya) + `ash = 2` tahun.
- **Regrowth alam (tahunan):** peluang per tahun per tile (bukan per
  frame): pasir di samping rumput menghijau, rumput jadi hutan,
  hutan dibatasi 40% daratan; pertumbuhan × musim
  (Semi 1.5, Panas 1.0, Gugur 0.6, Dingin 0.1).

### 5.6 Desa / perguruan & tier

- **Berdiri** (`update_villages`, tiap 1 dtk sim): manusia dewasa tanpa
  desa + ≥5 dewasa sejenis radius 6 → `found_village(e)` (sekali per
  panggilan — `break` sesudah 1 desa baru).
- **Desa baru:** `id` naik; nama dari bahasa pendiri; warna dari
  `VILLAGE_COLORS` (10 warna, giliran):
  `#e9b949 #57b7e8 #ef6461 #5ecb6f #f28bb4 #b79ced #ffb26b #6be0d2 #d7e86b #ff8a5c`;
  3 rumah awal di darat dekat pusat; `expand_cd 0.3`; stok awal
  **makanan 20, kayu 30, batu 0, besi 0, emas 0**; `wallet 0`;
  `kingdom_id -1`, `loyalty 60`, `piety 10`; perekrutan awal radius 12
  (sejenis tanpa desa).
- **Tier** (`TIER_NAME = [Perkemahan, Perguruan, Kota Pasar, Kota,
  Markas Aliansi]`), dihitung bulanan dari rumah: `≥3 → 1`,
  `≥8 → 2`, `≥20 + pasar → 3`, ibu kota kerajaan → 4`. Naik tier:
  tier ≥2 → pasar (`flags.market`, log "🏪 … kini Kota Pasar — pasar
  dibuka"), 70% kuil; tier ≥3 → perpustakaan + tembok + barak;
  tier 4 → istana. Rumah baru: bila ada pembangun + kayu ≥20 +
  populasi > rumah×4−2 + rumah < 40 → 1 rumah (kayu −20), radius <110
  (jarak²) dari pusat desa.
- **Adopsi kota bernama (Jungwon, PENTING):** desa baru dalam jarak²
  ≤144 (12 tile) dari situs `CITY_SITES` yang namanya belum diklaim
  desa lain → **ambil nama + tier situs itu** (situs terdekat yang
  masih bebas; bila terdekat sudah diklaim, jatuh ke situs bebas
  berikutnya). Tier 2 → tambah rumah sampai 8; tier 3 → sampai 20
  (maks 60 percobaan); tier ≥2 → `flags.market = true`.
  Klaim dihitung dari nama desa yang sudah ada — bertahan lewat save/load
  tanpa kolom baru.
- **Kerajaan (aliansi):** desa tier ≥2 tanpa kerajaan → `form_kingdom(v)`:
  nama dari bahasa, penguasa = dewasa tertua desa, pajak 0.10
  (Serakah 0.18, Adil 0.08), sifat pemimpin undi
  (Adil/Serakah/Agresif/Diplomatis/Saleh/Cendekia), ibu kota tier → 4
  + istana, desa sejenis merdeka di sekitar ikut bergabung.
  (Fase 1: kerajaan = data + label ibu kota; perang/diplomasi Fase 2.)
- **Ekonomi (bulanan, ringkas):** desa makan dari stok (warga lapar ambil
  dari lumbung — §5.4); stok makanan 0 → `starve_months++`; ≥3 bulan
  → log kelaparan + sebagian warga migrasi pergi (30% tiap warga, maks 2).
  Kolonisasi: populasi > 90% kapasitas + makanan > pop×2 + pop ≥12 +
  cooldown 5 tahun → dirikan desa baru (Fase 1 boleh stub dengan hook).
  Uang (`wallet`, pajak, mata uang) Fase 1: simpan fieldnya, logika
  pajak/mata uang Fase 2.

### 5.7 Role — Fase 1: data saja

Role web (`roles.ts`, 44 `RoleId`: raja, bangsawan, penasihat, panglima,
prajurit, pemanah, ksatria, berserker, pengawal, penyihir, penyihirAgung,
druid, penyihirHitam, alkemis, pendeta, santo, nabi, inkuistor, pembunuh,
pencuri, matamata, bandit, pahlawan, tiran, pujangga, pandaiBesi,
paladin, …) **tidak di-port perilakunya di Fase 1**. Entity menyimpan
field role (`role=""`, `role_tier=0`, `role_xp=0`, `mana=0`, `mana_max=0`,
`ability_cd={}`, `deeds=[]`, `school=""`, `fx_atk=1`, `fx_def=1`,
`fx_until=0`, `bless_until=0`, `stash=0`, `stash_cur=-1`) dengan nilai
default — supaya save v1 Godot sudah kompatibel dengan Fase 2.
Pengecualian: `form_kingdom` memberi penguasa role penguasa
(`raja` untuk manusia) sebagai label saja.
Yang relevan Fase 1 (nanti): `prajurit` (bertahan saat desa diserang),
`pendeta` (berkah), `pandaiBesi`/`pembangun` (rumah). Pekerjaan
(`JobId`) Fase 1: `takada, petani, penebang, penambang, pembangun,
pedagang, prajurit, pendeta, cendekia` — simpan fieldnya; penetapan
job otomatis Fase 2.

## §6 — Worldgen Jungwon (persis web)

### 6.1 RNG & noise

- RNG logika: **mulberry32** ber-seed (`rng.ts`): `state = (state +
  0x6D2B79F5)|0; t = imul(t ^ (t>>>15), t|1); t ^= t + imul(t ^ (t>>>7),
  t|61); return ((t ^ (t>>>14))>>>0) / 4294967296`.
  `seed_rng(s)`: `seed = s|0; state = seed atau 1`. State RNG disimpan
  di save (§12.4). `Math.random` HANYA untuk visual murni (partikel
  kosmetik, getar layar) — jangan pernah untuk logika.
- Noise: `hash2(x, y)` memakai `seed` (rumus web `utils.ts` — salin
  persis, termasuk konstanta `374761393 / 668265263 / 974634211 /
  1274126177`); `vnoise` = interpolasi smoothstep bilinear;
  `fbm(x, y, oct)` = 5 oktaf elevasi / 4 kelembapan, `amp 0.5, f 2.1`.
  `shade` per tile = `hash2(x*3+11, y*3+7)`.

### 6.2 Base terrain (preset `jungwon`)

`freq=0.035, fallPow=0.7, sea=0.45`. Per tile:
`nx = x/144 - 0.5, ny = y/96 - 0.5; d = sqrt(nx²*1.15 + ny²*1.6)*2;`
`e = fbm(x*0.035, y*0.035, 5) - d²*0.7*0.55 + 0.18;`
`m = fbm(x*0.05+40, y*0.05+40, 4)`.
- `e < sea-0.07 (0.38)` → DEEP; `e < sea (0.45)` → WATER;
  `e < sea+0.025 (0.475)` → SAND; `e > sea+0.34 (0.79)` → MOUNT;
  else: `polar = |ny|*2 > 0.82` dan peluang 75% → SNOW;
  `m > 0.52` → FOREST; else GRASS.
- Perapian pantai: 1 pass — GRASS/FOREST yang bersebelahan (4-arah)
  dengan air → 45% jadi SAND.
- Reset state dunia baru: entitas/desa/efek/partikel kosong,
  `year_float = 1`, `pop_history` kosong, era `harapan` 40 tahun,
  cuaca `cerah`.

### 6.3 `carve_jungwon()` — urutan WAJIB: sungai → danau → puncak → salju

1. **Sungai** (`carve_river`, data `RIVERS`): tiap x 0..143,
   `cy = round(base_y + 4*sin(x*0.09 + phase))`, 2 baris (`dy 0..1`).
   Hanya ukir GRASS/FOREST/SAND → WATER; MOUNT/SNOW dilewati (sungai
   boleh terputus sejenak di gunung); DEEP/WATER dibiarkan. Semua tile
   alur dicatat di `guarded_water` (set).
2. **Danau** (`carve_lake`, data `LAKES`): elips
   `(dx/rx)² + (dy/ry)² ≤ 1` → WATER; masuk `guarded_water`.
3. **Puncak suci** (`carve_sacred_peak`, data `SACRED_PEAKS`): per puncak —
   **(a)** timbun darat dulu: cakram radius `peakR+6`; tile WATER/DEEP
   → GRASS/FOREST (`hash2(x,y) > 0.6` → FOREST, else GRASS); tile
   darat tidak diubah; tile `guarded_water` (sungai/danau) **tidak
   ditimbun**; **(b)** inti SNOW radius `peakR*0.5`, cincin MOUNT
   sampai `peakR` (inti boleh memutus sungai sejenak).
   Urutan ini yang memperbaiki bug "Gunung Suci mengambang di laut".
4. **Salju utara:** `y < 13`, GRASS/FOREST → SNOW peluang 0.85.

## §7 — Waktu: tahun, musim, era, cuaca

- **Tahun:** `year_float` mulai **1**. Tahun tampil = `floor(year_float)`.
  Bulan absolut = `floor((year_float-1)*12)`; bulan dalam tahun =
  `bulan % 12 + 1`.
- **Musim** (3 bulan each): bln 1–3 Semi, 4–6 Panas, 7–9 Gugur, 10–12
  Dingin. Pertumbuhan: Semi 1.5, Panas 1.0, Gugur 0.6, Dingin 0.1.
  Kecepatan: Dingin 0.85, lainnya 1.0.
- **Cuaca** (ganti tiap bulan): peluang hujan Semi/Gugur 0.35, Dingin
  0.2, Panas 0.12; dari hujan: 25% jadi badai. Kecepatan bukan-cerah
  ×0.85; api padam ×0.4 (hujan).
- **Era:** 10 era (`harapan, matahari, gelap, airmata, bulan, kekacauan,
  keajaiban, es, abu, keputusasaan`), nama tampil: Harapan, Matahari,
  Gelap, Air Mata, Bulan, Kekacauan, Keajaiban, Es, Abu, Keputusasaan.
  Awal `harapan`, sisa 40 tahun; ganti era → undi era lain (tidak boleh
  sama; `keputusasaan` selalu diikuti `harapan`). Pengali era:
  lahir Harapan ×1.1 / Abu ×0.8; api Matahari ×2 / Air Mata ×0.3;
  regrowth Matahari ×0.3; panen Keajaiban ×1.2 / Es ×0.5 /
  Keputusasaan ×0.4; penyakit Abu ×1.5; loyalitas Keputusasaan −10;
  opini Kekacauan −20. Tool `Pilih Era` (Fase 2) memajukan paksa.

## §8 — Kultivasi (data: `data/realms.gd`)

- **8 realm** (indeks 0 = realm 1): Pemurnian Tubuh, Pengumpulan Qi,
  Alam Fana (Houtian), Alam Langit (Xiantian), Master (Gosu),
  Grandmaster, Transenden, Dewa Bela Diri.
  Sub-level: Awal / Menengah / Akhir / Puncak (dari progres Qi dalam
  realm: 0–25% / 25–50% / 50–75% / 75%+). Tampil:
  mis. "Pengumpulan Qi Menengah", "Kultivasi: Pemurnian Tubuh Awal ·
  Bakat ★★☆☆☆ · Qi 0/100 (menuju Pengumpulan Qi)".
- **Ambang Qi kumulatif:** `[0, 100, 500, 2000, 8000, 20000, 50000,
  150000]`; ambang per-realm (selisih): `100, 400, 1500, 6000, 12000,
  30000, 100000`. `qi` entitas = progres DALAM realm saat ini.
- **Umur maks per realm:** `[80, 100, 120, 180, 250, 350, 500, abadi]`.
  Naik realm → `max_age` diperpanjang bila lebih besar.
- **Bakat:** undi `roll_talent()`: r<0.001 → 5, r<0.021 → 4, else 1–3
  merata. Tampil bintang: `talent_stars(3) = "★★★☆☆"`.
- **Laju Qi:** `qi_gain_per_year = 4 * (0.5 + talent*0.5) * mult_medan`
  (bakat 1 → ×1.0, 3 → ×2.0, 5 → ×3.0). `mult_medan`: MOUNT/SNOW 1.5,
  FOREST 1.1, lain 1.0; ada air radius 2 tile → ×1.2 lagi.
  Contoh: bakat 3 di rumput = 8/thn; bakat 5 di gunung dekat air = 21.6/thn.
  **Berkah Qi (GDD):** pengali ×3 selama 1 tahun game (`bless_until`).
- **Sesi duduk:** syarat mulai — manusia dewasa, `realm ≥ 1`, punya desa,
  lapar ≥ 30, tidak bertarung/lari, tidak sakit, tidak hamil, belum
  duduk. Peluang mulai **1% per siklus pikir**. Durasi **0.5–2 tahun
  game** (undi). Selama sesi: diam di tempat, Qi bertambah tiap step.
  Batal: lapar < 30 (tanpa penalti Qi) atau ada bahaya.
- **Terobosan** (saat sesi habis, bila Qi cukup): peluang
  `clamp(0.40 + talent*0.10 - 0.05*max(0, target-2), 0.10, 0.95)`.
  Sukses: `qi -= ambang` (surplus terbawa), `realm += 1`, update stage,
  log "⚡ <nama> menembus ke <b>Realm</b>!".
  **Gagal (Fase 1): Qi dipotong setengah (`floor(qi/2)`) — TANPA kematian.**
  (GDD: gagal Kesengsaraan Langit realm 4+ = mati — itu Fase 2.)
  Realm 8 unik: **maks 1 Dewa Bela Diri per dunia** — terobosan ke-8
  ditolak bila sudah ada entitas realm 8 lain (tanpa penalti).
- **Aura:** realm 1 tanpa aura; 2 putih tipis `#dfe9ff`; 3 biru `#57b7e8`;
  4 emas `#e9b949`; 5 ungu `#b07fe8`; 6 merah/emas `#ff5a3d`; 7 pelangi
  `#ff9ff3`; 8 putih-emas `#fff3b0`. Digambar sebagai cincin/glow di
  sekeliling sprite (web: cincin radius `max(2.7, 4.3/zoom_web)`).

## §9 — Aturan label peta (web `render/renderer.ts`)

Semua ambang dalam **zoom web z** (1–7); konversi Godot: `z =
zoom_godot / 0.625`. Skala font label: `label_scale = z^0.55`;
ukuran font tampil = ukuran dasar / `label_scale` (font mengecil
relatif saat zoom — teks dunia nyaris konstan di layar).

| Label | Aturan tampil |
|---|---|
| Provinsi | **Hanya Jungwon & z < 2** (Godot zoom < 1.25). Prioritas TERTINGGI. Teks kapital berjarak (`spacedCaps`: "HENAN" → "H E N A N"), font 17/`label_scale`, warna `#f5ead0`, halo gelap 3.5/`label_scale`. + tint wilayah: radial gradient warna provinsi alpha 0.08 → 0, radius `r*8` px, **hanya z < 1.6**. |
| Puncak suci | Wuyue: selalu (semua zoom). Non-Wuyue: **z ≥ 1.6** (Godot ≥ 1.0). Teks "⛰️ Nama", font 9/`label_scale`, `#e8e8e8`, halo 1.5. Bila menabrak label lain, coba offset vertikal [−14, 0, +14]/`label_scale` (atas/tengah/bawah); bila semua menabrak, tetap gambar di tengah. |
| Permukiman tier ≥ 2 (kota) | **Selalu** (semua zoom). Pill gelap `rgba(10,16,12,.72)` + teks putih; tier 4: font 13, emas `#ffd76a`, border emas, emoji ⭐; tier 3: font 12, `#ffe9a8`, 🏙️; tier 2: font 11, 🏪. |
| Desa tier 0–1 | **Hanya z ≥ 1.6** (Godot ≥ 1.0). Pill biasa font 10, 🏘️. |
| Anti-tabrakan | Urutan gambar: provinsi → puncak → kota → desa. Label desa tier 0–1 **dilewati** bila rect-nya (AABB, koordinat dunia) menabrak label yang sudah digambar frame ini. Kota/puncak/provinsi tidak pernah dilewati. Reruntuhan: redup (alpha 0.55, abu-abu, tanpa emoji). |
| Wilayah desa | Lingkaran radius 46 px dunia, isi warna desa alpha 0.10, garis putus-putus alpha 0.55 (selalu digambar, semua zoom). |

## §10 — Tool Fase 1 + format data tool

### 10.1 Lima tool Fase 1 (detail efek — web `tools.ts` `applyTool`)

| Tool | Ikon | Kategori | Cooldown | Efek persis |
|---|---|---|---|---|
| **Manusia** | 🧑 | life | 260 ms | Klik (bukan drag-terusan; drag dibatasi 260 ms): spawn `3 + brush*2` manusia di darat sekitar titik (brush default 1 → **5**). Tiap spawn di tile darat acak radius brush. Hanya bila tile klik darat. |
| **Pendekar Berbakat** | 🧘 | life | 260 ms | 1 manusia di titik klik (darat): `talent` 4 atau 5 (50/50), `realm=1`, `qi=0`. Log "🧘 Pendekar Berbakat lahir — bakat N bintang!". |
| **Hujan** | 🌧️ | power | 0 (kuas) | Per tile brush: padamkan api; SAND → GRASS 40%; GRASS → FOREST 10%. Partikel hujan 25%. |
| **Kesengsaraan Langit** | ⚡ | power | 200 ms | Petir ke titik: bunuh (damage 999) radius **1.6** tile; tile mudah terbakar → api 1.4–2.4 dtk; FOREST → GRASS. Efek garis petir zigzag 6 segmen dari atas layar, 0.28 dtk. |
| **Berkah Qi** | ✨ | power | 0 (kuas) | Per tile brush: padamkan api; SAND → GRASS; GRASS → FOREST 25%. Entitas radius `brush+2`: HP penuh, lapar 100, racun 0, sembuh penyakit; **+ Qi ×3 selama 1 tahun game** (GDD §0.4). Partikel emas 10. |

- **Brush:** `brushR` default 1; `for_brush` = semua tile jarak² ≤
  `brushR² + brushR`. Alat diskret (ada cooldown) diabaikan bila
  drag dan jarak waktu sejak klik terakhir < cooldown.
- **Alat kuas terrain** (Fase 2, sudah ada datanya): Daratan/Laut/
  Pasir/Hutan/Gunung/Salju mengubah tile dalam brush; Laut juga damage 2
  radius brush; Gunung/Salju hanya di darat; Hutan hanya GRASS/SAND.
- **Inspect** (`fase1=false` di data, TAPI panel Inspeksi adalah
  lingkup Fase 1 — §12.2): Builder 4 **boleh mengaktifkan Inspect sejak
  Fase 1** tanpa menunggu persetujuan; tandanya hanya belum dihitung
  sebagai "tool Fase 1" dalam daftar 5 di atas.

### 10.2 Format data (sudah di `data/tools.gd`)

`TOOLS: Array[Dictionary]` — tiap entri: `id, nama, ikon, kategori
(terrain|life|power), cost (int, 0 = gratis di web), cooldown_ms,
deskripsi, fase1 (bool)`. Menambah alat = tambah 1 dict; TIDAK ada
kode yang switch-case daftar id di luar `ToolManager.apply_tool`
(web memakai `switch(currentTool)` — di Godot, ganti dengan
`match`/dispatch berbasis `id` + efek terdaftar, supaya alat baru
tidak menyentuh HUD). `FASE1_TOOL_IDS = [manusia, pendekar, rain,
lightning, bless]`. 22 alat lain (`domba, serigala, fire, meteor,
bomb, plague, gempa, tornado, banjir, benih, ilham, wahyu, damaikan,
adu, era` + 6 terrain) tetap di data dengan `fase1=false` — HUD Fase 1
menyembunyikan/menonaktifkan mereka; jangan hapus dari data.

## §11 — Render

- **Layer dasar tanah:** 1 rect 8×8 px per tile, warna dari
  `TILE_COLORS[tile][shade]` (`shade = hash2(x*3+11, y*3+7)`, pilih
  nuansa 0–2). Detail per tile (web `drawTile`): FOREST segitiga gelap,
  MOUNT puncak salju + bayangan, WATER kilau bila `shade > 0.72`,
  GRASS rumput bila `shade > 0.8`, SNOW bila `shade > 0.75`, api =
  overlay gelap. Overlay: banjir (biru 0.72), abu (0.35), ladang,
  jalan, salju musiman (0.55).
- **Layer detail (sprite 16×16):** tampil penuh saat **z ≥ 2**
  (Godot ≥ 1.25; web LOD 2 / `isDetailZoom()`); di bawah itu layer
  dasar saja + titik entitas. Sprite tile dari `TILE_SPRITES`
  (air 2 frame bergantian); sprite pendekar dari `PENDEKAR_GRID` ×
  palet sekte (crop 14×14, baris/kolom 1..14 — kaki di baris bawah sel);
  rumah dari `HOUSE_GRIDS` (15×14, varian dari hash posisi rumah,
  jangkar tengah-bawah tile, bendera warna desa di rumah terdekat
  pusat desa).
- **Entitas jauh (z < 2):** titik warna spesies ukuran layar konstan
  (web `drawEntityDot`); z 2–3.5: sprite sederhana; z ≥ 3.5: sprite +
  objek dinamis (y-sort per baris). Hewan (domba/serigala) Fase 1 boleh
  memakai titik/sprite pendekar yang diwarnai ulang? **Tidak** —
  hewan memakai sprite titik + ikon emoji di Inspeksi; sprite hewan
  khusus Fase 2 (tidak ada grid hewan di web Murim — web memakai
  sprite generik `sprites.ts` yang bukan Murim; jangan port sprite
  generik itu tanpa persetujuan).
- **Atlas:** bake SEKALI saat start ke satu `ImageTexture`
  (pendekar 0–4 + 7 tile sprite = 12 sel 16×16; rumah 3 sel 15×14
  terpisah karena ukuran beda). `TextureFilter = Nearest`.
- **Culling:** hanya gambar tile/entitas/rumah/label dalam area
  terlihat + margin 2 tile (web `visibleRange` + margin `CELL*2`).
- **Efek:** petir (garis zigzag, 0.28 dtk), ledakan (lingkaran membesar
  0.55 dtk + 26 partikel), partikel (gravitasi +6/dtk²), getar layar
  1 dtk (meteor/bom). Partikel kosmetik boleh `randf()` (bukan RNG seed).

## §12 — HUD, Inspeksi, seedCivilization, save

### 12.1 HUD pills (web `ui/stats.ts` + `ui.ts`)

- **Pill tahun:** `Tahun {floor} · Bln {1–12} · {Musim} · Era {NamaEra}`.
- **Pill populasi:** jumlah entitas + rincian per spesies
  (ikon + nama + jumlah). **Pill desa:** jumlah desa + daftar desa
  (nama · tier · populasi · rumah).
- **Pill kecepatan:** `⏸️ Jeda` / `Jalan 1×/2×/5×`. **Pill zoom:**
  persen + label (`Peta` z<1.6 / `Dekat` 1.6–2 / `Blok ⛏️` z≥2 —
  label saja, bukan mode). **Seed tampil** di HUD.
- **Kronik (log):** simpan 200 entri `{tahun, html, kategori}`,
  tampil 12 terbaru, filter kategori (semua/umum/desa/penyakit/
  bencana/budaya/agama/perang/era). Entri log web yang wajib ada:
  dunia baru, Lahirkan Peradaban, desa didirikan, naik tier,
  terobosan realm, Pendekar Berbakat lahir, Racun menyebar,
  ganti era, musnah massal.
- **Tombol:** ▶ Lanjut / ⏸️ Jeda (Spasi juga), kecepatan 1×/2×/5×,
  🏛️ Lahirkan Peradaban, Dunia Baru (preset jungwon, seed acak),
  seed manual (angka + tombol), Simpan (file), Muat (file),
  Simpan Cepat / Muat Cepat (memori sesi), 📸 Simpan Gambar,
  🧹 Musnahkan Semua, zoom +/−/reset, ⛶ Layar Penuh.
- **Dunia baru & Lahirkan Peradaban selalu mulai dalam keadaan JEDA.**

### 12.2 Panel Inspeksi (isi yang ditampilkan — web `ui.ts` `inspect()`)

Klik dengan tool Inspect (atau klik biasa bila tool Inspect aktif):
- Koordinat tile + nama tanah (+ "SEDANG TERBAKAR!" / "TERGENANG BANJIR").
- Makhluk radius 2 tile: hitung per spesies + individu terdekat:
  nama, spesies, jenis kelamin, usia + tahap, HP, lapar, sifat,
  pekerjaan, role (bila ada), bahasa, iman, sakit, hamil, dan —
  **bila manusia: Kultivasi** (nama realm + stage warna aura,
  bakat ★, Qi `x / butuh (menuju RealmBerikut)` atau "— Dewa Bela
  Diri", dan bila sedang duduk: "🧘 Berkultivasi (sisa N.N thn)").
- Desa terdekat (jarak² < 120): nama + tier + spesies + populasi +
  tahun berdiri + stok (🍞🪵🪨⛏️emas) + kerajaan & loyalitas (bila ada);
  bila tidak ada: "Bukan wilayah desa mana pun."

### 12.3 `seed_civilization()` — Lahirkan Peradaban (web `ui.ts`)

- **Dunia baru TIDAK pernah terisi otomatis.** Hanya dari tombol.
- Jungwon: tiap `CITY_SITES` (14): cari darat dekat situs
  (`find_land_near`, radius membesar 2..26, medan GRASS/FOREST;
  gagal → situs dilewati diam-diam) → `spawn_cluster(manusia, 12,
  medan GRASS/FOREST/SAND)` → `found_village(anchor, no_recruit=true)`
  → tetapkan SEMUA manusia klaster ke desa baru itu
  (`no_recruit` mencegah situs berdekatan saling mencuri warga).
  Verifikasi web (seed 12345): 14/14 situs teradopsi, 40 desa, pop 848,
  tahun 26 — patokan kasar, bukan janji (RNG Godot boleh beda hasil
  tapi pola harus sama: semua situs teradopsi bila darat tersedia).
- Lalu: `place(domba, 24)`, `place(serigala, 7)` — klaster acak di
  GRASS/FOREST (jarak antar-klaster ≥ ~19.5 tile bila memungkinkan;
  cadangan: abaikan jarak, yang penting lahir di medan aman).
- Log: "🏛️ Dewa menurunkan peradaban awal: manusia lahir di
  kota-kota Jungwon — Luoyang, Chang'an, Chengdu, Wuhan, dan
  kawan-kawan — ditemani domba dan serigala liar!"

### 12.4 Skema save JSON v1 Godot 2D (baru — BUKAN save v5 web)

Satu file JSON, `version: 1`. Field persis (tipe di kurung):

```json
{
  "version": 1,
  "seed": 12345,
  "rng_state": 987654321,
  "year_float": 26.5,
  "preset": "jungwon",
  "tiles": [0, 1, 3, 3, ...],
  "shade": [0.12, 0.87, ...],
  "entities": [
    {"sp": "manusia", "x": 68.2, "y": 38.1, "tx": 68.0, "ty": 38.0,
     "hp": 34.0, "max_hp": 34.0, "age": 22.5, "max_age": 80.0,
     "hunger": 88.0, "think": 0.2, "atk_cd": 0.0, "repro_cd": 0.0,
     "poison": 0.0, "village": 3, "sex": 1, "preg": 0.0,
     "traits": ["kuat"], "name": "Arga", "clan_id": -1, "job": "takada",
     "sick_id": 0, "role": "", "role_tier": 0, "role_xp": 0,
     "qi": 42.0, "realm": 1, "realm_stage": 1, "cultivate_until": 0.0,
     "talent": 3, "bless_until": 0.0, "prey_idx": -1}
  ],
  "villages": [
    {"id": 3, "name": "Luoyang", "sp": "manusia", "x": 68.0, "y": 38.0,
     "color": "#e9b949", "tier": 3, "founded_year": 1,
     "houses": [{"x": 67, "y": 37}], "stock": {"food": 20, "wood": 30, "stone": 0, "iron": 0, "gold": 0},
     "wallet": 0, "kingdom_id": -1, "loyalty": 60, "piety": 10,
     "flags": {"market": true, "temple": false, "library": false, "walls": false, "barracks": false, "palace": false},
     "ruin": false}
  ],
  "kingdoms": [{"id": 1, "name": "…", "capital_id": 3, "ruler_name": "…", "tax_rate": 0.10, "founded_year": 5}],
  "era": {"now": "harapan", "years_left": 40},
  "weather": "cerah",
  "pop_history": [{"year": 1, "pop": 168}],
  "next_ids": {"kingdom": 2, "clan": 1, "village": 41}
}
```

- `tiles`: 144×96 = 13.824 int (0–6). `shade`: 13.824 float.
  Layer overlay (road/snow/ash/farm/flood/ore/fire) Fase 1: simpan
  hanya bila sudah diimplementasikan; bila belum, kosongkan array
  (`[]`) dan tulis `"layers": {}` — JANGAN mengarang field.
- `prey_idx`: indeks entitas mangsa di array `entities` (−1 = tidak ada).
- Muat: tolak bila `version != 1` atau `tiles.size() != 13824` atau
  `entities` bukan array. Sesudah muat: `paused = true`, kamera reset,
  `rng_state` dipulihkan (dunia lanjut identik).
- Nama/teks dari file save di-escape sebelum tampil di UI (XSS —
  web `sanitizeSaveStrings`: `&<>"'` di-escape). Godot: jangan pakai
  `BBCode` mentah dari save; tampilkan sebagai teks biasa.
- Jalur simpan: ekspor file JSON (`FileDialog` / `user://save.json`)
  + slot cepat memori sesi. **Tidak ada autosave** (keputusan web).

## §13 — Kontrak antar-builder (nama + signature persis)

Nama memakai snake_case GDScript. Bila builder butuh mengubah
signature, umumkan dulu (§1.4).

```gdscript
# --- World (Builder 2) ---
func tile_at(x: int, y: int) -> int            # di luar peta -> TILE_WATER (1)
func is_water_tile(t: int) -> bool             # t == 0 atau 1
func is_land_tile(t: int) -> bool              # t >= 2
func world_to_tile(world_pos: Vector2) -> Vector2i   # floor(pos / 8)
func tile_to_world(tile: Vector2i) -> Vector2  # tile * 8 + Vector2(4, 4)
func set_tile(x: int, y: int, t: int) -> void  # + tandai chunk kotor
func find_land_near(cx: int, cy: int, prefs: Array) -> Vector2i  # -1,-1 bila gagal
func generate_world(seed: int) -> void
func province_at(x: int, y: int) -> Dictionary  # {} bila di luar semua provinsi
func nearest_city_site(x: int, y: int, max_dist: float) -> Dictionary

# --- Game autoload (Builder 1) ---
func rng_next() -> float        # mulberry32, [0,1)
func rng_chance(p: float) -> bool
func rng_range(a: float, b: float) -> float
func rng_int(a: int, b: int) -> int
func spawn_human(pos: Vector2, talent_override: int = -1) -> Entity
func spawn_critter(sp: String, tx: int, ty: int, age: float = -1.0) -> Entity
func village_by_id(id: int) -> Village
func entity_count() -> int

# --- Cultivation (Builder 3) ---
func qi_needed_for_next_realm(realm: int) -> float   # INF bila realm <1 atau >=8
func qi_gain_per_year(e: Entity) -> float
func terrain_qi_mult(e: Entity) -> float
func update_realm_stage(e: Entity) -> void
func can_start_cultivation(e: Entity) -> bool
func start_cultivation(e: Entity) -> void
func cancel_cultivation(e: Entity) -> void
func try_breakthrough(e: Entity) -> bool
func realm_display_name(e: Entity) -> String
func talent_stars(talent: int) -> String

# --- Village / Simulation (Builder 3) ---
func found_village(anchor: Entity, no_recruit: bool = false) -> Village
func village_pop(v: Village) -> int
func update_villages(dt: float) -> void
func step_world(dt: float) -> void
func seed_civilization(announce: bool = true) -> void
func current_season() -> String   # semi/panas/gugur/dingin
func month_index() -> int

# --- Tools (Builder 4) ---
func select_tool(id: String) -> void
func apply_tool(tile: Vector2i, is_drag: bool) -> void
func tool_def(id: String) -> Dictionary   # dari MurimTools.TOOLS
func set_brush(r: int) -> void

# --- Camera (Builder 4) ---
func set_zoom(z: float) -> void            # z = zoom Godot (0.625..4.375)
func zoom_step(factor: float, anchor_px: Vector2 = Vector2.INF) -> void
func reset_zoom() -> void
func web_zoom() -> float                    # zoom_godot / 0.625 (1..7)
func screen_to_world(screen_px: Vector2) -> Vector2
func world_to_screen(world_px: Vector2) -> Vector2

# --- Render (Builder 4) ---
func bake_atlas() -> void
func sprite_rect(sprite_name: String) -> Rect2
func sect_variant_of(e: Entity) -> int     # hash nama+warna desa % 5
```

## §14 — Hal ambigu yang builder harus tahu (tanya parent bila mentok)

1. **Hasil RNG tidak akan sama persis dengan web** meski mulberry32 sama:
   urutan pemanggilan RNG Godot vs web berbeda (Godot punya struktur
   loop sendiri). Yang wajib sama: **seed sama → dunia & peta sama**
   (hash2 + fbm deterministik dari seed), bukan urutan kejadian sim.
2. **Tahun 60 dtk (GDD) vs 12 dtk (web)** — §0.1. Bila playtest terasa
   lambat, JANGAN diam-diam mengembalikan 12; tanya parent.
3. **Zoom minimum & pita kosong 400 px** — §3. Bila parent mau peta
   memenuhi tinggi layar portrait, itu keputusan desain baru (fit-lebar
   vs fit-tinggi), bukan bug.
4. **Berkah Qi ×3** — §0.4: implementasi `bless_until` belum ada di web;
   bila ragu, terapkan sebagai pengali di `qi_gain_per_year`.
5. **Sprite hewan** — §11: tidak ada grid hewan Murim di web; Fase 1
   memakai titik warna + nama. Bila builder mau menggambar domba/
   serigala pixel, itu pekerjaan desain baru (tanya parent).
6. **Pohon/batu prosedural web** — tidak di-port gridnya; render
   Fase 1 boleh memakai segitiga/rect sederhana seperti `drawTile`
   web (pohon = segitiga hijau gelap, gunung = segitiga salju).
7. **Perang/diplomasi/penyakit/bahasa/agama/budaya/mata uang** — ada
   datanya di web, tapi perilaku Fase 1 = stub/hook saja. Jangan
   membangun sistem itu diam-diam di Fase 1.
8. **`export_presets.cfg` warisan 3D** (versi 0.1.9-fase0, vc2) —
   Builder 1 wajib memperbarui ke 0.2.0-fase0 vc3 + memastikan preset
   Android tetap `com.devcoderama.murimworldbox`.
9. **Auto-seed dunia baru: TIDAK.** Dunia mulai kosong; pemain tekan
   "Lahirkan Peradaban". (Pertanyaan terbuka ke Rams dari web — belum
   dijawab; jangan ubah tanpa jawaban.)
10. **Sungai di tepi laut:** `carve_river` tidak mengukir DEEP/WATER —
    sungai berhenti di pantai; itu perilaku web, bukan bug.

## §15 — Verifikasi (definisi selesai Fase 1)

- `godot --headless --path <proyek> --check-only --script <file>`
  0 error untuk semua `.gd` (data sudah lolos — §16).
- Dunia seed 12345: semua 14 situs kota teradopsi saat "Lahirkan
  Peradaban" (atau tercatat mana yang gagal + alasannya: tidak ada
  darat dekat situs); populasi awal ≈ 14×12 + 24 + 7 = 199
  (toleransi ±20 karena `find_land_near` boleh gagal di 1–2 situs).
- 60 dtk di 1× = 1 tahun game (ukur dengan jam).
- Pinch 2 jari di HP: zoom mengikuti rasio jarak, titik di bawah
  midpoint tidak bergeser; lepas ke zoom minimum → recenter tengah.
- Terobosan: entitas bakat 5 di gunung dekat air mencapai realm 2
  dalam satu masa hidup tanpa campur tangan dewa (uji dipercepat
  boleh memakai kecepatan 5× + tool Pendekar).
- Save → muat → lanjut: populasi + tahun + desa sama; `rng_state`
  pulih (dunia tidak "mengulang" kejadian).
- Visual: Playwright/screenshot tidak berlaku di Godot — verifikasi
  visual = **tes HP Rams** (APK debug), seperti kesepakatan proyek 3D.

## §16 — Catatan verifikasi agen spesifikasi

- 4 file data ditulis 2026-12-02 dan **lolos**
  `~/workspace/tools/godot/Godot_v4.4-stable_linux.x86_64 --headless
  --path /tmp/murim-check --check-only --script data/<file>.gd`
  (Godot 4.4 stable; proyek sementara di `/tmp` karena `project.godot`
  belum ada di `~/workspace/murim-godot2d/` — Builder 1 membuatnya;
  check-only ulang di proyek asli sesudah itu).
  Isi terverifikasi: provinsi 15, kota 14, puncak 13, sungai 2,
  danau 2, tool 27 (fase1: 5), tile sprite 7, grid pendekar 16×16,
  grid rumah 14×15 (3 varian).
- File yang ditulis HANYA: `PORT_SPEC.md`, `data/provinces.gd`,
  `data/sprites.gd`, `data/realms.gd`, `data/tools.gd`.
  Tidak ada file lain yang dibuat/diubah; `~/workspace/murim-pixel/`
  dan `~/workspace/murim-worldbox/` tidak disentuh.
