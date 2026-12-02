# ============================================================
# Murim-WorldBox Godot 2D — scripts/simulation/village.gd
# Data satu desa / perguruan (PORT_SPEC §5.6, §12.4).
# Murni data + aturan tier — tanpa akses RNG, World, atau Game,
# supaya bisa dipakai save/load dan unit-test tanpa scene.
# Nama organik digenerate Simulation; kota bernama diadopsi di
# Simulation.found_village (nama kota TIDAK pernah diganti di sini).
# ============================================================
class_name Village
extends RefCounted

## Nama tier, indeks = nomor tier (PORT_SPEC §5.6).
const TIER_NAMES: Array[String] = [
	"Perkemahan", "Perguruan", "Kota Pasar", "Kota", "Markas Aliansi",
]

## Warna desa, giliran (sama persis dengan web villages.ts).
const VILLAGE_COLORS: Array[String] = [
	"#e9b949", "#57b7e8", "#ef6461", "#5ecb6f", "#f28bb4",
	"#b79ced", "#ffb26b", "#6be0d2", "#d7e86b", "#ff8a5c",
]

## Rumah maksimum per desa (WORLD_RULES.villageMaxHouses).
const MAX_HOUSES: int = 40
## Stok awal desa baru (web foundVillage).
const START_STOCK: Dictionary = {
	"food": 20.0, "wood": 30.0, "stone": 0.0, "iron": 0.0, "gold": 0.0,
}
## Flags bangunan default.
const DEFAULT_FLAGS: Dictionary = {
	"market": false, "temple": false, "library": false,
	"walls": false, "barracks": false, "palace": false,
}

var id: int = -1
var name: String = ""
var sp: String = "manusia"
var x: float = 0.0
var y: float = 0.0
var color: String = "#e9b949"
var tier: int = 0
var founded_year: int = 1
## Array[Vector2i] posisi rumah (tile).
var houses: Array = []
var stock: Dictionary = START_STOCK.duplicate()
var wallet: float = 0.0
var kingdom_id: int = -1
var loyalty: int = 60
var piety: int = 10
var starve_months: int = 0
## Dalam TAHUN (web: expandCd 0.3) — belum dipakai Fase 1.
var expand_cd: float = 0.3
var flags: Dictionary = DEFAULT_FLAGS.duplicate()
var ruin: bool = false


## Isi desa baru dengan nilai awal web (foundVillage).
## Dipakai sebagai: var v = VillageScript.new(); v.setup(...)
## (bukan static func create -> Village: nama class global
## belum ada di cache saat check-only, jadi self-reference
## gagal dikompilasi sebelum editor import pertama.)
func setup(
	new_id: int, px: float, py: float, species: String,
	color: String, founded: int, display_name: String
) -> void:
	id = new_id
	name = display_name
	sp = species
	x = px
	y = py
	self.color = color
	tier = 0
	founded_year = founded
	stock = START_STOCK.duplicate()
	wallet = 0.0
	kingdom_id = -1
	loyalty = 60
	piety = 10
	starve_months = 0
	expand_cd = 0.3
	flags = DEFAULT_FLAGS.duplicate()
	ruin = false


## Jumlah penghuni hidup desa ini (dihitung langsung dari daftar
## entitas — tanpa cache; Fase 1 cukup cepat untuk POP_CAP 850).
func village_pop(entities: Array) -> int:
	var n: int = 0
	for e in entities:
		if e == null:
			continue
		# Object.get() GDScript hanya 1 argumen — baca toleran via `in`.
		# Entity memakai village_id (bukan "village" gaya-web).
		var vid: int = -1
		if e is Dictionary:
			vid = int(e.get("village", -1))
		elif "village_id" in e:
			vid = int(e.get("village_id"))
		elif "village" in e:
			vid = int(e.get("village"))
		var dead: bool = bool(e.get("dead")) if "dead" in e else false
		if vid == id and not dead:
			n += 1
	return n


## Kapasitas huni = 4 jiwa per rumah (economy.ts settlementCapacity).
func capacity() -> int:
	return houses.size() * 4


