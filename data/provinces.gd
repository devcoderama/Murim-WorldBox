# ============================================================
# Murim-WorldBox Godot 2D — data/provinces.gd
# Data kanonik Jungwon (GDD 03-map-murim.md v1.3).
# Disalin PERSIS dari murim-pixel/src/world/provinces.ts
# (PROVINCES / CITY_SITES / SACRED_PEAKS) + generator.ts
# (carveJungwon: sungai & danau).
# Semua koordinat tile absolut, TW=144, TH=96; x=timur,
# y=selatan, utara = y kecil. Warna = hex string ("#rrggbb"),
# builder mengubahnya dengan Color(html) saat dipakai.
# File ini data murni (const saja, tanpa logika).
# ============================================================
class_name MurimProvinces

## 15 provinsi: name, cx, cy, radius (tile), color (tint tanah).
const PROVINCES: Array = [
	{"id": "xinjiang", "name": "Xinjiang", "cx": 8, "cy": 26, "radius": 11, "color": "#c9a86a"},
	{"id": "gansu", "name": "Gansu", "cx": 26, "cy": 22, "radius": 10, "color": "#b3925e"},
	{"id": "qinghai", "name": "Qinghai", "cx": 15, "cy": 42, "radius": 11, "color": "#93a88b"},
	{"id": "liaoning", "name": "Liaoning", "cx": 126, "cy": 17, "radius": 10, "color": "#a9b183"},
	{"id": "shanxi", "name": "Shanxi", "cx": 62, "cy": 22, "radius": 10, "color": "#cbb25e"},
	{"id": "hebei", "name": "Hebei", "cx": 104, "cy": 20, "radius": 10, "color": "#bfa468"},
	{"id": "shandong", "name": "Shandong", "cx": 122, "cy": 26, "radius": 9, "color": "#d2b275"},
	{"id": "shaanxi", "name": "Shaanxi", "cx": 44, "cy": 32, "radius": 11, "color": "#cf9457"},
	{"id": "henan", "name": "Henan", "cx": 72, "cy": 38, "radius": 11, "color": "#dcc288"},
	{"id": "sichuan", "name": "Sichuan", "cx": 34, "cy": 54, "radius": 12, "color": "#82b07c"},
	{"id": "anhui", "name": "Anhui", "cx": 102, "cy": 42, "radius": 10, "color": "#a9bd6d"},
	{"id": "hubei", "name": "Hubei", "cx": 70, "cy": 54, "radius": 10, "color": "#8fbda3"},
	{"id": "jiangxi", "name": "Jiangxi", "cx": 104, "cy": 60, "radius": 10, "color": "#a3c184"},
	{"id": "hunan", "name": "Hunan", "cx": 74, "cy": 68, "radius": 10, "color": "#8bb573"},
	{"id": "yunnan", "name": "Yunnan", "cx": 24, "cy": 70, "radius": 11, "color": "#74b18c"},
]

## 14 situs kota bernama: name, tx, ty (tile), tier_awal.
## tier ikut TIER_NAME web: 2 = Kota Pasar, 3 = Kota.
const CITY_SITES: Array = [
	{"name": "Luoyang", "tx": 68, "ty": 38, "tier_awal": 3},
	{"name": "Kaifeng", "tx": 84, "ty": 40, "tier_awal": 2},
	{"name": "Dengfeng", "tx": 74, "ty": 34, "tier_awal": 2},
	{"name": "Chang'an", "tx": 44, "ty": 30, "tier_awal": 3},
	{"name": "Huayin", "tx": 44, "ty": 20, "tier_awal": 2},
	{"name": "Chengdu", "tx": 34, "ty": 52, "tier_awal": 3},
	{"name": "Dujiangyan", "tx": 27, "ty": 46, "tier_awal": 2},
	{"name": "Wuhan", "tx": 70, "ty": 56, "tier_awal": 3},
	{"name": "Danjiangkou", "tx": 58, "ty": 44, "tier_awal": 2},
	{"name": "Bozhou", "tx": 102, "ty": 36, "tier_awal": 2},
	{"name": "Tai'an", "tx": 120, "ty": 26, "tier_awal": 2},
	{"name": "Datong", "tx": 78, "ty": 22, "tier_awal": 2},
	{"name": "Hengyang", "tx": 74, "ty": 62, "tier_awal": 2},
	{"name": "Dali", "tx": 24, "ty": 68, "tier_awal": 2},
]

