# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 3. Sekte (Faksi)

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

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
