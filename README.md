# Murim-WorldBox — Godot 2D

Game simulasi dunia Murim (pixel 2D) — Godot 4.4. Port dari prototipe web
(`murim-pixel`, referensi) ke Godot 2D biar bisa jadi APK.

Dulu proyek ini 3D. Kode 3D dihapus dari repo (commit `70cf5c0`,
"Hapus proyek 3D — fokus ke Godot 2D") — masih ada di git history dan
rilis v0.1.6 / v0.1.8 / draft v0.1.9.

## Fase 1 (v0.2.0-fase0, vc3) — sudah jalan

- Peta Jungwon 144×96: bioma, 2 sungai (Huang He, Yangtze), 2 danau,
  13 puncak suci di darat, 15 provinsi + 14 kota bernama (dari GDD
  `docs/03-map-murim.md`), label provinsi/kota/puncak sesuai zoom.
- Kamera: SATU zoom kontinu 1–7x (pola referensi-sekali, tanpa mode/ambang).
- Manusia, domba, serigala; desa → perguruan → kota → Markas Aliansi.
- Kultivasi 8 realm (Qi/bakat/terobosan), panel Inspeksi.
- 5 power: Manusia, Pendekar Berbakat, Hujan, Kesengsaraan Langit, Berkah Qi.
- Save/load JSON (`user://`), tombol Lahirkan Peradaban (tanpa auto-seed).
- APK debug: package `com.devcoderama.murimworldbox`, signer debug VM
  (SHA-1 `1eed228a…`, sama dengan build 3D — install menimpa 3D langsung).

APK ada di [GitHub Releases](../../releases) (draft `v0.2.0-fase0`).

## Jalanin

Buka proyek di Godot 4.4 (`gl_compatibility`, portrait 720×1280), jalankan
`scenes/main.tscn`. Export Android pakai preset `Android` di
`export_presets.cfg` (butuh export template Android 4.4 + JDK 17 di PATH).

## Dokumen

- `docs/` — GDD (visi, aturan dunia, peta, sekte, kultivasi, power, sistem).
- `PORT_SPEC.md` — spesifikasi port web → Godot 2D.
- `roadmap/` — rencana fase 0–4.
