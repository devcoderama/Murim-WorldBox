# Fase 0 — Prototype (Minggu 1–2)

**Tujuan:** buktikan game ini bisa jalan di Godot 4 di HP Android — terrain 3D, kamera, NPC jalan.

## Docs yang harus dibaca dulu
- [12-tech-godot.md](../docs/12-tech-godot.md) — engine, struktur project, export Android
- [10-graphics-animation.md](../docs/10-graphics-animation.md) — low-poly, target performa
- [02-world-rules.md](../docs/02-world-rules.md) — peta teknis 128x128 tile
- [01-vision.md](../docs/01-vision.md) — fantasi inti

## Checklist
- [ ] Project Godot 4.4 jalan, `project.godot` kebuka tanpa error
- [x] Scene utama `scenes/main.tscn` — terrain 3D low-poly + 1 directional light (matahari)
- [x] Kamera orbit 3D: geser 1 jari, pinch zoom, putar 2 jari (`scripts/core/CameraOrbit.gd`)
- [x] Spawn 20 NPC (model low-poly placeholder) jalan-jalan acak + duduk kultivasi (bersila) — log: `Murim-WorldBox Fase 0 jalan: 20 NPC awal`
- [ ] 1 power dewa: Spawn Manusia (biaya lihat [07-balance-numbers.md](../docs/07-balance-numbers.md))
- [x] Kontrol waktu: Pause / 1x (UI sementara boleh sederhana) — HUD punya Pause / 1x / 2x / 5x

## File yang dibuat / diubah
- `scenes/main.tscn`, `scenes/world/terrain.tscn`, `scenes/npc/pendekar.tscn`
- `scripts/core/GameManager.gd`, `scripts/core/TimeManager.gd`
- `scripts/world/WorldGenerator.gd`
- `scripts/npc/Pendekar.gd`
- `scripts/powers/GodPowers.gd` (baru Spawn Manusia saja)

## Definition of Done
- Project jalan di editor Godot + export Android test (APK jalan di HP RAM 6 GB)
- 20 NPC terlihat jalan & kultivasi, kamera bisa orbit/zoom tanpa lag
- Tidak ada error di console

## Risiko
- Terrain terlalu berat → kurangi resolusi heightmap, pakai LOD
- Kamera touch tidak responsif → test di HP langsung, jangan cuma di editor

## Verifikasi (1 Des 2026)

- Godot 4.4 headless `--import` sukses, exit 0.
- Godot 4.4 headless jalankan `scenes/main.tscn` sukses, exit 0, tanpa script error, log `Murim-WorldBox Fase 0 jalan: 20 NPC awal`.
- Belum dites di HP Android asli — itu langkah selanjutnya sebelum Fase 1.

## Hotfix kamera & visibilitas — 1 Des 2026 (tes HP pertama)
- Laporan dari HP: frame pertama cuma tanah hijau datar + garis-garis tipis, NPC tidak kelihatan.
- Penyebab: `CameraOrbit._update_camera()` cuma memutar kamera, posisinya tetap di permukaan tanah (y=0) — pitch tidak menaikkan kamera.
- Perbaikan: orbit beneran (posisi kamera = target + (0, sin(pitch)*jarak, cos(pitch)*jarak)), pivot nempel ke tinggi terrain, kamera tidak boleh masuk bukit, pitch di-clamp 0.35–1.35 rad, jarak awal 70 m.
- NPC awal dikumpul ±150 m dari tengah (jalan-jalannya tetap ±400 m), jubah warna-warni biar kelihatan dari jauh.
- Bambu: batang lebih tebal (8 m) + tajuk daun kerucut, 60 pohon, 15 di antaranya rumpun dekat tengah.
- HUD: tombol ditempel ke bawah layar (anchor bottom), tombol spawn bisa tap lagi untuk batal.

## Hotfix 2 — Peta Jauh pixel ala WorldBox — 1 Des 2026 (request user)
- Request user: "map nya saat di zoom out buat kayak worldbox di buat pixel, kalo di zoom
  sampe mentok di buat 3d walaupun kualitas nya pixel agar tidak terlalu berat ke hp"
