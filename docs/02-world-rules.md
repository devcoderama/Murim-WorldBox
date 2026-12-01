# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 2. Dunia — Aturan Dunia (2.1–2.4)

## 2. Dunia — Aturan Dunia

### 2.1 Peta — Satu Peta Saja (lihat Bab 2.5)

Peta game **hanya satu: peta Murim kanonik Jungwon di Bab 2.5** — bukan peta generik terpisah. Bab ini hanya menjelaskan cara peta itu dibangun di Godot.

- Dunia 3D procedural berbasis provinsi, ukuran awal **128 x 128 tile** (bisa di-scale ke 256). Tiap tile punya provinsi + bioma + kepadatan Qi.
- Terrain low-poly dengan heightmap: dataran, bukit, gunung tinggi (tempat kultivasi bagus), lembah, pantai.
- Bioma = zona Qi, dipetakan ke provinsi kanonik (bukan bioma acak):
  - **Hutan Bambu** — Qi kayu tinggi — Sichuan / Shaanxi, bagus untuk sekte pedang.
  - **Pegunungan Salju** — Qi dingin — Qinghai / Kunlun / Changbai, melatih ketahanan.
  - **Gurun Api** — Qi api — Gansu / Xinjiang, sekte sesat suka di sini.
  - **Sungai & Danau Spiritual** — Hubei / Sichuan (Yangtze, Min, Han), sumber air + ikan spiritual.
  - **Hutan Racun** — tanaman obat & racun — Yunnan / selatan, berbahaya.
  - **Tanah Suci** — titik spawn Batu Spiritual langka — puncak Lima Gunung Suci & Kunlun.
- Detail nama desa / kota / provinsi / gunung / sungai semuanya ada di Bab 2.5. Jangan tambah nama tempat baru tanpa cek Bab 2.5 dulu.

### 2.2 Aturan Dunia (World Rules)
1. **Qi mengalir dari alam.** Tempat tinggi + dekat air + dekat Batu Spiritual = Qi lebih padat = kultivasi lebih cepat.
2. **Manusia butuh makan & rumah.** Tanpa makanan, desa mati. Tanpa rumah, tidak ada anak baru.
3. **Bakat itu langka & diwariskan.** Anak dari dua master punya peluang bakat tinggi, tapi tidak dijamin.
4. **Usia membunuh, kecuali kultivasi.** Orang biasa mati umur 60-80. Master Xiantian bisa hidup 150+, Grandmaster 300+.
5. **Dendam diwariskan.** Kalau sekte A membunuh pemimpin sekte B, dendam +100 dan perang bisa meletus 10-20 tahun kemudian.
6. **Kekuatan menarik bencana.** Pendekar yang menembus realm tinggi memanggil Kesengsaraan Langit (petir). Kalau gagal, mati. Kalau berhasil, auranya berubah.
7. **Tidak ada yang abadi tanpa keseimbangan.** Sekte terlalu besar akan pecah: perebutan kekuasaan, murid memberontak, atau diserang aliansi.
8. **Dewa bisa campur tangan, tapi ada harga.** Setiap power pakai **Energi Dewa (Divine Energy)** — maks 100, regen 1 per 5 detik di 1x, biaya tiap power di Bab 4.5. Spam power = dunia kacau, bukan seru.

### 2.3 Ras & Entitas — Manusia Saja sebagai Ras Utama

**Keputusan desain (penting, jangan diubah tanpa persetujuan): ras utama di dunia ini hanya manusia. Tidak ada elf, dwarf, atau orc.**

Yang membedakan manusia di Murim bukan ras, tapi **sekte, ilmu bela diri, bakat, dan realm kultivasi** — lihat Bab 3 dan 4.

Yang ADA di dunia ini, selain manusia:

| Entitas | Sifat | Peran di Game |
|---|---|---|
| **Hantu / Arwah Pendendam** | Arwah pendekar yang mati tidak tenang / dibunuh dengan dendam | Muncul di tempat pembantaian & kuburan tua, meneror desa, bisa dirasuki / dimurnikan. Pendekar kuat bisa mengusirnya. |
| **Setan / Iblis (Ma)** | Makhluk dari alam iblis, atau manusia yang jatuh ke jalan iblis | Musuh semua sekte ortodoks. Bisa merasuki manusia lemah, memicu Invasi Iblis, dan jadi boss event. Kultus Iblis menyembah / memakai kekuatan mereka. |
| **Spirit / Roh Alam** | Roh penjaga gunung, sungai, hutan bambu, Batu Spiritual | Netral. Kalau dihormati (sesaji / kultivasi di dekatnya), kasih berkah Qi. Kalau diganggu, kasih kutukan / bencana kecil. |
| **Hewan Spiritual** | Harimau Putih, Burung Phoenix kecil, Kura-kura Raksasa, Ular Spiritual, Rubah Ekor Sembilan (langka) | Bisa dijinakkan jadi tunggangan / penjaga sekte, atau jadi boss liar. Bukan ras beradab — tidak bangun desa / sekte. |
| **Siluman (Yokai murim)** | Hewan / tumbuhan yang berkultivasi ratusan tahun sampai bisa berubah wujud | Langka, kuat, ambigu — bisa jadi guru, musuh, atau sekutu. Tidak punya peradaban sendiri. |

Aturan terkait:
- **Tidak ada desa / kerajaan non-manusia.** Semua desa, kota, dan sekte dibangun dan dihuni manusia.
- **Manusia bisa berubah jadi iblis** (jatuh ke jalan iblis / kerasukan), tapi itu status / jalan kultivasi, bukan ras baru.
- **Hantu & iblis tidak berkembang biak seperti manusia.** Mereka muncul dari: kematian penuh dendam, ritual sesat, retakan alam iblis, atau power Dewa (spawn).
- **Spirit tidak bisa direkrut jadi murid sekte.** Mereka sekutu / penjaga / pemberi berkah, bukan anggota.

### 2.4 Siklus Waktu
- 1 tahun game = ~60 detik di kecepatan 1x (bisa 1x / 2x / 5x / pause).
- Musim: Semi (panen bagus), Panas (Qi api naik), Gugur (panen), Dingin (makanan menipis, sekte salju kuat).
- Siang/malam memengaruhi kultivasi malam (Qi bulan).

---

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
