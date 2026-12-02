# ============================================================
# Murim-WorldBox Godot 2D — data/tools.gd
# Daftar alat dewa. Disalin dari murim-pixel/src/tools/tools.ts
# (TOOLS, 27 alat — BUKAN 34; lihat catatan di bawah).
# Web TIDAK PUNYA sistem biaya/mana: semua alat gratis, yang ada
# hanya cooldown antar-klik untuk alat diskret (discreteCd di
# applyTool, milidetik). Kolom "cost" di sini = 0 untuk semua
# (disiapkan untuk Fase 2 bila GDD menambahkan biaya mana/karma),
# "cooldown_ms" = discreteCd web (0 = alat kuas kontinu, bisa
# diseret tanpa jeda). "fase1" = 5 alat Fase 1 (PORT_SPEC §10).
# Deskripsi = teks desc web tanpa tag HTML.
# File ini data murni (const saja, tanpa logika). Format dict/
# array sengaja generik supaya 22 alat non-Fase 1 tinggal
# diaktifkan (fase1 = true) tanpa mengubah struktur.
# ============================================================
class_name MurimTools

## Kategori: terrain (alam), life (kehidupan), power (kekuatan).
## brush_default = 1 (web: brushR awal 1).
const BRUSH_DEFAULT: int = 1

