# 14. Hukum Fisika & Matematika Dunia Murim

> File ini satu-satunya acuan hukum fisika di game. Kalau ada sistem lain yang butuh gravitasi, angin, hujan, api, atau Qi — pakai rumus di sini, jangan bikin rumus baru sendiri.
>
> Prinsip: **fisika nyata yang disederhanakan.** Bukan simulasi fluida penuh — itu terlalu berat untuk HP RAM 6 GB dengan 300 NPC. Semua rumus di bawah ini murah dihitung per tick, deterministik, dan bisa di-tune di [07-balance-numbers.md](07-balance-numbers.md).

Baca dulu: [02-world-rules.md](02-world-rules.md) (aturan dunia), [03-map-murim.md](03-map-murim.md) (peta & sungai), [07-balance-numbers.md](07-balance-numbers.md) (semua angka tuning).

---

## 14.0 Konstanta Dunia

| Konstanta | Nilai | Keterangan |
|---|---|---|
| Gravitasi `g` | 9,81 m/s² | Sama seperti Bumi, kecuali saat qinggong / Qi |
| Massa udara / densitas udara `ρ` | 1,225 kg/m³ | Di dataran rendah, turun dengan ketinggian |
| Suhu acuan | 15 °C di dataran, turun 6,5 °C per 1.000 m naik | Lihat 14.7 |
| 1 tile peta | 10 m × 10 m | 128 tile = 1.280 m per sisi (skala game, bukan 1:1 China) |
| 1 tahun game | 60 detik di 1x | Lihat [02-world-rules.md](02-world-rules.md) |
| Tick simulasi | 10 tick / detik (0,1 s) | NPC & fisika update bergiliran, bukan tiap frame |

**Aturan implementasi Godot:** jangan pakai `RigidBody3D` untuk 300 NPC — terlalu berat. Pakai `CharacterBody3D` + gravitasi custom di bawah, dan hitung angin / api / Qi di grid tile (bukan per partikel).

---

## 14.1 Gravitasi & Jatuh

Rumus dasar (jatuh bebas, tanpa hambatan udara dulu):

```
v = v0 + g × t
h = h0 + v0 × t − 0,5 × g × t²
```

- `v` = kecepatan (m/s), `t` = waktu (detik), `h` = tinggi (m).
- Kecepatan terminal manusia (dengan hambatan udara): **~53 m/s**. Di atas itu, kecepatan tidak bertambah lagi.
- **Damage jatuh:** aman kalau jatuh < 3 m. Di atas itu:
  ```
  damage = (tinggi_jatuh − 3) × 10 × (1 − reduksi_qinggong)
  ```
  Contoh: jatuh 10 m tanpa qinggong = (10−3)×10 = 70 damage. Pendekar Realm 3+ biasanya selamat, orang biasa bisa mati.

**Qinggong — gravitasi efektif:**
Qinggong bukan terbang, tapi meringankan tubuh. Gravitasi efektif:

```
g_efektif = g × (1 − qinggong)
```

| Realm | qinggong | Efek |
|---|---|---|
| Realm 1–2 | 0 | Lompat normal, tinggi lompat ~0,5 m |
| Realm 3 Houtian | 0,3 | Lompat ~2 m, jatuh pelan |
| Realm 4 Xiantian | 0,6 | Lompat ~5 m, bisa "terbang singkat" / melayang turun |
| Realm 5 Master | 0,8 | Lompat antar atap, jatuh nyaris tanpa damage |
| Realm 6+ | 0,9 | Berlari di atas air / ujung bambu (butuh Qi cukup) |

Rumus tinggi lompat:

```
tinggi_lompat = v_lompat² / (2 × g_efektif)
```

- `v_lompat` dasar manusia = 3 m/s. Master dengan Qi bisa `v_lompat` 8–12 m/s.
- **Biaya Qi:** qinggong pakai Qi per detik: `Qi/detik = 2 + (qinggong × 10)`. Kalau Qi habis, `g_efektif` kembali ke `g` — pendekar jatuh.

