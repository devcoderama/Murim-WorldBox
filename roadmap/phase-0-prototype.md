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