- Implementasi (`scripts/ui/PixelMap.gd`, baru):
  - Zoom out melewati jarak 150 m (GameManager.MAP_DISTANCE_THRESHOLD) = masuk Peta Jauh.
  - Peta 2D 128x128 (1 piksel = 1 tile 10 m), di-sample dari noise yang sama dengan
    terrain 3D, di-scale filter nearest biar chunky; laut biru di sekeliling peta.
  - NPC = titik warna jubah (update 4x/detik), bambu = titik hijau tua, batu = titik abu.
  - Seret buat geser peta, scroll/cubit buat zoom; zoom mentok ke dalam (atau tombol
    "Lihat 3D") = balik ke 3D, jarak kamera di-reset ke 140 m.
  - Di mode peta, mesh terrain & NPC 3D disembunyikan supaya ringan di HP.
- WorldGenerator: `color_for_height()` dipublikasi + `bamboo_positions` / `rock_positions`.
- GameManager: daftar `npcs`, `_process` pantau jarak kamera, `enter/exit_map_mode()`.
- Tes headless otomatis (`/tmp/test_pixelmap.gd`): 20 NPC, tekstur peta 128x128,
  masuk/keluar mode peta + zoom jalan tanpa script error.

## Hotfix 3 — Props & tanah lebih realistis saat zoom — 1 Des 2026 (request user)
- Request user: "tinggal bentuk pohon rumput batu akar air tanah dan lainya agar lebih
  realistis ketika di zoom" (tetap low-poly stylized, sesuai docs/10-graphics-animation.md).
- `scripts/world/WorldGenerator.gd` ditulis ulang bagian `_scatter_props()`:
  - Bambu: batang ramping + tajuk daun bola lonjong (bukan kerucut), 60 pohon,
    15 rumpun dekat tengah + 3 akar terekspos per pohon rumpun.
  - Pinus baru: batang coklat + 2 tajuk kerucut bertingkat, 30 pohon.
  - Semak: bola gepeng hijau gelap, 40 buah. Batu: faceted (7 segmen), skala &
    putaran acak, 3 warna abu/coklat, 25 buah.
  - Rumput: 1 MultiMesh 700 rumpun (murah di HP), bukan node per rumpun.
  - Air: 2 danau — cakram biru transparan di 2 cekungan terendah yang berjauhan.
  - Tanah: `color_noise` kedua → bercak tanah coklat + variasi terang-gelap rumput,
    jadi terrain tidak rata kayak karpet. `color_for_height(y, x, z)`.
- PixelMap ikut update: danau kegambar sebagai lingkaran biru di peta jauh.
- Tes headless: 20 NPC, peta 128x128, water_discs=2, bamboo=52, rocks=25,
  world children=296 node, masuk/keluar mode peta + zoom jalan, tanpa script error.
- Catatan: binari Godot di /tmp hilang pas VM ganti — diunduh ulang ke
  `~/workspace/_android-setup/Godot_v4.4-stable_linux.x86_64` (persisten).

## Hotfix 4 — Zoom peta buka lokasi yang benar + props "hidup" — 1 Des 2026 (request user)
- Laporan user: titik biru (danau) di Peta Jauh pas di-zoom malah buka dataran hijau,
  pohon/rumput/batu kelihatan mati (gelap). Plus minta APK debug ditaruh di GitHub Release.
- Bug utama: `exit_map_mode()` cuma reset jarak kamera, target tetap (0,0,0) — jadi
  kamera 3D selalu balik ke tengah dunia, bukan ke lokasi yang dilihat di peta.
  Fix: `PixelMap.screen_center_world()` — titik dunia di tengah layar peta —
  dipakai sebagai `camera_orbit.target` pas keluar mode peta (juga buat tombol
  "Lihat 3D"). Tes headless: target ikut geser peta (0,0,0 → -600,~,113).