**Gunung & ketinggian:** makin tinggi, `g` praktis tetap, tapi udara menipis → lihat 14.2 & 14.7. Tempat tinggi = Qi padat (aturan dunia), bukan karena gravitasi berubah.

---

## 14.2 Angin

Angin adalah **medan vektor** — tiap tile punya arah & kecepatan, berubah pelan dengan waktu & musim.

**Model angin (murah, pakai noise):**
```
angin(tile, t) = angin_dasar(musim) + noise(tile, t) × 5 m/s
```
- Pakai `FastNoiseLite` di Godot, 1 sample per tile per detik (bukan per frame).
- `angin_dasar` per musim: Semi 3 m/s dari timur, Panas 5 m/s dari selatan, Gugur 4 m/s dari barat, Dingin 7 m/s dari utara.
- Kecepatan angin biasa 0–10 m/s, badai 15–25 m/s, topan (event langka) 30+ m/s.

**Pengaruh angin:**
1. **Proyektil (panah, senjata tersembunyi Klan Tang):**
   ```
   simpangan = 0,5 × (angin_lintang / kecepatan_proyektil) × jarak²
   ```
   Angin kencang dari samping bikin panah meleset — master bisa mengkompensasi dengan Teknik tinggi.
2. **Api:** api menyebar searah angin, kecepatan sebar × (1 + angin/10). Lihat 14.4.
3. **Hujan:** hujan miring searah angin, sudut miring = `arctan(angin / kecepatan_jatuh_hujan)`.
4. **Qi:** Qi terbawa angin pelan — awan Qi bergerak 0,5 m/s searah angin. Lihat 14.6.
5. **Terbang / layang:** Realm 4+ yang melayang turun bisa digeser angin: `geser = angin × waktu_melayang`.

**Angin & suara:** tidak disimulasikan — cukup efek visual (pohon bambu bergoyang, debu).

---

## 14.3 Hujan & Air

### Hujan
- **Intensitas hujan `R`** (mm/jam): gerimis 1, hujan sedang 5, hujan deras 20, badai 50+.
- **Peluang hujan per hari:** Semi 30%, Panas 20% (tapi deras), Gugur 25%, Dingin 10% (jadi salju di atas 1.500 m).
- **Efek hujan:**
  - Api padam: lihat 14.4.
  - Tanah jadi lumpur: kecepatan jalan × 0,8, qinggong × 0,9.
  - Qi Air +20% di area hujan (kultivasi air lebih cepat).
  - Sungai naik: level air + `R × 0,01 m/jam`. Kalau level > tanggul → banjir (lihat 14.3 air).
  - Panen: hujan sedang +10% panen, hujan deras −10% (tanaman rusak).

### Air — sungai, danau, banjir
- **Aliran sungai:** kecepatan aliran `v = kemiringan × 5 m/s`, maksimal 8 m/s di jeram, 1 m/s di dataran.
- **Gaya arus pada NPC:**
  ```
  F_arus = 0,5 × ρ_air × v² × luas_tubuh
  ```
  Sederhananya di game: kalau `v > 2 m/s` dan Realm < 3, NPC terseret. Realm 3+ bisa melawan arus dengan Qi.
- **Daya apung:** manusia mengapung kalau bisa berenang / Qi cukup. Tenggelam: HP −5/detik kalau tidak bisa berenang dan Qi habis.
- **Banjir:** air naik 0,1 m per jam hujan deras. Desa di dataran rendah kebanjiran kalau tidak ada tanggul. Dewa bisa buat tanggul / alihkan sungai (power Alam).

---

## 14.4 Api

Api butuh 3 hal (segitiga api): **bahan bakar + oksigen + panas**. Hilang satu, api padam.

