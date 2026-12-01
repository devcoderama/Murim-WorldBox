# Murim-WorldBox — Game Design Document (GDD)

**Judul:** Murim-WorldBox  
**Genre:** God Simulator / Sandbox 3D — Murim (Dunia Persilatan Korea)  
**Platform:** Android (target RAM 6 GB+, Android 9+)  
**Engine:** Godot 4 — Mobile Renderer, GDScript  
**Art:** 3D Low-Poly Stylized (bukan pixel)  
**Status:** Desain v1.3 — 1 Des 2026 (rapi: peta digabung, nama kanonik, angka & balance)  
**Repo:** https://github.com/devcoderama/Murim-WorldBox

> **Struktur baru:** desain dipisah per fitur di [`docs/`](README.md) (01-vision sampai 13-design-pillars) dan roadmap per fase di [`../roadmap/`](../roadmap/README.md). File ini tetap jadi master single-file v1.3. Kalau kamu AI agent, baca [`../roadmap/AGENT-GUIDE.md`](../roadmap/AGENT-GUIDE.md) dulu. Hukum fisika & matematika dunia ada di [`14-physics-math.md`](14-physics-math.md) — gravitasi, angin, hujan, api, air, petir, Qi, suhu.

> Satu kalimat: *WorldBox, tapi lu jadi Dewa Murim — spawn sekte, besarkan pendekar dari murid luar sampai Grandmaster, lalu lihat mereka perang, berkhianat, dan naik ke legenda.*

---

## 1. Visi & Fantasi Inti

Pemain bukan pendekar. Pemain adalah **Dewa Murim** yang mengawasi satu dunia dari atas.

Fantasi intinya:
1. **Menciptakan** — taruh gunung, sungai, hutan bambu, lalu spawn manusia pertama.
2. **Membesarkan** — lihat desa kecil jadi sekte besar, murid cupu jadi master.
3. **Mengganggu** — kasih berkah Qi, turunkan Kesengsaraan Langit, atau picu Perang Besar Sekte.
4. **Menonton cerita muncul sendiri** — tidak ada skrip. Cerita lahir dari sistem: dendam, cinta, pengkhianatan, bakat langka.

Bedanya dengan WorldBox klasik:
| WorldBox | Murim-WorldBox |
|---|---|
| Ras: manusia, orc, elf, dwarf | Ras utama: **manusia saja** — tanpa elf, dwarf, orc |
| Kerajaan & raja | Aliansi Murim & Pemimpin Sekte (Jangmun) |
| Sihir & naga | Qi, ilmu bela diri, hantu / iblis / spirit |
| Peradaban naik level teknologi | Pendekar naik realm kultivasi |
| Bencana: meteor, wabah | Kesengsaraan Langit, racun, invasi iblis |
| Grafis pixel 2D | Grafis 3D low-poly, animasi duel & qinggong |

---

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

## 3. Sekte (Faksi)

Sekte adalah unit sosial utama, pengganti "kerajaan" di WorldBox.

### 3.1 Sekte & Keluarga — Lokasi Kanonik dari Cerita Murim

Game memakai sekte & keluarga standar dari cerita Murim (bukan nama fiktif lagi), dengan lokasi seperti di riset Bab 2.5. Roster bisa beda tiap karya — game memakai roster standar ini dan mencatat variasinya.