- Props "hidup": `ambient_light_energy` 0.6 → 1.0 (main.tscn); material daun/bambu/
  pinus/semak/rumput dikasih emission tipis (0.35x warna) biar sisi gelap tetap
  kebaca; batang bambu ditebalin; pinus & rumput lebih terang & lebih besar
  (rumpun 0.7 m, tinggi 1.5 m).
- Label hint Peta Jauh dipindah ke bawah-tengah (di atas tombol) biar tidak
  numpuk sama label info Tahun/Penduduk/Energi.
- APK debug mulai v0.1.4 ditaruh di GitHub Release (bukan cuma lampiran chat),
  karena MCP GitHub tidak punya tool create/upload release — rilis dibuat lewat
  browser di github.com (user sudah login di sana).

## Tugas A — Render map konsisten & hidup — 1 Des 2026 (spesifikasi user)
- Investigasi (Langkah 0): akar masalah tiap bug —
  1. Danau di peta vs dataran hijau di 3D: danau cuma cakram melayang di
     basin+0.5 tanpa ukiran terrain (tepi cakram terkubur / tersembunyi),
     dan tidak ada laut di 3D. Peta & 3D baca data berbeda.
  2. Objek hampir hitam: `ambient_light_source = 2` (COLOR) padahal maksudnya
     SKY (3), tanpa `ambient_light_color` eksplisit → sisi gelap cuma dapat
     ambient abu default + tonemap Filmic → nyaris hitam. Emission v0.1.4
     cuma plester.
  3. Terrain datar + strip abu-abu: `get_noise_2d(x*0.02, z*0.02)` dengan
     frequency 0.004 = frekuensi efektif 8e-5 (panjang gelombang ~12,5 km
     vs peta 1,28 km) → terrain hampir bidang miring. Strip = tepi dataran
     jauh tanpa fog/laut.
  4. Zoom ke tengah layar: pinch/wheel zoom di sekitar target kamera,
     tanpa anchor; v0.1.4 cuma pakai tengah layar peta.
  5. Hint numpuk label tahun: hint di atas-tengah, satu garis dengan info.
  6. Objek raksasa di dekat kamera: tidak ada near-fade; min distance 15 m.
- Perbaikan: satu sumber data tile (`get_height_at` / `get_biome_at` /
  `is_water_at` / `tile_color`); danau diukir 4 m; laut SEA_LEVEL -2.5
  + falloff tepi 480–640 m; noise 3 oktaf; warna biome smoothstep;
  ambient SKY 0.85; matahari pitch -50°; fog depth 250–1400 m warna horizon;
  shader air (fresnel + normal bergerak); shader angin daun/rumput;
  visibility-range fade 6 m; scatter per-biome; rumput/alang MultiMesh.
- Tes headless: tinggi min -8.4 / max 18.4 / mean 4.9 (dulu hampir datar),
  air 11.8% area, 2 danau is_water=true + tile biru, tepi peta = laut,
  world children 315, tanpa script error.
- FPS: tidak bisa diukur di VM headless (tanpa GPU); label FPS ditambah di
  HUD kanan atas untuk ukur di HP. Target GDD tetap 60 FPS / 150 NPC.

## Tugas B — Zoom-to-cursor — 1 Des 2026 (spesifikasi user)
- `scripts/core/CameraOrbit.gd` ditulis ulang: zoom punya `target_distance`
  (smoothing ~0.25 detik) + anchor world dari ray-march ke terrain.
  Wheel = kursor, pinch = midpoint 2 jari (pan sambil zoom), double-tap /
  double-click = zoom in 2x ke titik tap (mati saat mode Spawn aktif).
  Tes headless: zoom 140 → 70 m, drift anchor 0.05 m (kriteria < ~10 px).
- Perbaikan sampingan: event mouse hasil emulasi touch diabaikan (dulu drag
  1 jari memutar 2x lipat + pinch ikut memutar); MagnifyGesture diabaikan
  saat pinch aktif (dulu zoom dobel).