**Penyebaran api (per tile, per detik):**
```
peluang_menyebar = dasar(0,05) × kekeringan × (1 + angin/10) × bahan_bakar
```
- `kekeringan`: 0,5 saat hujan, 1,0 normal, 2,0 saat musim panas kering.
- `bahan_bakar`: kayu/bambu 1,0, rumput kering 1,5, batu 0, air 0.
- Api menyebar ke tile tetangga searah angin dulu.

**Damage api:**
```
damage/detik = 10 + suhu_api/100
```
- Api biasa (obor, kebakaran hutan): 15/detik. Api Qi (teknik api): 30/detik + efek bakar 5 detik.
- **Padam:** hujan deras padamkan api dalam 5 detik, air (sungai/danau) padamkan instan, Qi Air Realm 3+ bisa padamkan api biasa.

**Asap:** api besar hasilkan asap — jarak pandang −50% di area asap, NPC batuk (Stamina −2/detik). Tidak dihitung per partikel, cukup zona asap per tile.

**Api & kultivasi:** teknik api (Klan / sekte api) damage-nya pakai rumus di atas + bonus Qi. Lawannya: teknik air / es mengurangi damage api 50%.

---

## 14.5 Petir & Kesengsaraan Langit

- **Petir alam:** saat badai, peluang sambaran per menit = `0,01 × ketinggian_tile`. Puncak gunung & pohon tinggi lebih sering disambar.
- **Damage petir:** 100 damage instan + stun 2 detik. Baju besi logam +50% damage (konduktor).
- **Kesengsaraan Langit (naik Realm 4+):** bukan petir acak — ini ujian.
  ```
  jumlah_sambaran = Realm_baru − 2
  damage_per_sambaran = 50 + Realm_baru × 20
  ```
  Contoh: naik ke Realm 5 Master = 3 sambaran × 150 damage. Pendekar harus punya HP + pertahanan + pil obat cukup, atau mati. Kalau selamat, aura berubah (lihat [05-cultivation-npc.md](05-cultivation-npc.md)).
- **Penangkal petir:** Batu Spiritual & pagoda tinggi menarik petir — bisa dipakai sebagai jebakan / pelindung.

---

## 14.6 Qi — Fisika Energi Dalam

Qi diperlakukan sebagai **medan skalar** di grid tile — seperti suhu, bukan seperti benda.

**Difusi Qi (versi diskrit, per detik):**
```
Qi_baru(tile) = Qi_lama(tile) + D × (rata-rata_Qi_tetangga − Qi_lama(tile)) + sumber − pemakaian
```
- `D` (koefisien difusi) = 0,1 — Qi menyebar pelan, tidak instan ke seluruh peta.
- **Sumber Qi:** Batu Spiritual +50/detik, puncak gunung +10/detik, hutan bambu +5/detik, sungai +3/detik, malam bulan purnama +5/detik.
- **Pemakaian Qi:** tiap NPC yang kultivasi menyerap Qi dari tile-nya. Kalau banyak NPC di satu tile, Qi di situ menipis — ini yang bikin rebutan tempat kultivasi bagus.
- **Kepadatan Qi per tempat:**
  ```
  Qi(tile) = dasar(10) + tinggi×0,02 + dekat_air(5) + dekat_Batu_Spiritual(50) + musim
  ```
  Contoh: puncak Gunung Hua (2.154 m) + dekat Batu Spiritual = Qi sangat padat → kultivasi 3× lebih cepat.

**Qi & tubuh bawaan:** lihat [06-innate-bodies.md](06-innate-bodies.md) — Racun → Poison Qi (korosif), Yin → Qi dingin, Yang → Qi panas, Pedang → Sword Qi. Qi yang berbeda tidak bercampur sembarangan — Yin + Yang yang tidak seimbang bisa meledak (damage area).

**Qi & jarak:** teknik Qi (tebasan Qi, telapak Qi) melemah dengan jarak:
```
damage_jarak = damage_dasar / (1 + jarak/10)
```
Tebasan Qi Master di jarak 10 m = setengah damage. Di jarak 30 m = seperempat.

---

## 14.7 Suhu, Musim & Ketinggian