**Sembilan Sekte Besar & Satu Persatuan (Guilpailbang):**
1. **Shaolin** — Gunung Song, Dengfeng, Henan. Buddha, tubuh baja, tangan kosong.
2. **Wudang** — Gunung Wudang, Danjiangkou, Hubei. Taois, Taiji, ilmu dalam.
3. **Mount Hua (Huashan)** — Gunung Hua, Huayin, Shaanxi. Pedang Bunga Plum, cepat & disiplin.
4. **Emei** — Gunung Emei, Sichuan. Buddha, sering praktisi wanita di tradisi Jin Yong.
5. **Qingcheng** — Gunung Qingcheng, Dujiangyan, Sichuan. Taois, 36 puncak.
6. **Kongtong** — Gunung Kongtong, Gansu.
7. **Kunlun** — Pegunungan Kunlun, Qinghai. Penjaga barat jauh.
8. **Diancang** — Cangshan, Dali, Yunnan.
9. **Gunung Heng Selatan** — Hengyang, Hunan — dan **Gunung Heng Utara** — Hunyuan, Shanxi (dua sekte berbeda).
10. **Beggar's Union (Gaebang)** — Hebei, keliling. Persatuan terbesar, jaringan intel "telinga Murim".

**Lima Keluarga Besar (standar):**
- **Namgung** — Anhui. Pedang, pemimpin keluarga.
- **Tang (Tang Clan / Tang Gate)** — Sichuan, Chengdu. Racun + senjata tersembunyi.
- **Peng** — Hebei. Pedang besar / bilah.
- **Murong** — Liaoning. Tombak, serba bisa.
- **Zhuge / Jegal** — Hubei (atau Shaanxi di beberapa karya). Strategi, formasi, mekanisme.

**Faksi non-ortodoks:**
- **Kultus Iblis / Heavenly Demon Cult (Cheonma)** — Ten Thousand Mountains, selatan Jianghu; asal Xinjiang / Tian Shan. Kekuatan mentah sebagai kebenaran.
- **Northern Heavenly Sect** — Northern Wastelands, utara. Tembok Besar Utara vs Silent Night (*Legend of the Northern Blade*).
- **Northern Sea Ice Palace** — ujung utara beku, Danau Baikal / Changbai.
- **Sahyeol Alliance + Northern Heavenly Palace** — Jiangxi, faksi Sesat (*Chronicles*).
- **Green Forest** — aliansi bandit gunung/hutan, keliling. **Hao Gate** — intel Sesat.

Setiap sekte punya:
- **Pemimpin (Jangmun)**, tetua, murid dalam, murid luar.
- **Ilmu khas** (1 jurus pamungkas + 3 jurus dasar).
- **Afinitas elemen:** Pedang/Angin, Api, Air, Kayu, Racun, Darah.
- **Hubungan:** aliansi, netral, rival, musuh bebuyutan (-100 sampai +100).
- **Wilayah:** markas + desa bawahan + tambang Batu Spiritual.
- **Reputasi:** dihormati / ditakuti / dibenci.

### 3.2 Cara Sekte Lahir & Mati
- Lahir: 5+ pendekar berkumpul di satu tempat + ada pemimpin berbakat = sekte baru.
- Pecah: pemimpin mati tanpa pewaris jelas, atau murid kuat memberontak dan bawa pengikut.
- Punah: markas dihancurkan + semua tetua mati + tidak ada murid tersisa.
- Naik: menang turnamen Murim, kuasai 3+ Batu Spiritual, atau punya Grandmaster.

---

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


### 4.4 Tubuh Bela Diri Bawaan (Innate Bodies / Chejil)

**Prinsip: tubuh bawaan itu kutukan dulu, hadiah kemudian.** Di cerita Murim, tubuh spesial bukan bonus stat gratis — biasanya melumpuhkan / membunuh pemiliknya muda, dan baru jadi luar biasa kalau terkendali / sembuh. Game memakai aturan itu: tiap tubuh punya **efek + kelemahan + kelangkaan**, dan **nama yang sama bisa beda mekanik tiap karya** — jadi GDD ini selalu menulis karya sumbernya.

