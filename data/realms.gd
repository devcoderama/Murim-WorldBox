# ============================================================
# Murim-WorldBox Godot 2D — data/realms.gd
# Data kultivasi NPC (GDD 05-cultivation-npc.md §4.1–4.3).
# Disalin PERSIS dari murim-pixel/src/entities/cultivation.ts.
# File ini data murni (const saja, tanpa logika).
# Rumus pemakaian (lihat PORT_SPEC §8, jangan diduplikasi
# di file data lain):
#   qi_butuh_realm_berikut = QI_FOR_REALM[realm] - QI_FOR_REALM[realm-1]
#     (realm 1..7; realm 8 tidak punya berikut; hewan realm 0)
#   qi_per_tahun = QI_BASE_PER_YEAR * (0.5 + talent * 0.5) * mult_medan
#     mult_medan: gunung/salju 1.5, hutan 1.1, lain 1.0; bila ada
#     air dalam radius 2 tile, kali lagi 1.2
#   peluang_terobosan(target) = clamp(0.40 + talent*0.10
#     - 0.05*max(0, target-2), 0.10, 0.95)
#   gagal terobosan (Fase 1): qi = floor(qi / 2), TANPA kematian
# ============================================================
class_name MurimRealms

## Nama 8 realm, indeks 0 = realm 1.
const REALM_NAMES: Array = [
	"Pemurnian Tubuh",
	"Pengumpulan Qi",
	"Alam Fana (Houtian)",
	"Alam Langit (Xiantian)",
	"Master (Gosu)",
	"Grandmaster",
	"Transenden",
	"Dewa Bela Diri",
]

## Sub-level tiap realm: 0 Awal, 1 Menengah, 2 Akhir, 3 Puncak.
## Ambang dari progres Qi DALAM realm: 0-25% Awal, 25-50%
## Menengah, 50-75% Akhir, 75%+ Puncak.
const REALM_STAGE_NAMES: Array = ["Awal", "Menengah", "Akhir", "Puncak"]

## Qi KUMULATIF untuk MENCAPAI tiap realm (indeks 0 = realm 1).
## Ambang PER-REALM = selisih: 100, 400, 1500, 6000, 12000,
## 30000, 100000 (realm 8 tidak punya ambang berikut).
const QI_FOR_REALM: Array = [0, 100, 500, 2000, 8000, 20000, 50000, 150000]

## Ambang Qi per-realm menuju realm berikutnya (selisih
## QI_FOR_REALM), indeks 0 = dari realm 1 ke realm 2.
## Entri terakhir 0 = realm 8 sudah mentok.
const QI_NEEDED: Array = [100, 400, 1500, 6000, 12000, 30000, 100000, 0]

## Umur maksimum per realm (indeks 0 = realm 1).
## Dewa Bela Diri abadi = INF (tetap pakai INF Godot, bukan -1).
const REALM_MAX_AGE: Array = [80, 100, 120, 180, 250, 350, 500, INF]

## Warna aura per realm (indeks = nomor realm, 0 = hewan/tidak
## berkultivasi). Realm 1 tanpa aura ("").
const REALM_AURA: Array = ["", "", "#dfe9ff", "#57b7e8", "#e9b949", "#b07fe8", "#ff5a3d", "#ff9ff3", "#fff3b0"]
const REALM_AURA_NAMES: Array = ["—", "tanpa aura", "putih tipis", "biru", "emas", "ungu", "merah/emas", "pelangi", "putih-emas"]

## Qi dasar per tahun-game saat duduk bersila.
## CATATAN PERBEDAAN (GDD menang): GDD 05 §4.1 / tugas Fase 1
## web mengusulkan 2; web menaikkan ke 4 supaya realm 2
## terjangkau manusia berbakat biasa dalam satu masa hidup.
## Nilai 4 dipakai (keputusan web yang dipertahankan).
const QI_BASE_PER_YEAR: float = 4.0

## Peluang manusia dewasa yang memenuhi syarat MULAI duduk
## bersila, per siklus pikir (think, tiap 0.25-0.55 dtk sim).
const CULTIVATE_START_CHANCE: float = 0.01

## Durasi satu sesi duduk bersila, dalam tahun game.
const CULTIVATE_MIN_YEARS: float = 0.5
const CULTIVATE_MAX_YEARS: float = 2.0

## Peluang undian bakat (rollTalent, RNG ber-seed):
## r < 0.001 -> 5 bintang (~1/1000); r < 0.021 -> 4 bintang
## (~1/50); sisanya 1..3 merata.
const TALENT_P_5: float = 0.001
const TALENT_P_4: float = 0.021

## Pengali medan Qi (terrainQiMult): gunung/salju, hutan, lain.
## Air dalam radius 2 tile: kali lagi WATER_NEAR_MULT.
const QI_MULT_MOUNT_SNOW: float = 1.5
const QI_MULT_FOREST: float = 1.1
const QI_MULT_OTHER: float = 1.0
const QI_MULT_WATER_NEAR: float = 1.2
const QI_WATER_RADIUS: int = 2

## Konstanta peluang terobosan (breakthroughChance).
const BREAKTHROUGH_BASE: float = 0.40
const BREAKTHROUGH_PER_TALENT: float = 0.10
const BREAKTHROUGH_PER_REALM_ABOVE_2: float = 0.05
const BREAKTHROUGH_MIN: float = 0.10
const BREAKTHROUGH_MAX: float = 0.95