func tier_name() -> String:
	return TIER_NAMES[clampi(tier, 0, 4)]


## Tier dari jumlah rumah (economy.ts tickSettlementsMonthly):
## >=20 + pasar -> 3; >=8 -> 2; >=3 -> 1; ibu kota kerajaan -> 4.
## (20 rumah TANPA pasar jatuh ke tier 2 — sesuai web.)
func compute_tier(is_capital: bool) -> int:
	var t: int = 0
	if houses.size() >= 20 and bool(flags.get("market", false)):
		t = 3
	elif houses.size() >= 8:
		t = 2
	elif houses.size() >= 3:
		t = 1
	if is_capital:
		t = 4
	return t


## True bila tier hitungan > tier saat ini.
func can_upgrade(is_capital: bool) -> bool:
	return compute_tier(is_capital) > tier


## Naikkan tier + terapkan bangunan yang menyertainya.
## grant_temple = undian 70% (tier >= 2) — diundi pemanggil
## (Simulation) supaya Village tetap murni data tanpa RNG.
## Kembali: tier baru, atau -1 bila tidak naik.
func upgrade(is_capital: bool, grant_temple: bool) -> int:
	var nt: int = compute_tier(is_capital)
	if nt <= tier:
		return -1
	tier = nt
	if tier >= 2:
		flags["market"] = true
		if grant_temple:
			flags["temple"] = true
	if tier >= 3:
		flags["library"] = true
		flags["walls"] = true
		flags["barracks"] = true
	if tier >= 4:
		flags["palace"] = true
	return tier


## Tambah rumah bila belum penuh dan tile belum dipakai desa ini.
func add_house(p: Vector2i) -> bool:
	if houses.size() >= MAX_HOUSES:
		return false
	if has_house(p):
		return false
	houses.append(p)
	return true


func has_house(p: Vector2i) -> bool:
	for h in houses:
		if h == p:
			return true
	return false


## Serialisasi — skema save JSON v1 (PORT_SPEC §12.4).
func to_dict() -> Dictionary:
	var hs: Array = []
	for h in houses:
		hs.append({"x": int(h.x), "y": int(h.y)})
	return {
		"id": id, "name": name, "sp": sp, "x": x, "y": y,
		"color": color, "tier": tier, "founded_year": founded_year,
		"houses": hs, "stock": stock.duplicate(),
		"wallet": wallet, "kingdom_id": kingdom_id,
		"loyalty": loyalty, "piety": piety,
		"starve_months": starve_months,
		"flags": flags.duplicate(), "ruin": ruin,
	}


## Muat dari dict — toleran: field hilang diisi default aman,
## sehingga save dari versi lain tidak crash (PORT_SPEC §12.4).
func from_dict(d: Dictionary) -> void:
	id = int(d.get("id", -1))
	name = str(d.get("name", ""))
	sp = str(d.get("sp", "manusia"))
	x = float(d.get("x", 0.0))
	y = float(d.get("y", 0.0))
	color = str(d.get("color", "#e9b949"))
	tier = clampi(int(d.get("tier", 0)), 0, 4)
	founded_year = int(d.get("founded_year", 1))
	houses = []
	var raw_houses: Array = d.get("houses", [])
	for h in raw_houses:
		if h is Dictionary:
			houses.append(Vector2i(int(h.get("x", 0)), int(h.get("y", 0))))
		elif h is Vector2i:
			houses.append(h)
	stock = START_STOCK.duplicate()
	var raw_stock: Dictionary = d.get("stock", {})
	for k in raw_stock:
		stock[k] = float(raw_stock[k])
	wallet = float(d.get("wallet", 0.0))
	kingdom_id = int(d.get("kingdom_id", -1))
	loyalty = clampi(int(d.get("loyalty", 60)), 0, 100)
	piety = clampi(int(d.get("piety", 10)), 0, 100)
	starve_months = int(d.get("starve_months", 0))
	flags = DEFAULT_FLAGS.duplicate()
	var raw_flags: Dictionary = d.get("flags", {})
	for k in raw_flags:
		flags[k] = bool(raw_flags[k])
	ruin = bool(d.get("ruin", false))
