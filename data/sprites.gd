# ============================================================
# Murim-WorldBox Godot 2D — data/sprites.gd
# Sprite pixel Murim. Disalin dari:
#   murim-pixel/src/render/murim-sprites.ts (grid 16x16 pendekar
#     + tile, palet sekte, aura realm) dan
#   murim-pixel/src/render/palette.ts (PAL_*),
#   murim-pixel/src/render/objects.ts (paintHouse, rumah 15x14),
#   murim-pixel/src/world/tiles.ts (TILE_COLORS, warna dasar 8px).
# Grid pendekar + tile DISALIN PERSIS (karakter per karakter).
# Grid rumah TIDAK ADA sebagai string di web — rumah web digambar
# prosedural lewat paintHouse() (rect fill). Grid HOUSE_* di sini
# adalah HASIL BAKAR paintHouse yang sama (urutan rect persis,
# diverifikasi baris demi baris): varian 0 pelana, 1 lebar landai,
# 2 pagoda kecil. Bayangan elips semi-transparan di bawah rumah
# TIDAK masuk grid (digambar terpisah oleh renderer bila perlu).
# Semua warna = Color("#rrggbb") agar siap dipakai AtlasTexture.
# File ini data murni (const saja, tanpa logika).
# Aturan pakai: 1 piksel sprite = 1 unit dunia; pendekar dipakai
# crop 14x14 (baris/kolom 1..14, kaki di baris bawah sel);
# TextureFilter Nearest + pixel snap di ProjectSettings (PORT_SPEC §11).
# ============================================================
class_name MurimSprites

## Ukuran sprite atlas (px). Rumah 15x14 (bukan 16x16).
const SIZE: int = 16
const HOUSE_W: int = 15
const HOUSE_H: int = 14

## ---------- Enum tile (core/types.ts + utils.ts) ----------
const TILE_DEEP: int = 0
const TILE_WATER: int = 1
const TILE_SAND: int = 2
const TILE_GRASS: int = 3
const TILE_FOREST: int = 4
const TILE_MOUNT: int = 5
const TILE_SNOW: int = 6
const TILE_NAMES: Array = ["Laut Dalam", "Laut", "Pasir", "Padang Rumput", "Hutan", "Gunung", "Salju"]

## Warna dasar tanah per tile (tiles.ts TILE_COLORS): 3 nuansa
## per tile, dipilih dari shade tile (hash2). Dipakai layer dasar
## 8px; sprite 16x16 di bawah dipakai di layer detail.
const TILE_COLORS: Dictionary = {
	0: [Color("#1d4e89"), Color("#1a467c"), Color("#20548f")],
	1: [Color("#2f7fc4"), Color("#2b76b8"), Color("#3587cf")],
	2: [Color("#e6cf8f"), Color("#dfc584"), Color("#ecd59b")],
	3: [Color("#63b455"), Color("#5cab4e"), Color("#6dbc5d")],
	4: [Color("#3d8a44"), Color("#37803f"), Color("#43934b")],
	5: [Color("#8d8d94"), Color("#83838a"), Color("#97979e")],
	6: [Color("#eef3f6"), Color("#e6edf2"), Color("#f6fafc")],
}

