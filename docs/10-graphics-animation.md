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
- **Dunia:** terrain low-poly, pohon bambu & pinus instancing, bangunan sekte modular (gerbang, aula, pagoda, asrama), air shader sederhana.
- **Kamera:** orbit 3D, pinch zoom, rotate 2 jari, tap untuk pilih NPC / sekte, mode ikuti (follow) 1 pendekar.
- **Lighting:** 1 directional light (matahari/bulan) + baked light secukupnya, shadow hanya untuk objek dekat kamera.

**Target performa (RAM 6 GB):**
- 60 FPS di kecepatan 1x dengan 150 NPC aktif, 30 FPS dengan 300 NPC.
- Object pooling untuk partikel & NPC, LOD untuk bangunan jauh, culling untuk yang di luar kamera.
- Ukuran APK target: < 150 MB.

---

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