| Tubuh Bawaan | Efek | Kelemahan / Harga | Kelangkaan di game* | Contoh terkenal |
|---|---|---|---|---|
| **Tubuh Racun Malapetaka (Woeful / Calamity Poison Body, 厄难毒体)** | Makan racun → jadi Poison Qi, makin kuat makin tajam racunnya, tanpa latihan panjang | Harus terus makan racun untuk hidup; racun menumpuk, garis 7 warna merambat ke jantung → letusan membunuh semua makhluk dalam 1.000 km; sentuhan membunuh | Sangat langka | Xiao Yi Xian — *Battle Through the Heavens* |
| **Tubuh Sepuluh Ribu Racun (Ten Thousand Poison Body, 만독지체)** | Tubuh jadi penuntun obat; simpan racun/serangga, lepas Qi racun level 10, korosi; kekuatan tembus gunung kecil | Hidup sehari-hari dengan racun/serangga merayap di tubuh; tidak terkendali = meracuni orang lain / diri sendiri | Langka, di versi ini **dilatih, bukan bawaan lahir** | Guyang Gyeong — *Invincible Mumu*; Deng Jiuqing — *Martial Arts Peak* |
| **Tubuh Yin Ekstrem (Extreme Yin Body, 극음지체)** | Yin dingin / bulan; serap & simpan Yin sekitar, meridian aktif sejak kecil, kalau terkendali membekukan sekitar, "mulai dari level 50" | >80% meridian tersumbat (→ Meridian Yin Sembilan Terputus), sakit berkepanjangan, mati muda; tidak bisa pakai energi Yang | Sangat langka | Kamael, Seohwa — *Ending Maker* |
| **Tubuh Yang Ekstrem (Extreme Yang Body, 극양지체)** | Yang panas / matahari; energi meluap seperti matahari, langit-langit tinggi | Tidak sakit berkepanjangan, tapi meluap tak terkendali: demam, cacat tubuh, tidak bisa hidup normal; tidak bisa pakai energi Yin | Sangat langka | Landius — *Ending Maker* |
| **Tubuh Yin-Yang (Yin-Yang Body, 음양지체)** | Bisa pakai Yin Ekstrem (kegelapan/es) DAN Yang Ekstrem (cahaya/api) sekaligus | Kebangkitan bisa menghancurkan keseimbangan tubuh; pemula hanya bisa bergantian, bukan menggabung | Lebih langka dari keduanya | Jude Bayer — *Ending Maker* |
| **Meridian Yin Sembilan Terputus (Nine Yin Severed Meridians, 구음절맥)** | Yin terlalu kuat → meridian tersumbat di 1–9 tempat; **kalau sembuh**, dirumorkan teknik dewa, Body Rebirth | Qi tidak bersirkulasi, tubuh/jiwa tidak tumbuh, perlahan hancur; tidak bisa belajar bela diri dengan benar; disebut "terkutuk" | 1 per generasi; Nine-Yin paling berat | Jude Bayer (sembuh), Seonu So-Seol (Nine-Yin), Lee Shi-Woon (Three-Yin) — *The Breaker* |
| **Tubuh Bela Diri Surgawi (Heavenly Martial Body, 천무지체 Cheonmujiche)** | "Penjelmaan bela diri dari langit"; jenius 1 bulan → 1 minggu (orang biasa 10 tahun → 1 bulan); satu-satunya tubuh yang bisa mencapai puncak Ninth Heaven's Nine Doors | Tidak ada kelemahan stat langsung di sumber — harganya naratif: semua orang mau merekrut / membunuh pemiliknya | Hanya beberapa dalam sejarah manusia | Jude Bayer — *Ending Maker* |
| **Tubuh Suci / Divine Body** | Kekuatan luar biasa, stamina nyaris tanpa batas, potensi sainthood+ | Mahal luar biasa untuk "diberi makan" (10–100× sumber daya normal); diburu / direkrut; kesengsaraan naik realm lebih berat | 1 per generasi | Ye Fan, Ancient Desolation Sacred Body — *Shrouding the Heavens* |
| **Tulang Tertinggi (Supreme Bone, 지존골)** | Satu tulang dada membawa teknik bawaan sendiri | Tulang bisa **dicuri** — dan terkenal dicuri; kehilangan nyaris fatal saat bayi | Unik per era | Shi Hao — *Perfect World* |
| **Tubuh Naga Ilahi / Tulang Naga (Divine Dragon Body)** | Tahan senjata kaisar, regenerasi instan, darah seperti lava, raungan naga hancurkan formasi | Energi naga ganas tak terkendali → risiko berubah jadi naga & kehilangan kesadaran/diri | Grade dewa tertinggi, sangat sedikit | Wang Yanran |
| **Tulang Pedang / Tubuh Pedang (Sword Bone)** | Tulang adalah pedang; afinitas pedang bawaan, teknik pedang dipelajari sekilas | Di beberapa karya ini keadaan terlatih, bukan bawaan — cek per karya | Langka | Trope; kesatuan pedang-tubuh Cheongmyeong itu terlatih — *Mount Hua* |
| **Tubuh Es / Tubuh Api (Ice / Fire Body)** | Es: kebal dingin, hasilkan es, Qi padat & stabil. Api: teknik api nyaris gratis, vitalitas tanpa akhir | Es: rapuh vs pukulan berat, membeku dari dalam tanpa Yang. Api: demam, amarah, teknik air mustahil | Langka | Seohwa (Yin Ekstrem); Landius (matahari) |
| **Tubuh Yin Murni (Pure Yin Body, 순음체)** | Fisik supreme, lawan Pure Yang; transformasi setelah selamat dari Nine Yin melewati umur 18 | Harus selamat sampai 18; sebelumnya sakit / bencana | Supreme, lebih langka dari Heavenly Spirit Root | Xiaohei |
| **Tubuh Roh Darah (Blood Spirit Body, 혈령체)** | Fisik tempur bawaan, "fisik tak bisa dihancurkan", kekuatan Blood Spirit besar | Kekuatan belum berkembang / harus dibangkitkan | Sangat spesial, jarang sekali | Ling Juntian |
| **Tubuh Vajra / Diamond (金刚不坏体)** | Nyaris tak bisa dihancurkan; api tak membakar, air tak menenggelamkan | Di daftar generik: tidak bisa pakai Qi eksternal; di sumber klasik ini **pencapaian terlatih, bukan bawaan lahir** | Dicapai, bukan lahir | Mumu (perbandingan) — *Invincible Mumu* |
| **Tubuh Chaos (混沌体)** | Serba bisa: serap / harmoniskan semua energi, tanpa kelemahan elemen | Paling langka & paling mahal untuk diberi makan | Paling langka | Trope xianxia, tanpa pembawa Murim tunggal yang terverifikasi |

