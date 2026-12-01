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
