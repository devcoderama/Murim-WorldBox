# Murim-WorldBox

**WorldBox, tapi versi Murim 3D.**

Jadi Dewa Murim di Android — spawn sekte, besarkan pendekar dari murid luar sampai Grandmaster, picu perang antar sekte, dan lihat legenda lahir dari sistem, bukan dari skrip.

- **Genre:** God Simulator / Sandbox 3D
- **Tema:** Murim — dunia persilatan Korea (sekte, Qi, kultivasi, ilmu bela diri)
- **Platform:** Android (target RAM 6 GB+)
- **Engine:** Godot 4 — Mobile Renderer
- **Grafis:** 3D Low-Poly Stylized (bukan pixel)

## Desain Game

Baca dulu sebelum coding:

👉 **[docs/GAME_DESIGN.md](docs/GAME_DESIGN.md)**

Isinya: aturan dunia, sistem kultivasi (8 realm), 8 sekte, Kekuatan Dewa, perang sekte, turnamen Murim, roadmap MVP, dan target performa.

## Quick Start (Godot 4)

1. Install **Godot 4.4** (stable)
2. Clone repo ini
3. Buka `project.godot` di Godot
4. Jalankan scene `scenes/main.tscn`

> **Fase 0 selesai (1 Des 2026, diverifikasi headless Godot 4.4):** terrain 3D + kamera orbit + 20 NPC jalan & kultivasi + power Spawn Manusia + HUD + kontrol waktu Pause/1x/2x/5x.
>
> Cara test: buka `project.godot` di Godot 4.4, jalankan `scenes/main.tscn`. Atau headless: `godot --headless --path . res://scenes/main.tscn --quit-after 5`.

## Roadmap

- **Fase 0 — Prototype:** terrain, kamera, spawn NPC
- **Fase 1 — Core Loop:** world gen, lifecycle NPC, realm 1–3
- **Fase 2 — Sekte:** sekte, diplomasi, turnamen
- **Fase 3 — Perang & Cerita:** perang besar, story log, hewan spiritual
- **Fase 4 — Polish & Rilis:** optimasi RAM 6 GB, Play Store

## Struktur Project

```
Murim-WorldBox/
  project.godot
  docs/GAME_DESIGN.md
  scenes/
    main.tscn
    npc/pendekar.tscn
    world/terrain.tscn
    ui/hud.tscn
  scripts/
    core/ world/ npc/ sect/ powers/ ui/
  assets/
    models/ textures/ audio/
```

## Lisensi

Proyek indie — semua aset original / low-poly buatan sendiri.
Sekte dan nama di game ini fiktif, terinspirasi genre Murim secara umum.
