# Docs — Murim-WorldBox

Baca file ini dulu sebelum mengerjakan apa pun. Desain game dipisah per fitur, satu file satu topik, supaya AI agent / manusia bisa kerja di satu fitur tanpa harus baca semua dokumen.

**Master single-file:** [`GAME_DESIGN.md`](GAME_DESIGN.md) (v1.3, lengkap dalam satu file — untuk dibaca offline / review cepat)

## Daftar file docs

| File | Isi | Dipakai di fase |
|---|---|---|
| [01-vision.md](01-vision.md) | Visi, fantasi inti, bedanya vs WorldBox | Semua fase |
| [02-world-rules.md](02-world-rules.md) | Aturan dunia, ras manusia saja, siklus waktu, peta teknis | Fase 0–1 |
| [03-map-murim.md](03-map-murim.md) | **Peta Murim kanonik Jungwon**: provinsi, kota, gunung, sungai, lokasi sekte | Fase 0–1 |
| [04-sects-factions.md](04-sects-factions.md) | Sekte & keluarga kanonik, cara sekte lahir/mati | Fase 2 |
| [05-cultivation-npc.md](05-cultivation-npc.md) | Realm kultivasi, stat pendekar, siklus hidup NPC | Fase 1 |
| [06-innate-bodies.md](06-innate-bodies.md) | **Tubuh Bela Diri Bawaan**: Racun, Yin/Yang Ekstrem, Heavenly Martial, dll | Fase 1–3 |
| [07-balance-numbers.md](07-balance-numbers.md) | **Angka & balance**: Energi Dewa, batas NPC, Qi realm, rate tubuh | Fase 1–4 |
| [08-god-powers.md](08-god-powers.md) | Kekuatan Dewa (Penciptaan, Alam, Berkah, Perang, Waktu) | Fase 1–3 |
| [09-systems-economy-war.md](09-systems-economy-war.md) | Ekonomi, perang sekte, Turnamen Murim, bencana | Fase 2–3 |
| [10-graphics-animation.md](10-graphics-animation.md) | Grafis 3D low-poly, animasi, efek Qi, target performa | Fase 0, 4 |
| [11-ui-ux-audio.md](11-ui-ux-audio.md) | UI/UX mobile, Story Log, audio | Fase 1, 4 |
| [12-tech-godot.md](12-tech-godot.md) | Teknologi Godot 4, struktur project, save/load | Fase 0 |
| [13-design-pillars.md](13-design-pillars.md) | Aturan desain & hal yang TIDAK dilakukan di v1 | Semua fase |
| [14-physics-math.md](14-physics-math.md) | **Hukum fisika & matematika dunia**: gravitasi, angin, hujan, api, air, petir, Qi, suhu, fisika tarung | Fase 0–1, 3–4 |

## Roadmap

Kerjaan per fase ada di [`../roadmap/README.md`](../roadmap/README.md) — tiap fase ngelink balik ke file docs di atas.

## Aturan baca

1. Jangan tambah nama tempat / sekte / tubuh baru tanpa cek [03-map-murim.md](03-map-murim.md) dan [06-innate-bodies.md](06-innate-bodies.md) dulu.
2. Ras utama hanya manusia — tanpa elf, dwarf, orc. Lihat [02-world-rules.md](02-world-rules.md).
3. Angka (biaya, batas, rate) hanya di [07-balance-numbers.md](07-balance-numbers.md). Jangan tulis angka baru di file lain tanpa update file itu.
4. Rumus fisika hanya di [14-physics-math.md](14-physics-math.md). Jangan bikin rumus gravitasi / angin / api baru sendiri.
4. Kalau dua file konflik, laporkan — jangan diam-diam pilih salah satu.
