# Fase 1 — Core Loop (Minggu 3–6)

**Tujuan:** dunia Jungwon hidup — NPC lahir, kerja, latihan, kultivasi, mati. Pemain bisa pakai power dasar.

## Docs yang harus dibaca dulu
- [03-map-murim.md](../docs/03-map-murim.md) — provinsi, kota, gunung, sungai
- [05-cultivation-npc.md](../docs/05-cultivation-npc.md) — Realm 1–3, stat, siklus hidup
- [06-innate-bodies.md](../docs/06-innate-bodies.md) — roll tubuh bawaan saat lahir
- [07-balance-numbers.md](../docs/07-balance-numbers.md) — Qi realm, rate tubuh, batas NPC 300
- [08-god-powers.md](../docs/08-god-powers.md) — 5 power dasar + Energi Dewa
- [11-ui-ux-audio.md](../docs/11-ui-ux-audio.md) — HUD, tap NPC, kontrol waktu
- [14-physics-math.md](../docs/14-physics-math.md) — gravitasi, angin, hujan, api, Qi (difusi), suhu
- [02-world-rules.md](../docs/02-world-rules.md) — Qi dari alam, makanan & rumah

## Checklist
- [ ] World gen Jungwon: provinsi + bioma Qi (lihat [03-map-murim.md](../docs/03-map-murim.md))
- [ ] NPC lifecycle: lahir → anak → murid luar → murid dalam → tetua → mati
- [ ] Realm 1–3: Pemurnian Tubuh, Pengumpulan Qi, Houtian + aura warna
- [ ] Kesengsaraan Langit sederhana (petir saat naik realm)
- [ ] 5 power dasar + Energi Dewa (maks 100, regen, biaya di [07-balance-numbers.md](../docs/07-balance-numbers.md))
- [ ] Kontrol waktu Pause / 1x / 2x / 5x
- [ ] HUD: tahun, musim, jumlah penduduk, Energi Dewa
- [ ] Tap NPC → kartu nama, sekte, realm, stat
- [ ] Fisika dasar jalan: gravitasi + qinggong (jatuh & lompat per Realm), angin pengaruhi proyektil, hujan padamkan api, Qi berdifusi di grid tile

## File yang dibuat / diubah
- `scripts/world/*`, `scripts/npc/*` (Cultivation, AI)
- `scripts/core/DivineEnergy.gd`
- `scripts/ui/HUD.gd`, `scenes/ui/hud.tscn`

## Definition of Done
- Main 30 menit tanpa crash, NPC bertambah / berkurang secara alami
- 1 NPC naik Realm 3 terlihat dari aura biru
- Power Spawn Manusia & Berkah Qi bekerja, Energi Dewa berkurang & regen
