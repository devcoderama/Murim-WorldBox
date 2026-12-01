# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 8–9. UI / UX Mobile & Audio

## 8. UI / UX Mobile

- **Layar utama:** dunia 3D fullscreen, HUD minimal di pinggir.
- **Toolbar bawah:** 5 kategori power (Penciptaan, Alam, Berkah, Perang, Waktu) — tap untuk buka, tap lagi untuk pilih power, tap di dunia untuk pakai.
- **Panel kiri atas:** info dunia — tahun, musim, jumlah penduduk, jumlah sekte, Energi Dewa.
- **Tap NPC:** kartu kecil muncul — nama, sekte, realm, stat, hubungan, tombol Follow / Berkah / Bunuh.
- **Tap Sekte:** panel sekte — pemimpin, jumlah murid, wilayah, hubungan, tombol provokasi perang.
- **Kontrol kecepatan:** Pause / 1x / 2x / 5x di kanan atas.
- **Mode Cerita (Story Log):** feed event penting — "Master Gunung Hua menembus Grandmaster!", "Klan Tang membunuh Jangmun Wudang!" — bisa di-tap untuk lompat ke lokasi.
- **Tutorial:** 5 menit pertama dipandu — spawn manusia pertama, buat sekte pertama, kasih berkah pertama.

Bahasa UI: Indonesia + Inggris (bisa ganti di setting).

---

## 9. Audio

- Musik: tradisional Korea/Cina ambient — gayageum / guzheng lembut saat damai, drum perang saat perang besar.
- SFX: tebasan pedang, denting Qi, petir, langkah, suara kultivasi.
- Semua bisa dimute, volume terpisah musik/SFX.

---

## Catatan implementasi — zoom-to-cursor & HUD (Tugas B & C, 1 Des 2026)
- Zoom-to-cursor (Tugas B): pinch = titik tengah 2 jari, wheel = posisi kursor,
  double-tap / double-click = posisi tap (zoom in 2x, smoothing ~0.25 detik).
  Saat gesture mulai, kamera raycast (ray-march fungsi tinggi terrain,
  fallback bidang setinggi target) dan menyimpan anchor world; tiap frame
  selama zoom, target digeser sebesar (anchor lama - anchor baru) supaya
  anchor tetap di bawah jari. Midpoint pinch yang bergeser ikut menggeser
  kamera (pan sambil zoom). Target di-clamp ke batas peta (±600 m).
  Input yang mengenai UI tidak sampai ke kamera (mouse_filter Control);
  double-tap dimatikan saat mode Spawn aktif (tap = spawn).
  Keluar dari Peta Jauh juga zoom-to-cursor: fokus = titik yang dicubit di peta.
- Hint kontrol Peta Jauh (Tugas C): posisi bawah-tengah di atas tombol, hilang
  otomatis setelah 5 detik atau setelah gesture pertama (fade 0.5 detik),
  muncul lagi tiap masuk mode peta. Label info Tahun/Penduduk/Energi
  menghormati safe area / notch (`DisplayServer.get_display_safe_area()`).
- Label FPS kecil di kanan atas HUD (alat ukur performa di HP).

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