## id, nama, ikon (emoji, dipakai tombol HUD), kategori, cost,
## cooldown_ms antar-klik (alat diskret), deskripsi, fase1.
const TOOLS: Array = [
	{"id": "land", "nama": "Daratan", "ikon": "🌱", "kategori": "terrain", "cost": 0, "cooldown_ms": 0, "deskripsi": "Ubah laut jadi tanah subur tempat makhluk bisa hidup.", "fase1": false},
	{"id": "ocean", "nama": "Laut", "ikon": "🌊", "kategori": "terrain", "cost": 0, "cooldown_ms": 0, "deskripsi": "Tenggelamkan tanah jadi lautan. Makhluk di dalamnya bisa tenggelam!", "fase1": false},
	{"id": "sand", "nama": "Pasir", "ikon": "🏖️", "kategori": "terrain", "cost": 0, "cooldown_ms": 0, "deskripsi": "Hamparkan pantai / gurun pasir.", "fase1": false},
	{"id": "forest", "nama": "Hutan", "ikon": "🌲", "kategori": "terrain", "cost": 0, "cooldown_ms": 0, "deskripsi": "Tanam Hutan Bambu yang lebat, sumber makanan & tempat bertapa para pendekar.", "fase1": false},
	{"id": "mountain", "nama": "Gunung", "ikon": "⛰️", "kategori": "terrain", "cost": 0, "cooldown_ms": 0, "deskripsi": "Angkat Gunung Suci yang tinggi, tempat Qi langit dan bumi berkumpul.", "fase1": false},
	{"id": "snow", "nama": "Salju", "ikon": "❄️", "kategori": "terrain", "cost": 0, "cooldown_ms": 0, "deskripsi": "Bekukan tanah jadi tundra bersalju.", "fase1": false},
	{"id": "manusia", "nama": "Manusia", "ikon": "🧑", "kategori": "life", "cost": 0, "cooldown_ms": 260, "deskripsi": "Serba bisa, cepat beranak, rajin mendirikan perguruan.", "fase1": true},
	{"id": "pendekar", "nama": "Pendekar Berbakat", "ikon": "🧘", "kategori": "life", "cost": 0, "cooldown_ms": 260, "deskripsi": "Lahirkan satu manusia berbakat tinggi (4-5 bintang) yang siap berkultivasi menuju realm tinggi.", "fase1": true},
	{"id": "domba", "nama": "Domba", "ikon": "🐑", "kategori": "life", "cost": 0, "cooldown_ms": 260, "deskripsi": "Hewan jinak pemakan rumput. Makanan berjalan bagi serigala.", "fase1": false},
	{"id": "serigala", "nama": "Serigala", "ikon": "🐺", "kategori": "life", "cost": 0, "cooldown_ms": 260, "deskripsi": "Predator cepat yang memangsa domba dan makhluk lemah.", "fase1": false},
	{"id": "rain", "nama": "Hujan", "ikon": "🌧️", "kategori": "power", "cost": 0, "cooldown_ms": 0, "deskripsi": "Padamkan api, hijaukan pasir, dan tumbuhkan hutan baru.", "fase1": true},
	{"id": "lightning", "nama": "Kesengsaraan Langit", "ikon": "⚡", "kategori": "power", "cost": 0, "cooldown_ms": 200, "deskripsi": "Sambar satu titik dengan petir surgawi! Membunuh makhluk di dekatnya dan bisa memicu kebakaran — ujian langit bagi yang hendak naik realm.", "fase1": true},
	{"id": "fire", "nama": "Api", "ikon": "🔥", "kategori": "power", "cost": 0, "cooldown_ms": 0, "deskripsi": "Bakar hutan & padang. Api menjalar sendiri — hati-hati perguruanmu ikut hangus.", "fase1": false},
	{"id": "meteor", "nama": "Hujan Meteor", "ikon": "☄️", "kategori": "power", "cost": 0, "cooldown_ms": 350, "deskripsi": "Jatuhkan batu angkasa: kawah besar, semua di sekitarnya musnah.", "fase1": false},
	{"id": "bomb", "nama": "Bom", "ikon": "💣", "kategori": "power", "cost": 0, "cooldown_ms": 450, "deskripsi": "Ledakan raksasa yang meratakan tanah, gunung, dan peradaban.", "fase1": false},
	{"id": "bless", "nama": "Berkah Qi", "ikon": "✨", "kategori": "power", "cost": 0, "cooldown_ms": 0, "deskripsi": "Alirkan Qi murni: sembuhkan, kenyangkan, dan suburkan tanah di area yang dipilih.", "fase1": true},
	{"id": "plague", "nama": "Racun", "ikon": "☠️", "kategori": "power", "cost": 0, "cooldown_ms": 300, "deskripsi": "Sebarkan racun mematikan ke makhluk di area sasaran.", "fase1": false},
	{"id": "inspect", "nama": "Inspeksi", "ikon": "🔍", "kategori": "power", "cost": 0, "cooldown_ms": 0, "deskripsi": "Klik titik mana pun untuk melihat jenis tanah, makhluk, dan perguruan di sana.", "fase1": false},
	{"id": "gempa", "nama": "Gempa", "ikon": "🫨", "kategori": "power", "cost": 0, "cooldown_ms": 400, "deskripsi": "Guncang wilayah: rumah rubuh, makhluk terluka. (Fase 6 web)", "fase1": false},
	{"id": "tornado", "nama": "Tornado", "ikon": "🌪️", "kategori": "power", "cost": 0, "cooldown_ms": 400, "deskripsi": "Lepaskan angin puting beliung yang bergerak merusak. (Fase 6 web)", "fase1": false},
	{"id": "banjir", "nama": "Banjir", "ikon": "🌊", "kategori": "power", "cost": 0, "cooldown_ms": 0, "deskripsi": "Rendam dataran di area sasaran selama beberapa bulan. (Fase 6 web)", "fase1": false},
	{"id": "benih", "nama": "Benih", "ikon": "🌱", "kategori": "power", "cost": 0, "cooldown_ms": 0, "deskripsi": "Suburkan tanah: pasir jadi rumput, rumput jadi hutan, dan kehidupan kecil muncul. (Fase 6 web)", "fase1": false},
	{"id": "ilham", "nama": "Ilham", "ikon": "💡", "kategori": "power", "cost": 0, "cooldown_ms": 300, "deskripsi": "Beri +100 poin riset ke budaya permukiman di area sasaran. (Fase 6 web)", "fase1": false},
	{"id": "wahyu", "nama": "Wahyu", "ikon": "📜", "kategori": "power", "cost": 0, "cooldown_ms": 300, "deskripsi": "Turunkan wahyu: picu lahirnya agama di permukiman terdekat. (Fase 6 web)", "fase1": false},
	{"id": "damaikan", "nama": "Gencatan Senjata", "ikon": "🕊️", "kategori": "power", "cost": 0, "cooldown_ms": 300, "deskripsi": "Akhiri perang antar-aliansi di area sasaran. (Fase 6 web)", "fase1": false},
	{"id": "adu", "nama": "Provokasi", "ikon": "😈", "kategori": "power", "cost": 0, "cooldown_ms": 300, "deskripsi": "Hasut dua aliansi terdekat: opini mereka anjlok dan bisa pecah perang. (Fase 6 web)", "fase1": false},
	{"id": "era", "nama": "Pilih Era", "ikon": "🕰️", "kategori": "power", "cost": 0, "cooldown_ms": 300, "deskripsi": "Klik untuk memajukan dunia ke era berikutnya sekarang juga. (Fase 6 web)", "fase1": false},
]

## CATATAN JUMLAH: header tools.ts web menulis "26 alat", tugas
## port menulis "34 tool" (angka itu dari GWB asli: 11 spesies,
## 44 role, 41 ability, 34 god power — hitungan GWB, BUKAN
## Murim Pixel). Yang ADA di TOOLS web Murim Pixel = 27 alat
## (6 terrain + 4 life + 17 power, terhitung satu per satu dari
## array TOOLS). File ini memuat 27 itu — jangan klaim 34.
## 7 alat "hilang" vs GWB tidak pernah ada di Murim Pixel
## (tidak ada di TOOLS web maupun GDD 08).
const TOOL_COUNT: int = 27
const FASE1_TOOL_IDS: Array = ["manusia", "pendekar", "rain", "lightning", "bless"]