- `exit_map_mode(focus)` — keluar Peta Jauh fokus ke titik yang dicubit,
  bukan tengah layar. `target_distance` disinkronkan saat masuk/keluar
  mode peta (kalau tidak, zoom halus menarik jarak balik ke 200 m).

## Tugas C — HUD: hint auto-hide + safe area — 1 Des 2026 (spesifikasi user)
- Hint Peta Jauh: hilang otomatis setelah 5 detik atau setelah gesture
  pertama (fade 0.5 detik), muncul lagi tiap masuk mode peta.
- Label info Tahun/Penduduk/Energi menghormati safe area / notch.
- Label FPS di kanan atas (alat ukur, ditambah di Tugas A).

## Hotfix v0.1.6 — Zoom beneran ke titik cubit — 1 Des 2026 (laporan tes HP v0.1.5)
- Laporan user: pinch di atas danau (lingkaran hijau di screenshot) malah
  buka tengah peta (tanda X), zoom in/out loncat. Akar masalah: (1) touch HP
  diemulasi jadi mouse — jari pertama menggeser peta SELAMA pinch, danau
  geser dari bawah jari; (2) pinch 3D pakai anchor awal gesture + smoothing
  yang ketinggalan jari, koreksi pan vs anchor saling meniadakan.
- Perbaikan (model dari repo Game-WorldBox, js/ui/ui.js — kamera tengah +
  zoom, pinchInfo): referensi tunggal saat gesture mulai, tiap frame
  dihitung ulang tanpa akumulasi; touch langsung (ScreenTouch/ScreenDrag),
  emulasi mouse diabaikan saat jari aktif; reset state sentuh saat pindah
  mode peta <-> 3D; jari asing tidak memutar kamera. Tes headless: pinch
  peta di danau → keluar 3D 1,5 m dari tengah danau; pinch 3D drift 0,17 m.
- Animasi pohon (model Game-WorldBox: batang diam, tajuk goyang): sway
  tajuk bambu 0.04 → 0.18 m, pinus 0.03 → 0.12 m, tajuk lebih bulat.

## Hotfix v0.1.7 — Zoom ke titik cubit, beneran — 1 Des 2026 (laporan tes HP v0.1.6)
- Laporan user: masih sama — cubit danau (lingkaran) malah buka tengah peta (X),
  zoom in loncat. Akar masalah (beda dari v0.1.6 — rumus zoom peta sudah benar):
  (1) DOUBLE-HANDLING input: PixelMap._gui_input tidak pernah
  set_input_as_handled(), jadi event yang sama diteruskan ke
  CameraOrbit._unhandled_input — pinch 3D di background menurunkan distance
  < 150 sehingga GameManager._process memanggil exit_map_mode() TANPA fokus
  (= tengah layar). Pinch 3D cuma butuh renggang ~7% buat nembus 150,
  sementara peta butuh ~66% buat sampai zoom 14 — exit ke tengah selalu menang.
  (2) enter_map_mode() selalu center_map() — titik yang dilihat hilang saat
  zoom-out. (3) Zoom 3D: smoothing 0,25 dtk + koreksi anchor tiap frame =
  feedback loop (ray-march 6 m terkuantisasi + clamp-Y kamera); ray grazing
  yang miss jatuh ke fallback bidang/target = tengah.
- Perbaikan: firewall input dua lapis (set_input_as_handled() di PixelMap +
  CameraOrbit.input_blocked saat map_mode); auto-exit tanpa fokus dihapus —
  keluar peta hanya lewat pinch/wheel mentok (bawa fokus) atau tombol "Lihat 3D";
  enter_map_mode() buka peta di titik target kamera 3D (PixelMap.center_on_world);
  zoom wheel/double-tap 3D ATOMIK ala Game-WorldBox zoomStep (tanpa lerp,
  koreksi anchor sekali); ray-march langkah adaptif 1–6 m + tanpa fallback
  buat anchor (miss = tahan target). Tes: gdparse 3 file lulus; port Python
  rumus peta — center_on_world round-trip 600 kasus + anchor zoom/pinch
  300+300 kasus lulus; skenario danau → keluar 3D di titik danau, bukan tengah.