*Kelangkaan di game = tuning spawn, bukan klaim kanon. Contoh tuning awal: Tubuh Racun 1/5.000 kelahiran, Yin/Yang Ekstrem 1/20.000, Nine Yin 1/50.000, Heavenly Martial 1/100.000. Angka ini bisa diubah saat playtest.

**Aturan game untuk tubuh bawaan:**
1. **Tubuh bawaan didapat saat lahir (roll saat NPC lahir), bukan dibeli.** Pengecualian: Ten Thousand Poison Body versi *Mumu* & Vajra adalah hasil latihan / kultivasi — di game itu jalur kultivasi racun / tubuh baja, bukan roll lahir.
2. **"Thousand Poison" vs "Ten Thousand Poison" jangan dibuat tier terpisah tanpa sumber** — riset tidak menemukan sumber yang membedakan keduanya sebagai tier dalam karya yang sama. Di game, pakai satu nama: **Tubuh Sepuluh Ribu Racun**, dengan varian Malapetaka sebagai versi bawaan lahirnya.
3. **Obat / penyembuhan ada di dunia:** Nine Yin bisa sembuh lewat Sun and Moon Divine Pill + Art of Black Heaven (*The Breaker*), atau Extreme Yang Physique sebagai penawarnya. Sembuh → Body Rebirth → lompat realm. Ini jadi quest / event langka di game.
4. **Tubuh langka = beacon.** Sekte merekrut, kultivator iblis memanen, rival membunuh sebelum dewasa. Saat tubuh langka terungkap, muncul event "reveal" di Story Log.
5. **Tubuh memengaruhi Qi, bukan cuma stat:** Racun → Poison Qi (korosif, area denial), Yin → dingin/es/jiwa, Yang → panas/api/ledakan, Pedang → Sword Qi di tulang, Naga → energi naga ganas + meter kehilangan kendali (berserk).
6. **Umur:** Yin / Nine Yin yang tak terkendali mati muda. Jangan pakai klaim forum 300–500 tahun untuk Yin Ekstrem — tidak terverifikasi di riset.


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