## ---------- Palet material (palette.ts) ----------
## Tiap array: gelap -> terang. Urutan indeks SAMA dengan web.
const PAL_GRASS: Array = [Color("#4d8f3c"), Color("#5aa044"), Color("#66ad4b"), Color("#7cc05a")]
const PAL_LEAF: Array = [Color("#2f6b34"), Color("#418a3d"), Color("#5cab48"), Color("#86c95a")]
const PAL_LEAF_ORANGE: Array = [Color("#8a5a24"), Color("#b07a2c"), Color("#cf9a3a"), Color("#e6bb55")]
const PAL_TRUNK: Array = [Color("#4a3426"), Color("#6b4c33"), Color("#8c6a47")]
const PAL_DIRT: Array = [Color("#5e4128"), Color("#7d5836"), Color("#9c7248")]
const PAL_SAND: Array = [Color("#c9a85f"), Color("#dcc075"), Color("#ead48d"), Color("#f5e6ad")]
const PAL_WATER: Array = [Color("#17437a"), Color("#2261a3"), Color("#2f80c2"), Color("#52a6d6"), Color("#8fd0e3")]
const PAL_ROCK: Array = [Color("#4f525b"), Color("#6c7079"), Color("#8e929b"), Color("#b8bcc4")]
const PAL_SNOW: Array = [Color("#b9cde0"), Color("#d8e6f0"), Color("#eef5fa"), Color("#ffffff")]
const PAL_FLOWER: Array = [Color("#f2f5f7"), Color("#e86a92"), Color("#ffd94d"), Color("#e0483e")]
const PAL_SAND_WET: Color = Color("#b28c4e")

## ---------- Sekte pendekar (murim-sprites.ts) ----------
## Urutan = MURIM_SECT_NAMES. Varian sekte entitas: hash nama desa
## + warna desa (murimHashStr, h*31+c) % 5; gelandangan dari nama;
## tanpa keduanya -> Umum (4).
const SECT_NAMES: Array = ["Shaolin", "Wudang", "Huashan", "Emei", "Umum"]
## Tiap sekte: robe, robeD (gelap), robeL (terang), sash, band.
const SECT_PALS: Array = [
	{"robe": Color("#e8b93a"), "robeD": Color("#b8932a"), "robeL": Color("#f5d76a"), "sash": Color("#a33b2e"), "band": Color("#d94f30")},
	{"robe": Color("#2e4a7a"), "robeD": Color("#1f3355"), "robeL": Color("#4a6aa0"), "sash": Color("#d8d8d8"), "band": Color("#e8e8e8")},
	{"robe": Color("#e8e6df"), "robeD": Color("#b8b4a8"), "robeL": Color("#ffffff"), "sash": Color("#3a6ea8"), "band": Color("#3a6ea8")},
	{"robe": Color("#3d8a5a"), "robeD": Color("#2a6b42"), "robeL": Color("#5cab7a"), "sash": Color("#e8d94d"), "band": Color("#e8d94d")},
	{"robe": Color("#7a5a3a"), "robeD": Color("#5a4028"), "robeL": Color("#96754e"), "sash": Color("#a33b2e"), "band": Color("#d9c49a")},
]
const MURIM_SKIN: Color = Color("#f2c894")
const MURIM_SKIN_D: Color = Color("#d9a566")
const MURIM_HAIR: Color = Color("#2e2620")
const MURIM_BOOT: Color = Color("#2e2620")
const MURIM_STEEL: Color = Color("#d8dee6")
const MURIM_GOLD: Color = Color("#e9b949")

