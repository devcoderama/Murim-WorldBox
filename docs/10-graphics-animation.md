# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 7. Grafis 3D & Animasi

## 7. Grafis 3D & Animasi (Low-Poly Stylized)

**Kenapa low-poly:** enteng di HP RAM 6 GB, tetap cakep, dan cocok untuk sandbox dengan ratusan NPC.

- **Karakter:** model low-poly modular — kepala, badan, jubah sekte (warna beda per sekte), senjata menempel di punggung. Tinggi ~1.000–2.000 tris per karakter.
- **Animasi (dibuat di Blender, diimpor ke Godot):**
  - Idle, Jalan, Lari, Duduk Kultivasi (bersila, aura naik)
  - Tebas Pedang (3 variasi), Tusuk Tombak, Pukulan Tinju, Tendangan
  - Qinggong (lompat jauh + mendarat), Terpental / Mati
  - Animasi emosi: hormat ke guru, marah, merayakan menang
- **Efek Qi:** aura warna per realm (putih → biru → emas → ungu → merah), trail pedang, partikel petir Kesengsaraan Langit, efek tebasan.
- **Dunia:** terrain low-poly, pohon rindang & pinus instancing, bangunan sekte modular (gerbang, aula, pagoda, asrama), air shader sederhana.
- **Kamera:** orbit 3D, pinch zoom, rotate 2 jari, tap untuk pilih NPC / sekte, mode ikuti (follow) 1 pendekar.
- **Lighting:** 1 directional light (matahari/bulan) + baked light secukupnya, shadow hanya untuk objek dekat kamera.

**Target performa (RAM 6 GB):**
- 60 FPS di kecepatan 1x dengan 150 NPC aktif, 30 FPS dengan 300 NPC.
- Object pooling untuk partikel & NPC, LOD untuk bangunan jauh, culling untuk yang di luar kamera.
- Ukuran APK target: < 150 MB.

---

## Catatan implementasi — render konsisten & hidup (Tugas A, 1 Des 2026)
- Lighting: ambient dari SKY (`ambient_light_source = 3`, energy 0.85) — dulu
  salah set ke COLOR (2) tanpa warna eksplisit, itu akar objek hampir hitam.
  Matahari pitch -50°, energy 1.1, shadow hanya 150 m (dekat kamera).
  Fog depth (250–1400 m) warna horizon langit — tidak ada lagi strip abu-abu.
- Terrain: noise 3 oktaf (0.004 / 0.012 / 0.03) + offset; dulu frekuensi
  dikali 0.02 dua kali sehingga terrain hampir datar. Warna biome transisi
  halus (smoothstep). Normal flat per-quad.
- Air: shader spatial sederhana — biru transparan, fresnel tepi terang,
  normal bergerak pelan. Danau + laut pakai material yang sama.
- Angin: vertex shader goyang untuk daun & rumput (fase dari posisi dunia).
- Objek dekat kamera: visibility-range fade (mulai 6 m, margin 3 m).
- Scatter per-biome: pohon rindang di rumput, pinus di bukit, semak di
  rumput/pasir, batu kebanyakan di gunung, alang-alang di tepi air; tidak ada
  props di air. Variasi acak skala/rotasi/warna +-15%.
- Pohon rindang (v0.1.8, 2 Des 2026): batang coklat meruncing 3,8-4,8 m + 3 akar
  + 2 dahan miring + tajuk 6 gumpalan (lebar ~8 m, tinggi total ~7,5-9,5 m) —
  ala 5 gambar referensi user; mesh dipakai bersama; 50 pohon.
- Rumput & alang-alang: MultiMesh (700 + 200), bilah quad bersilangan.
- FPS: label FPS di HUD kanan atas (alat ukur di HP; VM headless tanpa GPU
  tidak bisa mengukur FPS).

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
