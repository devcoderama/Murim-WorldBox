# AGENT-GUIDE — Panduan untuk AI Agent (dan Manusia) yang Mengerjakan Murim-WorldBox

File ini dibaca **sebelum** mengerjakan fase apa pun. Kalau kamu AI agent, ikuti urutan ini.

## 1. Baca dulu, coding kemudian

Urutan baca wajib:
1. [`../docs/README.md`](../docs/README.md) — peta semua file desain
2. [`../docs/01-vision.md`](../docs/01-vision.md) — visi & fantasi inti
3. [`../docs/13-design-pillars.md`](../docs/13-design-pillars.md) — aturan desain & hal yang TIDAK dilakukan di v1
4. File fase yang sedang dikerjakan di [`README.md`](README.md) — di situ ada link ke semua docs yang relevan
5. Baru buka file docs yang dilink itu

Jangan coding dari ringkasan / ingatan. Jangan tebak nama class, method, nama sekte, nama tempat, atau angka balance.

## 2. Aturan yang tidak boleh dilanggar

- **Ras utama hanya manusia.** Tanpa elf, dwarf, orc. Lihat [`../docs/02-world-rules.md`](../docs/02-world-rules.md).
- **Jangan tambah nama tempat / sekte / tubuh baru.** Pakai nama di [`../docs/03-map-murim.md`](../docs/03-map-murim.md) dan [`../docs/06-innate-bodies.md`](../docs/06-innate-bodies.md). Kalau butuh nama baru, tanya user dulu.
- **Angka hanya di satu tempat.** Biaya Energi Dewa, batas NPC, Qi realm, rate tubuh — semuanya di [`../docs/07-balance-numbers.md`](../docs/07-balance-numbers.md). Jangan tulis angka baru di file lain.
- **Cerita muncul dari sistem, bukan skrip.** Jangan tulis cerita linear / quest utama.
- **v1 offline single-player, tanpa gacha / pay-to-win.** Lihat [`../docs/13-design-pillars.md`](../docs/13-design-pillars.md).
- **Enteng dulu, cakep kemudian.** Target: 60 FPS dengan 150 NPC aktif, 30 FPS dengan 300 NPC, di HP RAM 6 GB.

## 3. Cara kerja per tugas

1. Pilih **satu** checklist item dari file fase.
2. Baca docs yang dilink untuk item itu.
3. Buat / ubah kode di tempat yang benar — struktur project di [`../docs/12-tech-godot.md`](../docs/12-tech-godot.md):
   - `scenes/` — scene Godot (`.tscn`)
   - `scripts/core/` — GameManager, TimeManager, DivineEnergy
   - `scripts/world/` — WorldGenerator, Terrain, Biome
   - `scripts/npc/` — Pendekar, AI, Cultivation, Combat
   - `scripts/sect/` — Sekte, Diplomacy, War
   - `scripts/powers/` — GodPowers
   - `scripts/ui/` — HUD, Panels
   - `assets/` — model `.glb`, tekstur, audio
4. Test di Godot: project jalan tanpa error, scene utama kebuka.
5. Update docs kalau desain berubah, di commit yang sama.
6. Commit dengan pesan jelas, contoh: `Fase 0: tambah kamera orbit + spawn 20 NPC`.

## 4. Kalau ada konflik / hal yang tidak jelas

- Kalau dua file docs konflik, **berhenti dan laporkan** — jangan diam-diam pilih salah satu.
- Kalau docs tidak menjawab pertanyaanmu, tanya user — jangan invent jawaban dan jangan tulis sebagai fakta.
- Kalau ada yang tidak bisa dikerjakan di Godot 4 Mobile Renderer, catat sebagai batasan di file fase, jangan ganti engine diam-diam.

## 5. Definition of Done per tugas

- [ ] Kode mengikuti struktur di [`../docs/12-tech-godot.md`](../docs/12-tech-godot.md)
- [ ] Tidak ada nama / angka baru yang tidak ada di docs (atau sudah didokumentasikan)
- [ ] Project Godot masih jalan, tanpa error baru
- [ ] Checklist di file fase dicentang
- [ ] Docs diperbarui kalau ada perubahan desain