## ---------- Sprite PENDEKAR 16x16 (satu grid, 5 palet sekte) ----------
## Karakter: '.' transparan, H rambut, K kulit, k kulit bayangan,
## B ikat kepala, E mata, R jubah, r jubah gelap, L jubah terang,
## S selempang, F sepatu. Figur menghadap KANAN, kaki baris 14.
const PENDEKAR_GRID: Array = [
	"................",
	".....HHHHHH.....",
	"....HHHHHHHH....",
	"....HHKKKKHH....",
	"..BBBBBBBBBB....",
	"..B.KKKKKKk.....",
	"....KKKKKEk.....",
	".....KKKKK......",
	"....RRRRRRR.....",
	"...RRRRRRRRR....",
	"...LRRRRRRRr....",
	"...LRRRRRRRr....",
	"...SSSSSSSSS....",
	"....RRRRRRR.....",
	"....FF..FF......",
	"................",
]
## Palet grid pendekar per sekte (indeks = SECT_NAMES).
## H MURIM_HAIR, K MURIM_SKIN, k MURIM_SKIN_D, E #20242a,
## R/r/L/S/B dari SECT_PALS, F MURIM_BOOT.
const PENDEKAR_PALS: Array = [
	{"H": Color("#2e2620"), "K": Color("#f2c894"), "k": Color("#d9a566"), "B": Color("#d94f30"), "E": Color("#20242a"), "R": Color("#e8b93a"), "r": Color("#b8932a"), "L": Color("#f5d76a"), "S": Color("#a33b2e"), "F": Color("#2e2620")},
	{"H": Color("#2e2620"), "K": Color("#f2c894"), "k": Color("#d9a566"), "B": Color("#e8e8e8"), "E": Color("#20242a"), "R": Color("#2e4a7a"), "r": Color("#1f3355"), "L": Color("#4a6aa0"), "S": Color("#d8d8d8"), "F": Color("#2e2620")},
	{"H": Color("#2e2620"), "K": Color("#f2c894"), "k": Color("#d9a566"), "B": Color("#3a6ea8"), "E": Color("#20242a"), "R": Color("#e8e6df"), "r": Color("#b8b4a8"), "L": Color("#ffffff"), "S": Color("#3a6ea8"), "F": Color("#2e2620")},
	{"H": Color("#2e2620"), "K": Color("#f2c894"), "k": Color("#d9a566"), "B": Color("#e8d94d"), "E": Color("#20242a"), "R": Color("#3d8a5a"), "r": Color("#2a6b42"), "L": Color("#5cab7a"), "S": Color("#e8d94d"), "F": Color("#2e2620")},
	{"H": Color("#2e2620"), "K": Color("#f2c894"), "k": Color("#d9a566"), "B": Color("#d9c49a"), "E": Color("#20242a"), "R": Color("#7a5a3a"), "r": Color("#5a4028"), "L": Color("#96754e"), "S": Color("#a33b2e"), "F": Color("#2e2620")},
]

