# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 10. Teknologi — Godot 4

## 10. Teknologi — Godot 4

- **Engine:** Godot 4.4 (stable), GDScript.
- **Renderer:** Mobile (Vulkan Mobile / Compatibility OpenGL) — pilih Compatibility untuk HP lama.
- **Struktur project:**
```
Murim-WorldBox/
  project.godot
  docs/GAME_DESIGN.md
  scenes/
    main.tscn            # scene utama dunia
    npc/pendekar.tscn
    world/terrain.tscn
    ui/hud.tscn
  scripts/
    core/   # GameManager, TimeManager, DivineEnergy
    world/  # WorldGenerator, Terrain, Biome
    npc/    # Pendekar, AI, Cultivation, Combat
    sect/   # Sekte, Diplomacy, War
    powers/ # GodPowers
    ui/     # HUD, Panels
  assets/
    models/ # low-poly .glb dari Blender
    textures/
    audio/
```
- **Simulasi:** tick-based, bukan per-frame untuk semua NPC. NPC update bergiliran (misal 50 NPC per frame) biar enteng.
- **Save/Load:** save dunia ke file JSON/binary Godot, autosave tiap 5 tahun game.
- **Export Android:** Godot Android export preset, target SDK terbaru, APK/AAB.

---

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
