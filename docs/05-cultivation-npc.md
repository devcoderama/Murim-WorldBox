# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 4. Pendekar (NPC) — Sistem Kultivasi (4.1–4.3)

## 4. Pendekar (NPC) — Sistem Kultivasi

### 4.1 Realm Kultivasi
Urutan naik (setiap realm ada sub-level Awal / Menengah / Akhir / Puncak):

| # | Realm | Ciri Visual | Umur Maks | Kekuatan |
|---|---|---|---|---|
| 1 | **Pemurnian Tubuh** | Tanpa aura | 80 | Manusia kuat |
| 2 | **Pengumpulan Qi** | Aura tipis putih | 100 | Bisa lompat tinggi |
| 3 | **Alam Fana (Houtian)** | Aura biru | 120 | Pedang ber-Qi |
| 4 | **Alam Langit (Xiantian)** | Aura emas | 180 | Qinggong, terbang singkat |
| 5 | **Master (Gosu)** | Aura ungu, mata bersinar | 250 | Satu tebasan belah batu |
| 6 | **Grandmaster** | Aura merah/emas, jejak Qi | 350 | Bisa lawan 20 orang |
| 7 | **Transenden** | Aura pelangi, cuaca berubah | 500 | Legenda hidup |
| 8 | **Dewa Bela Diri** | — (hanya 1 per dunia) | Abadi* | Bisa lawan dewa (pemain) |

*Naik realm butuh: Qi cukup + pemahaman ilmu + lolos Kesengsaraan Langit (dari realm 4 ke atas).

### 4.2 Stat Pendekar
- **HP, Qi, Stamina**
- **Kekuatan, Kecepatan, Teknik, Pertahanan, Persepsi**
- **Bakat (1–5 bintang):** menentukan kecepatan kultivasi. Bakat 5 = 1 dari 1.000 kelahiran.
- **Afinitas:** Pedang / Tinju / Tombak / Racun / Medis / Senjata Tersembunyi.
- **Sifat:** Pemberani, Licik, Setia, Ambisius, Penyendiri, Baik Hati — memengaruhi keputusan AI.
- **Hubungan:** guru-murid, saudara seperguruan, rival, pasangan, musuh.
- **Inventaris:** senjata (kayu → besi → baja spiritual), pil obat, manual ilmu.

### 4.3 Siklus Hidup NPC
Lahir → Anak (belajar dasar) → Murid Luar (kerja + latihan) → Murid Dalam (pilih ilmu) → Tetua / Pemimpin / Pengembara → Tua → Mati (atau naik Transenden).

AI harian: makan, kerja, latihan, kultivasi duduk, duel latihan, patroli, cari pasangan, balas dendam.

Perilaku darurat: kalau sekte diserang, semua murid di atas Realm 2 ikut bertahan. Kalau pemimpin mati, murid terkuat berebut jadi pemimpin.

---

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
