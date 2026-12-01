# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 2.5 Peta Murim — Jungwon

### 2.5 Peta Murim — Jungwon (Dataran Tengah), Sama Seperti di Cerita Murim

**Prinsip peta: dunia Murim itu China era Ming/Qing, diganti nama jadi Jungwon.**
Tidak ada satu peta kanonik tunggal — tiap penulis menggeser klan kecil — tapi gunung & sekte besar posisinya relatif tetap. Peta game memakai versi standar yang paling sering diulang di banyak karya. Kalau ada konflik antar karya, GDD ini mencatatnya, bukan menyembunyikannya.

**Pembagian dunia:**
- **Jungwon / Dataran Tengah (Zhongyuan)** — jantung peradaban, sekitar Sungai Kuning, pusatnya **Luoyang–Kaifeng**, intinya **Henan**. Di sinilah Aliansi Murim & kebanyakan sekte ortodoks.
- **Garis Sungai Yangtze = batas utara/selatan.** Utara Yangtze: Sembilan Sekte Besar + Lima Keluarga Besar. Selatan Yangtze: Aliansi Empat Sekte. (*Return of Mount Hua* ch.1156)
- **Tiga kekuatan:** Ortodoks (Jeongpa) vs Sesat (Sapa — tentara bayaran, assassin, Green Forest, geng sungai) vs Kultus Iblis (Magyo — Heavenly Demon Cult).
- **Utara:** Northern Wastelands / Northern Heavenly Sect, Northern Sea Ice Palace, Gunung Changbai (Baekdu).
- **Selatan:** Ten Thousand Mountains — tanah Kultus Iblis, di selatan Jianghu. Identifikasi Ten Thousand Mountains = Nanling (Guangxi–Guangdong) hanya hitungan fans, **bukan kanon — jangan dipakai sebagai fakta**.
- **Barat:** Western Regions, Xinjiang, Heavenly Mountains (Tian Shan) — asal Kultus Iblis, tempat ziarah.
- **Timur / Jiangnan:** selatan Yangtze, Zhejiang/Jiangsu — daerah Gangnam.

**Provinsi & penguasanya (standar):**
| Provinsi | Penguasa Murim biasa | Kota / tempat penting |
|---|---|---|
| Henan | Shaolin; jantung Aliansi Murim | Luoyang, Kaifeng, Dengfeng (kota Shaolin), Zhengzhou |
| Shaanxi | Mount Hua, Zhongnan | Chang'an/Xi'an, Huayin (kota kaki Gunung Hua) |
| Sichuan | Qingcheng, Emei, Klan Tang | Chengdu, Dujiangyan (wilayah Qingcheng, Sungai Min) |
| Hubei | Wudang; Klan Zhuge (di beberapa karya) | Wuhan, Shiyan/Danjiangkou (kota Wudang) |
| Anhui | Klan Namgung; medan perang Ortodoks vs Sesat terbesar | Bozhou/Bakju, Huangshan |
| Jiangxi | Sesat — Sahyeol Alliance, Northern Heavenly Palace (*Chronicles* ch.108) | — |
| Hebei | Klan Peng; Beggar's Union | — |
| Shandong | Klan Yue; Gunung Tai | Tai'an, Jinan |
| Shanxi | Gunung Heng Utara | Datong/Hunyuan, Hanging Temple |
| Hunan | Gunung Heng Selatan | Hengyang |
| Gansu | Kongtong | Koridor barat laut |
| Qinghai | Kunlun | Dataran tinggi barat |
| Yunnan | Diancang; Dali | Dali, Cangshan — **Diancang itu Yunnan, bukan Sichuan** |
| Liaoning | Klan Murong | Timur laut |
| Xinjiang | Heavenly Mountains; asal Kultus Iblis | Tian Shan |

**Catatan konflik antar karya (dicatat di desain, jangan digabung sembarangan):** *Chronicles* ch.108 bilang Jiangxi sepenuhnya Sesat dan Anhui medan perang terbesar, sementara *Nano Machine* menaruh Aliansi Murim di Jiangxi. Game memakai versi *Chronicles* untuk front perang tengah. Roster Lima Keluarga juga beda-beda tiap karya — game memakai roster standar di Bab 3.