## ---------- Sprite TILE 16x16 (murim-sprites.ts, persis) ----------
## Tiap entri: name, rows (16 string x 16 char), pal (char -> Color).
## tileWater0 / tileWater1 = 2 frame animasi air.
const TILE_SPRITES: Array = [
	{"name": "tile_grass", "rows": [
		"gggggggggggggggg",
		"gggGggggggGggggg",
		"gggggggggggggggg",
		"ggGggggggggggGgg",
		"ggggggggGggggggg",
		"ggggGggggggggggg",
		"ggggggggggggGggg",
		"gggGgggggggggggg",
		"ggggggggggGggggg",
		"gggggggggggggggg",
		"ggGggggGgggggggg",
		"gggggggggggggggg",
		"gggggGggggggGggg",
		"gggggggggggggggg",
		"gggGggggggggGggg",
		"gggggggggggggggg",
	], "pal": {"g": Color("#5aa044"), "G": Color("#7cc05a"), "d": Color("#4d8f3c")}},
	{"name": "tile_water0", "rows": [
		"wwwwwwwwwwwwwwww",
		"wwWwwwwwwwwwwwww",
		"wwwwwwwwwwWwwwww",
		"wwwwwwwwwwwwwwww",
		"wwwwWwwwwwwwwwww",
		"wwwwwwwwwwwwWwww",
		"wwwwwwwwwwwwwwww",
		"wwwWwwwwwwWwwwww",
		"wwwwwwwwwwwwwwww",
		"wwwwwwWwwwwwwwww",
		"wwwwwwwwwwwwwwww",
		"wwwwWwwwwwwwWwww",
		"wwwwwwwwwwwwwwww",
		"wwWwwwwwwwwwwwww",
		"wwwwwwwwWwwwwwww",
		"wwwwwwwwwwwwwwww",
	], "pal": {"w": Color("#2f80c2"), "W": Color("#8fd0e3"), "s": Color("#52a6d6")}},
	{"name": "tile_water1", "rows": [
		"wwwwwwwwwwwwwwww",
		"wwwwwwWwwwwwwwww",
		"wwWwwwwwwwwwwwww",
		"wwwwwwwwwwwwwwww",
		"wwwwwwwwWwwwwwww",
		"wwWwwwwwwwwwwwww",
		"wwwwwwwwwwwwwwww",
		"wwwwwwwWwwwwWwww",
		"wwwwwwwwwwwwwwww",
		"wwwWwwwwwwwwwwww",
		"wwwwwwwwwwWwwwww",
		"wwwwwwwwwwwwWwww",
		"wwwwwwwwwwwwwwww",
		"wwwwwwWwwwwwwwww",
		"wwWwwwwwwwwWwwww",
		"wwwwwwwwwwwwwwww",
	], "pal": {"w": Color("#2f80c2"), "W": Color("#8fd0e3"), "s": Color("#52a6d6")}},
	{"name": "tile_sand", "rows": [
		"ssssssssssssssss",
		"ssSssssssssslsss",
		"sssssssssSssssss",
		"ssssslssssssssss",
		"sssSssssssssssss",
		"ssssssssssSsssss",
		"sssslsssssssssss",
		"ssssssssssssSsss",
		"sssSsssssslsssss",
		"ssssssssssssssss",
		"ssssSsssssssssss",
		"ssssssssslssssss",
		"ssSssssssssssSss",
		"ssssssssssssssss",
		"sssssslssssSssss",
		"ssssssssssssssss",
	], "pal": {"s": Color("#dcc075"), "S": Color("#c9a85f"), "l": Color("#f5e6ad")}},
	{"name": "tile_snow", "rows": [
		"ssssssssssssssss",
		"ssssSsssssssssss",
		"ssssssssssSsssss",
		"ssdsssssssssssss",
		"ssssssssSsssssss",
		"ssssssssssssdsss",
		"sssSssssssssssss",
		"ssssssssssssssss",
		"ssssssSsssssssss",
		"sssssssssssdssss",
		"sssSssssssssssss",
		"ssssssssssssSsss",
		"ssssdsssssssssss",
		"ssssssssSsssssss",
		"ssssssssssssssss",
		"ssSssssssssssSss",
	], "pal": {"s": Color("#d8e6f0"), "S": Color("#eef5fa"), "d": Color("#b9cde0")}},
	{"name": "tile_mount", "rows": [
		"......SSSS......",
		".....SSSSSS.....",
		"....SSSSSSSS....",
		"....RRRRRRRR....",
		"...RRRRRRRRRR...",
		"...RLRRRRRRRR...",
		"..RRRLRRRRRRR...",
		"..RRRRRRRRRRR...",
		"..RRLRRRRRRRR...",
		".RRRRRRRRRRRRR..",
		".RRRLRRRRRRRRR..",
		".RRRRRRRRRRRRR..",
		"RRRRRRRRRRRRRRR.",
		"RRRLRRRRRRRRRRR.",
		"RRRRRRRRRRRRRRR.",
		"RRRRRRRRRRRRRRR.",
	], "pal": {"r": Color("#6c7079"), "R": Color("#4f525b"), "L": Color("#b8bcc4"), "S": Color("#eef5fa")}},
	{"name": "tile_forest", "rows": [
		"gggggggggggggggg",
		"ggggggCCgggggggg",
		"gggggCCCCggggggg",
		"ggggCCCCCCgggggg",
		"gggggCClCCgggggg",
		"gggggCCCCCgggggg",
		"ggggggCCCggggggg",
		"gggggggtgggggggg",
		"ggggggTTgggggggg",
		"ggggggTTgggggggg",
		"gggggTTTTggggggg",
		"gggggggggggggggg",
		"gggggggggggggggg",
		"gggggggggggggggg",
		"gggggggggggggggg",
		"gggggggggggggggg",
	], "pal": {"g": Color("#5aa044"), "t": Color("#6b4c33"), "T": Color("#4a3426"), "c": Color("#418a3d"), "C": Color("#5cab48"), "l": Color("#86c95a")}},
]

