# Fase 0 — Prototype (Minggu 1–2)

**Tujuan:** buktikan game ini bisa jalan di Godot 4 di HP Android — terrain 3D, kamera, NPC jalan.

## Docs yang harus dibaca dulu
- [12-tech-godot.md](../docs/12-tech-godot.md) — engine, struktur project, export Android
- [10-graphics-animation.md](../docs/10-graphics-animation.md) — low-poly, target performa
- [02-world-rules.md](../docs/02-world-rules.md) — peta teknis 128x128 tile
- [01-vision.md](../docs/01-vision.md) — fantasi inti

## Checklist
- [ ] Project Godot 4.4 jalan, `project.godot` kebuka tanpa error
- [ ] Scene utama `scenes/main.tscn` — terrain 3D low-poly + 1 directional light (matahari)
- [ ] Kamera orbit 3D: geser 1 jari, pinch zoom, putar 2 jari
- [ ] Spawn 20 NPC (model low-poly placeholder) jalan-jalan acak + duduk kultivasi (bersila)
- [ ] 1 power dewa: Spawn Manusia (biaya lihat [07-balance-numbers.md](../docs/07-balance-numbers.md))
- [ ] Kontrol waktu: Pause / 1x (UI sementara boleh sederhana)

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