```
suhu(tile) = suhu_dasar(musim) − ketinggian × 0,0065 − lintang_utara × 0,5
```
- `suhu_dasar`: Semi 20 °C, Panas 30 °C, Gugur 18 °C, Dingin 0 °C.
- Turun 6,5 °C per 1.000 m — puncak Kunlun / Changbai selalu dingin / bersalju.
- **Efek suhu:**
  - Di bawah 0 °C: air membeku, NPC tanpa baju hangat Stamina −1/detik, teknik es +20%.
  - Di atas 35 °C: NPC Stamina −1/detik, teknik api +20%, kebakaran lebih mudah menyebar.
  - Tanaman: tumbuh optimal 15–25 °C. Di luar itu panen turun.

**Salju:** di atas 1.500 m saat musim dingin, hujan jadi salju. Salju menumpuk 0,05 m/jam, melambatkan jalan × 0,7, tapi Qi dingin +30% (bagus untuk kultivasi Yin / es).

---

## 14.8 Fisika Pertarungan

**Energi kinetik tebasan / pukulan:**
```
E = 0,5 × m × v²
damage ≈ E / 100 × (1 + bonus_Qi) × (1 − pertahanan_musuh)
```
- `m` = massa senjata + lengan (pedang ~1 kg, tombak ~2 kg, tinju ~0,5 kg efektif).
- `v` = kecepatan tebasan — pendekar cepat (Kecepatan tinggi) damage-nya naik kuadrat, bukan linear. Ini yang bikin Master beda jauh dari murid.
- **Momentum:** `p = m × v`. Serangan berat (tombak, palu) susah diblok — blok berhasil hanya kalau Pertahanan > momentum serangan.

**Blok & parry:**
```
peluang_parry = 0,3 + (Teknik_penyerang − Teknik_p bertahan) × 0,02
```
Dibatasi 0,05–0,95. Parry berhasil = damage 0 + musuh stagger 0,5 detik.

**Jatuh & terpental:** serangan Master bisa melempar musuh:
```
jarak_terpental = (damage − pertahanan) / 20 meter
```
Maksimal 10 m. Terpental ke dinding / jurang = damage tambahan.

**Darah & luka:** tidak ada simulasi darah per partikel — cukup status: Luka Ringan / Berat / Kritis, dan HP regen `1 + Realm` per detik saat tidak bertarung.

---

## 14.9 Cahaya, Suara & Jarak Pandang

- **Siang/malam:** matahari terbit 06:00, terbenam 18:00 (waktu game). Malam: jarak pandang NPC −30%, kultivasi malam (Qi bulan) +10%.
- **Jarak pandang NPC:** `20 + Persepsi × 2` meter. Kabut / asap / hujan deras kurangi 50%.
- **Suara:** tidak disimulasikan per desibel — cukup radius: teriakan terdengar 50 m, denting pedang 30 m, ledakan Qi 100 m. NPC dalam radius itu bisa bereaksi (datang / kabur).

---

## 14.10 Yang TIDAK Disimulasikan (Sengaja)

Supaya enteng di HP:
- **Tidak ada** simulasi fluida penuh (air, asap, api per partikel).
- **Tidak ada** deformasi terrain real-time (gunung dibuat dewa itu instan, bukan erosi).
- **Tidak ada** simulasi cuaca global per awan — cuaca per wilayah (provinsi) saja.
- **Tidak ada** fisika RigidBody untuk NPC massal — pakai CharacterBody + rumus di atas.
- **Tidak ada** perhitungan suhu per NPC per detik — suhu dihitung per tile, NPC hanya baca tile-nya.

Kalau ada yang mau nambah fisika baru, tulis dulu rumusnya di file ini + biaya performanya, baru implementasi.

---

*Sumber rumus: fisika dasar (gravitasi, kinematika, difusi) + analogi China historis untuk perjalanan & cuaca. Angka tuning di file ini boleh diubah saat playtest — update juga [07-balance-numbers.md](07-balance-numbers.md).*