## ---------- Sprite RUMAH 15x14 (hasil bakar paintHouse, objects.ts) ----------
## Palet grid rumah: w dinding dasar #b89a6a, W dinding terang
## #e8dcc0, d dinding #d9c49a, r/R/L genteng #8f2f27/#b03a2e/
## #d84a47, D pintu #3a2716, Y jendela #ffd94d, y jendela terang
## #fff3b0, G mustaka emas #e9b949, C/c/K cerobong batu
## #6c7079/#8e929b/#4f525b, S bayangan papan/outline gelap.
## Varian dipilih dari hash posisi rumah (houseVariantAt):
## hash2(hx, hy) -> 0 pelana, 1 lebar landai, 2 pagoda kecil
## (pagoda ~1/3 rumah; TIDAK diikat tier desa).
const HOUSE_PALETTE: Dictionary = {
	"w": Color("#b89a6a"), "W": Color("#e8dcc0"), "d": Color("#d9c49a"),
	"r": Color("#8f2f27"), "R": Color("#b03a2e"), "L": Color("#d84a47"),
	"D": Color("#3a2716"), "Y": Color("#ffd94d"), "y": Color("#fff3b0"),
	"G": Color("#e9b949"),
	"C": Color("#6c7079"), "c": Color("#8e929b"), "K": Color("#4f525b"),
	"S": Color("#2a3350"),
}
## Varian 0 — pelana. Cerobong di x=10 (chimX=10, roofTop=1).
const HOUSE_GRID_0: Array = [
	"...............",
	"LLLLLLRRRRRrrrr",
	"LLLLLLRRRRKKrrr",
	"LLLLLLRRRRcCrrr",
	".LLLLLRRRRcCrr.",
	"..LLLLLRRRrrr..",
	"...LLLLRRrrr...",
	"LLLLLLrrrrrrrrr",
	"..WWWWWWdddww..",
	"..SyYSDDDSSYS..",
	"..WYYWDDDddYw..",
	"..SSSSDDDSSSS..",
	"..SSSSDDDSSSS..",
	"...............",
]
## Varian 1 — lebar landai. Cerobong di x=3 (chimX=3, roofTop=3).
const HOUSE_GRID_1: Array = [
	"...............",
	"...............",
	"...............",
	"LLLLLLRRRRRrrrr",
	"LLLKKLRRRRRrrrr",
	"LLLcCLRRRRRrrrr",
	"LLLcCLRRRRRrrrr",
	"LLLLLLrrrrrrrrr",
	"..WWWWWWdddww..",
	"..SyYSDDDSSYS..",
	"..WYYWDDDddYw..",
	"..SSSSDDDSSSS..",
	"..SSSSDDDSSSS..",
	"...............",
]
## Varian 2 — pagoda kecil (dua tingkat + mustaka emas).
## Cerobong di x=12 (chimX=12, roofTop=5).
const HOUSE_GRID_2: Array = [
	".......G.......",
	"......LLL......",
	"....LRRRRRL....",
	"....RRRRRrr....",
	".....WWYWW.....",
	"L.LLLLLRRRRrr.L",
	".RRRRRRRRRRRKK.",
	"LLLLLLrrrrrrcCr",
	"..WWWWWWdddwcC.",
	"..SyYSDDDSSYS..",
	"..WYYWDDDddYw..",
	"..SSSSDDDSSSS..",
	"..SSSSDDDSSSS..",
	"...............",
]
const HOUSE_GRIDS: Array = [HOUSE_GRID_0, HOUSE_GRID_1, HOUSE_GRID_2]
## Posisi cerobong relatif titik jangkar rumah (tengah bawah tile),
## untuk titik spawn asap: {dx, dy} = chimX+1-7, roofTop+1-14.
const HOUSE_CHIMNEY: Array = [
	{"dx": 4, "dy": -12},
	{"dx": -3, "dy": -10},
	{"dx": 6, "dy": -8},
]