## 5. Gameplay — Kekuatan Dewa (God Powers)

Toolbar bawah, dikelompokkan. Semua pakai Energi Dewa.

### 5.1 Penciptaan
- Spawn Manusia, Spawn Pendekar Berbakat, Spawn Sekte
- Spawn Hewan Spiritual (Harimau Putih, Burung Phoenix kecil, Kura-kura Raksasa)
- Spawn Hantu / Iblis / Spirit (lihat Bab 2.3 — bukan ras, tapi entitas murim)
- Tanam Tanaman Obat, Batu Spiritual, Pohon Bambu Suci

### 5.2 Alam
- Hujan, Badai Petir, Gempa, Gunung, Sungai, Hutan
- Musim Paksa, Gerhana (Qi iblis naik)

### 5.3 Berkah & Kutukan
- Berkah Qi (kultivasi x3 selama 1 tahun)
- Kesengsaraan Langit (petir ke 1 pendekar — uji naik realm)
- Racun / Wabah, Kutukan Kelemahan, Berkah Panjang Umur
- Bisikan Dewa (ubah sifat 1 NPC: jadi ambisius / setia)

### 5.4 Perang & Politik
- Provokasi (bikin 2 sekte bermusuhan)
- Aliansi Paksa, Gencatan Senjata
- Invasi Kultus Iblis, Turnamen Murim (event 5 tahun sekali)
- Assassin (kirim pembunuh bayaran ke pemimpin sekte)

### 5.5 Waktu & Dunia
- Pause, 1x / 2x / 5x, Hujan Meteor (reset sebagian dunia), Dunia Baru (generate ulang)

---

## 6. Sistem Pendukung

### 6.1 Ekonomi & Sumber Daya
- Makanan, Kayu, Besi, Batu Spiritual, Pil Obat, Senjata.
- Desa → hasilkan makanan. Tambang → Batu Spiritual. Sekte → buat pil & senjata.
- Perdagangan antar desa/sekte otomatis kalau hubungan baik.

### 6.2 Perang Sekte
- Pemicu: dendam, rebutan Batu Spiritual, perebutan wilayah, provokasi dewa.
- Skala: duel 1v1 → pertempuran kecil → Perang Besar (100+ pendekar).
- Hasil: wilayah pindah, sekte punah, pemimpin baru, legenda lahir.

### 6.3 Turnamen Murim (Event)
- Tiap 5 tahun, semua sekte kirim jagoan terbaik.
- Pemenang dapat gelar **"Pedang No. 1 Murim"** + Batu Spiritual + reputasi sekte +50.

### 6.4 Hewan Spiritual, Hantu / Iblis, & Bencana Alam
- Hewan spiritual bisa dijinakkan jadi tunggangan / penjaga sekte.
- Hantu muncul dari kematian penuh dendam — meneror desa sampai dimurnikan / diusir pendekar kuat.
- Iblis / setan muncul dari retakan alam iblis, ritual sesat, atau kerasukan — pemicu Invasi Iblis.
- Spirit / roh alam memberi berkah Qi kalau dihormati, kutukan kalau diganggu.
- Bencana: banjir, kebakaran hutan, wabah, gempa — bisa dipicu dewa atau alami.

---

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

## 10. Teknologi — Godot 4