## Hotfix v0.1.8 — Model pohon rindang ala referensi — 2 Des 2026 (permintaan user)
- Permintaan user: model pohon dibuat seperti 5 gambar referensi (pohon rindang
  broadleaf, bukan bambu lollipop). Model lama = batang pucat 7-9,5 m + 1 bola
  tajuk 3 m — tajuk kecil, batang mendominasi, tidak mirip referensi sama sekali.
- Perbaikan: batang coklat hangat meruncing 3,8-4,8 m (pangkal 0,55 -> ujung
  0,30) + 3 akar terekspos di SEMUA pohon (dulu cuma 15 pohon tengah) + 2 dahan
  miring dari ujung batang ke gumpalan kiri/kanan + tajuk 6 gumpalan (atas
  terang lime, 4 sisi, 1 bawah di sisi acak) — lebar total ~8 m, tinggi total
  ~7,5-9,5 m (sama seperti lama, jadi kamera & near-fade tidak berubah).
  Mesh dipakai bersama semua pohon (1 CylinderMesh batang + 1 dahan +
  1 SphereMesh tajuk + 1 BoxMesh akar). Jumlah pohon 60 -> 50 (node pohon
  ~315 -> ~600; draw call naik tapi frustum culling membatasi yang terlihat,
  POCO F6 sanggup). Titik hijau di Peta Jauh tetap (array bamboo_positions —
  nama lama, isinya posisi pohon).
- Tes: gdparse lulus; tes geometri Python — tajuk kontinu (gumpalan saling
  tumpang tindih), ujung dahan masuk ke dalam gumpalan, pangkal dahan di dalam
  batang; skema 3D terlampir di chat. Bukti visual = tes HP user.

## Hotfix v0.1.9 — Cubit Peta Jauh bisa mentok — 2 Des 2026 (laporan tes HP v0.1.8)
- Laporan user (tes HP v0.1.8): "malah gabisa di zoom mentok disitu" — cubit
  di Peta Jauh tidak pernah sampai keluar ke 3D.
- Akar: peta dibuka di zoom fit-width (~5,6 di HP portrait), keluar ke 3D baru
  saat map_zoom >= MAX_ZOOM 14 — butuh renggang jari 2,5x DALAM SATU gesture
  (referensi pinch diambil sekali saat gesture mulai). Di v0.1.6 exit itu
  gampang karena pinch 3D di background yang mencuri gesture (cuma butuh ~7%
  renggang); v0.1.7 menutup jalur itu (firewall set_input_as_handled), jadi
  exit sekarang HANYA lewat zoom peta 14 yang secara fisik hampir mustahil
  kalau jari mulai lebar.
- Perbaikan (PixelMap.gd saja): (a) MAX_ZOOM 14 -> 10 — satu cubit normal
  (renggang ~1,8x dari 5,6) sudah keluar ke 3D; (b) zoom pinch INKREMENTAL per
  frame (faktor = renggang sekarang / renggang frame lalu, anchor = tile di
  bawah midpoint dipertahankan) — tiap gerakan jari nambah zoom, cubit ulang
  selalu lanjut dari zoom sekarang; (c) exit langsung di frame yang sama saat
  target zoom melewati MAX (wheel juga: map_zoom * factor >= MAX); (d) ketuk
  2x di peta = jalan pintas masuk 3D di titik ketuk.
- Tes: gdparse lulus; simulasi Python lintasan jari — cubit normal 180->360px
  keluar di gesture 1 (lama: mentok di zoom 11,2 tanpa exit), 3x cubit lemah
  300->400px keluar di gesture 3 (lama: mentok 13,27 tanpa exit), cubit keluar
  nurunin zoom ke MIN tanpa exit, anchor tile tetap di bawah midpoint.
  Bukti akhir = tes HP user.
