# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 4.4 Tubuh Bela Diri Bawaan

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

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