**Kota & desa (nama asli dari cerita):**
- **Luoyang** (Henan) — ibu kota kuno, pusat Dataran Tengah, ~350 km dari Xi'an.
- **Kaifeng** (Henan) — ibu kota kuno, segitiga Luoyang–Kaifeng–Zhengzhou.
- **Chang'an / Xi'an** (Shaanxi) — ibu kota kekaisaran lama, 120 km barat Gunung Hua, awal Jalur Sutra.
- **Chengdu** (Sichuan) — wilayah Klan Tang, gerbang Emei/Qingcheng.
- **Dujiangyan** (Sichuan, Sungai Min) — wilayah Qingcheng, pasar tempat Taois dihormati sebagai pelindung.
- **Wuhan** (Hubei) — pertemuan Yangtze + Han, gerbang ke Wudang.
- **Huayin** (Shaanxi, kaki Gunung Hua) — **kota pasar model**: dulu cuma desa padi, tumbuh karena Gunung Hua. Sekte punya Taehwa Pavilion (kedai terbesar) + Huayin Linen Shop. Pola ini dipakai untuk semua sekte: markas gunung + kota kaki gunung (penginapan, kedai, pandai besi, balai obat, biro pengawalan).
- **Dengfeng** (Henan, kaki Songshan) — kota Shaolin, sekolah wushu di kaki gunung.
- **Bozhou / Bakju** (Anhui utara) — kota perbatasan yang penuh pendekar, pembuka *Chronicles* ch.108.

**Gunung suci — Lima Gunung Suci (Wuyue), jangkar peta:**
| Arah | Gunung | Provinsi | Tinggi | Sekte |
|---|---|---|---|---|
| Timur | Gunung Tai (Taishan) | Shandong | 1.545 m | — |
| Barat | Gunung Hua (Huashan) | Shaanxi | 2.154,9 m | Mount Hua Sect |
| Selatan | Gunung Heng Selatan | Hunan | 1.300 m | Hengshan Selatan |
| Utara | Gunung Heng Utara | Shanxi | 2.016 m | Hengshan Utara — **gunung & karakter beda dari Heng Selatan, jangan digabung** |
| Tengah | Gunung Song (Songshan) | Henan | 1.492 m | Shaolin |

Gunung lain: Wudangshan (Hubei), Emeishan (Sichuan, 3.099 m), Qingchengshan (Sichuan, 36 puncak), Kongtongshan (Gansu), Kunlun (Qinghai), Changbai/Baekdu (Jilin, Danau Surga), Tian Shan (Xinjiang), Huangshan (Anhui).

**Sungai & jalur air:**
- **Sungai Kuning (Huang He)** — sungai utara, penyeberangan feri rakit kulit domba, bisa beku Nov–Feb.
- **Sungai Yangtze (Changjiang, ~6.380 km)** — arteri tengah + penghalang utara/selatan, Three Gorges, geng sungai Yangtze Waterway Eighteen Scoundrels (Hubei).
- **Sungai Min** (Sichuan, Dujiangyan), **Sungai Han** (Hubei, gabung Yangtze di Wuhan), **Sungai Huai** (Henan/Anhui), **Sungai Wei** (Shaanxi).

**Perjalanan (tuning game, dari analogi China historis — bukan timetable kanon, karena tidak ada novel yang memberi timetable pasti):**
- 1 li = 0,5 km. Karavan ~120 li/hari di jalan utama, 100 li di jalan desa, 80 li di gunung.
- Feri Sungai Kuning ~1 jam untuk ~5 km; Sungai Yangtze sering cuma ada satu penyeberangan dalam bermil-mil.
- Kuda cepat capek — qinggong justru yang membedakan pendekar kuat: mereka memampatkan perjalanan berminggu-minggu jadi berhari-hari.
- Skala peta game: Luoyang–Xi'an ~350 km, Luoyang–Kaifeng ~200 km, Gunung Hua–Xi'an 120 km, Shaolin–Luoyang ~80 km, Wudang–Wuhan ~450 km. Jarak ini dipakai sebagai skala relatif, bukan skala 1:1.

**Layout peta di game (implementasi Godot):** peta dibagi provinsi seperti tabel di atas, tiap provinsi punya ibukota + kota pasar kaki gunung + markas sekte di gunungnya. Sungai Kuning & Yangtze adalah penghalang nyata (titik feri, tol bandit, banjir/beku musiman), jalur gunung Qinling & Three Gorges lambat, dan ada penginapan / biro pengawalan tiap 80–120 li sebagai struktur quest alami.

## Catatan implementasi — air & satu sumber data (Tugas A, 1 Des 2026)
- Satu sumber data tile: `WorldGenerator` — `get_height_at()`, `get_biome_at()`,
  `is_water_at()`, `tile_color()`. Peta Jauh pixel dan terrain 3D membaca fungsi
  yang sama; tidak ada lagi data air terpisah (dulu danau cuma cakram melayang).
- 2 danau: cekungan terendah di daratan, diukir 4 m ke heightmap; permukaan air
  1,5 m di atas dasar ukiran. Bukan nama kanonik — danau visual.
- Laut mengelilingi pulau: tepi peta tenggelam (falloff 480–640 m) sampai
  `SEA_LEVEL = -2.5`; bidang laut yang sama menutup sampai 3000 m.
  Ini batas dunia dewa (gameplay), bukan geografi kanonik — Jungwon aslinya
  daratan; laut di sini = tepi peta ala WorldBox.

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
