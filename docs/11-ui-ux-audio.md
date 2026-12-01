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

## Perbaikan zoom v0.1.6 (1 Des 2026) — model dari Game-WorldBox
- Akar masalah v0.1.5 (laporan tes HP): pinch di Peta Jauh mendarat di
  tengah peta, bukan di danau yang dicubit, dan zoom-in "loncat".
  Penyebabnya dua: (1) touch di HP diemulasi jadi event mouse — gerakan
  jari pertama ikut menggeser peta (`map_offset += mm.relative`) SELAMA
  pinch, jadi danau geser dari bawah jari sebelum zoom mentok; (2) pinch
  3D memakai anchor dari AWAL gesture + smoothing yang ketinggalan jari,
  sementara koreksi pan dan koreksi anchor saling meniadakan.
- Model baru, diambil dari `Game-WorldBox` (js/ui/ui.js — kamera =
  tengah + zoom, `zoomStep` & `pinchInfo`): simpan SATU referensi saat
  gesture mulai (titik dunia/tile di bawah midpoint + jarak jari + zoom),
  lalu tiap frame hitung ulang dari referensi itu — tanpa akumulasi.
  Peta: `offset = midpoint_sekarang - tile_awal * zoom_baru`. 3D:
  `distance = jarak_awal * (jarak_jari_awal / jarak_jari_sekarang)`,
  lalu anchor dunia di bawah midpoint dijaga tetap di bawah midpoint
  yang sekarang. Pinch tanpa smoothing (smoothing hanya wheel/double-tap).
- Touch ditangani langsung (ScreenTouch/ScreenDrag), emulasi mouse
  diabaikan saat ada jari aktif; MagnifyGesture hanya fallback trackpad.
  Jari yang sudah menekan SEBELUM pindah mode (lanjut cubit dari peta
  ke 3D atau sebaliknya) tidak memutar/menggeser — state sentuh di-reset
  di `enter_map_mode()` / `exit_map_mode()` (`reset_touch_state()`).
- Tes headless: pinch peta di atas danau — tile di bawah midpoint tetap
  (68.8, 22.0) = danau 1, keluar ke 3D di (49.5, -420) — 1,5 m dari
  tengah danau (radius 42 m). Pinch 3D 140 → 19 m dengan midpoint
  bergeser, drift anchor 0,17 m. Wheel zoom drift 0,02 m.
- Animasi pohon (model Game-WorldBox `drawTreeDynamic`: batang diam,
  tajuk goyang 4 frame, fase per pohon dari posisi): sway tajuk bambu
  0.04 → 0.18 m, pinus 0.03 → 0.12 m (0.04 m tidak kelihatan dari jarak
  orbit), tajuk bambu lebih bulat (skala y 1.3 → 1.6, bukan cakram datar).
- Hint kontrol Peta Jauh (Tugas C): posisi bawah-tengah di atas tombol, hilang
  otomatis setelah 5 detik atau setelah gesture pertama (fade 0.5 detik),
  muncul lagi tiap masuk mode peta. Label info Tahun/Penduduk/Energi
  menghormati safe area / notch (`DisplayServer.get_display_safe_area()`).
- Label FPS kecil di kanan atas HUD (alat ukur performa di HP).

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