## 13 puncak suci: name, tx, ty, wuyue (Lima Gunung Suci),
## radius inti (wuyue = 4, lainnya = 3). Cakram timbun darat
## di bawah puncak = radius + 6 (lihat PORT_SPEC §6).
const SACRED_PEAKS: Array = [
	{"name": "Gunung Hua", "tx": 40, "ty": 26, "wuyue": true, "radius": 4},
	{"name": "Gunung Song", "tx": 72, "ty": 32, "wuyue": true, "radius": 4},
	{"name": "Gunung Tai", "tx": 120, "ty": 22, "wuyue": true, "radius": 4},
	{"name": "Gunung Heng Utara", "tx": 76, "ty": 18, "wuyue": true, "radius": 4},
	{"name": "Gunung Heng Selatan", "tx": 74, "ty": 66, "wuyue": true, "radius": 4},
	{"name": "Gunung Wudang", "tx": 62, "ty": 48, "wuyue": false, "radius": 3},
	{"name": "Gunung Emei", "tx": 28, "ty": 56, "wuyue": false, "radius": 3},
	{"name": "Gunung Qingcheng", "tx": 36, "ty": 48, "wuyue": false, "radius": 3},
	{"name": "Gunung Kongtong", "tx": 24, "ty": 24, "wuyue": false, "radius": 3},
	{"name": "Gunung Kunlun", "tx": 14, "ty": 40, "wuyue": false, "radius": 3},
	{"name": "Gunung Changbai", "tx": 130, "ty": 10, "wuyue": false, "radius": 3},
	{"name": "Gunung Tian Shan", "tx": 8, "ty": 26, "wuyue": false, "radius": 3},
	{"name": "Gunung Huangshan", "tx": 104, "ty": 38, "wuyue": false, "radius": 3},
]

## 2 sungai (carveRiver): pita WATER lebar 2 tile menyusuri
## sumbu-x penuh, meander sinus ±4 tile (amplitudo 4, frekuensi
## 0.09/tile). base_y = round(TH * fraksi): Huang He 0.28*96=27,
## Yangtze 0.55*96=53. phase = pergeseran sinus.
const RIVERS: Array = [
	{"name": "Huang He", "base_y": 27, "phase": 0.0, "lebar": 2},
	{"name": "Yangtze", "base_y": 53, "phase": 2.1, "lebar": 2},
]

## 2 danau visual (carveLake): elips WATER. TANPA nama kanonik
## (GDD 03: "danau visual", bukan nama kanonik) — nama di sini
## hanya label internal builder ("Danau Barat" / "Danau Timur"),
## JANGAN ditampilkan sebagai nama kanonik di game.
const LAKES: Array = [
	{"name": "Danau Barat", "cx": 60, "cy": 58, "rx": 6, "ry": 4},
	{"name": "Danau Timur", "cx": 104, "cy": 50, "rx": 5, "ry": 4},
]

## Garis salju ujung utara (carveJungwon langkah d):
## y < SNOW_LINE_Y (max(2, round(TH*0.14)) = 13), tile darat
## GRASS/FOREST berubah jadi SNOW dengan peluang 0.85.
const SNOW_LINE_Y: int = 13
const SNOW_CHANCE: float = 0.85

## Parameter noise worldgen preset Jungwon (generator.ts).
const GEN_FREQ: float = 0.035
const GEN_FALL_POW: float = 0.7
const GEN_SEA: float = 0.45
