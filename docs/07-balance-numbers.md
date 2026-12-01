# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 4.5 Angka & Balance

### 4.5 Angka & Balance (Tuning Awal v1.3 — boleh diubah saat playtest, tapi jangan ubah diam-diam)

**Batas dunia (target HP RAM 6 GB):**
| Batas | Angka |
|---|---|
| NPC aktif disimulasi penuh | 300 |
| Total penduduk (termasuk NPC latar) | 2.000 |
| Sekte besar (kanonik) | 15 |
| Sekte kecil / baru | 20 |
| Hewan spiritual aktif | 50 |
| Hantu / iblis aktif | 30 |

**Energi Dewa (Divine Energy):** maks 100, regen 1 per 5 detik di kecepatan 1x (pause = tidak regen, 2x/5x = regen ikut cepat). Biaya power (lihat Bab 5):

| Power | Biaya |
|---|---|
| Spawn Manusia | 5 |
| Spawn Pendekar Berbakat | 20 |
| Spawn Sekte | 30 |
| Spawn Hewan Spiritual | 15 |
| Spawn Hantu | 10 |
| Spawn Iblis / Spirit | 25 |
| Tanam Batu Spiritual | 15 |
| Hujan | 5 |
| Badai Petir | 10 |
| Gempa | 20 |
| Berkah Qi | 15 |
| Kesengsaraan Langit | 20 |
| Racun / Wabah | 15 |
| Bisikan Dewa | 10 |
| Provokasi perang | 10 |
| Aliansi Paksa / Gencatan Senjata | 20 |
| Assassin | 25 |
| Invasi Kultus Iblis | 40 |
| Hujan Meteor | 50 |
| Dunia Baru | 100 |

**Qi yang dibutuhkan untuk naik realm (kumulatif, tuning awal):**
Realm 1 Pemurnian Tubuh 0 — Realm 2 Pengumpulan Qi 100 — Realm 3 Houtian 500 — Realm 4 Xiantian 2.000 — Realm 5 Master 8.000 — Realm 6 Grandmaster 20.000 — Realm 7 Transenden 50.000 — Realm 8 Dewa Bela Diri 150.000. Naik dari Realm 4 ke atas wajib lolos Kesengsaraan Langit.

**Rate spawn Tubuh Bela Diri Bawaan (per kelahiran, tuning awal):**
Tubuh Racun 1/5.000 — Yin Ekstrem / Yang Ekstrem 1/20.000 — Tubuh Yin-Yang 1/50.000 — Nine Yin Severed Meridians 1/50.000 — Heavenly Martial Body 1/100.000 — Tubuh Suci 1/50.000 — Supreme Bone 1/100.000 — Tubuh Naga Ilahi 1/50.000 — Tubuh Chaos 1/200.000. Tubuh Es / Api / Pedang / Yin Murni / Roh Darah: 1/10.000–1/20.000. Vajra & Ten Thousand Poison versi latihan **bukan** roll lahir.

**Bakat:** Bintang 1 = 40%, 2 = 30%, 3 = 20%, 4 = 9%, 5 = 1% (1 dari 1.000 kelahiran, sesuai Bab 4.2).

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