- **Engine:** Godot 4.4 (stable), GDScript.
- **Renderer:** Mobile (Vulkan Mobile / Compatibility OpenGL) — pilih Compatibility untuk HP lama.
- **Struktur project:**
```
Murim-WorldBox/
  project.godot
  docs/GAME_DESIGN.md
  scenes/
    main.tscn            # scene utama dunia
    npc/pendekar.tscn
    world/terrain.tscn
    ui/hud.tscn
  scripts/
    core/   # GameManager, TimeManager, DivineEnergy
    world/  # WorldGenerator, Terrain, Biome
    npc/    # Pendekar, AI, Cultivation, Combat
    sect/   # Sekte, Diplomacy, War
    powers/ # GodPowers
    ui/     # HUD, Panels
  assets/
    models/ # low-poly .glb dari Blender
    textures/
    audio/
```
- **Simulasi:** tick-based, bukan per-frame untuk semua NPC. NPC update bergiliran (misal 50 NPC per frame) biar enteng.
- **Save/Load:** save dunia ke file JSON/binary Godot, autosave tiap 5 tahun game.
- **Export Android:** Godot Android export preset, target SDK terbaru, APK/AAB.

---

## 11. MVP & Roadmap

### Fase 0 — Prototype (Minggu 1–2)
- [ ] Project Godot jalan, terrain 3D + kamera orbit
- [ ] Spawn 20 NPC jalan-jalan, kultivasi duduk
- [ ] 1 power: Spawn Manusia

### Fase 1 — Core Loop (Minggu 3–6)
- [ ] World gen + bioma + Qi
- [ ] NPC lifecycle: lahir, kerja, latihan, mati
- [ ] Realm 1–3 + Kesengsaraan Langit sederhana
- [ ] 5 power dasar + Energi Dewa + kontrol waktu

### Fase 2 — Sekte (Minggu 7–10)
- [ ] Sistem sekte: lahir, pemimpin, murid, wilayah
- [ ] Diplomasi + dendam + aliansi
- [ ] Turnamen Murim pertama

### Fase 3 — Perang & Cerita (Minggu 11–14)
- [ ] Perang sekte skala besar + AI perang
- [ ] Story Log + event penting
- [ ] Hewan spiritual + Batu Spiritual

### Fase 4 — Polish & Rilis (Minggu 15–18)
- [ ] Animasi duel lengkap + efek Qi
- [ ] Optimasi RAM 6 GB, test 300 NPC
- [ ] Tutorial, save/load, setting, rilis Play Store (closed test)

**Definisi "selesai MVP":** pemain bisa main 30 menit, spawn sekte, lihat 1 pendekar naik ke Master, dan 1 perang sekte pecah — tanpa crash di HP RAM 6 GB.

---

## 12. Aturan Desain (Design Pillars)

1. **Cerita muncul dari sistem, bukan skrip.** Jangan tulis cerita linear.
2. **Dewa itu kuat, tapi tidak mahakuasa.** Energi Dewa terbatas.
3. **Setiap pendekar bisa jadi legenda.** Jangan ada NPC yang "cuma figuran".
4. **Kelihatan, bukan cuma angka.** Naik realm harus kelihatan dari aura & animasi.
5. **Enteng dulu, cakep kemudian.** Kalau 300 NPC bikin lag, kurangi efek — jangan kurangi NPC.

---

## 13. Hal yang TIDAK Dilakukan di v1

- Multiplayer / online — v1 full offline single-player.
- Gacha / pay-to-win — tidak ada.
- Cerita utama linear — tidak ada.
- Grafis realistis — sengaja stylized low-poly.
- Suara voice acting — cukup musik + SFX.

---

*Dokumen ini hidup — update tiap kali ada keputusan desain baru. Keputusan terakhir (v1.3): Godot 4, 3D low-poly, Android RAM 6 GB+, tema Murim, peta kanonik Jungwon, ras manusia saja, angka & balance di Bab 4.5.*
