# Fase 2 — Sekte (Minggu 7–10)

**Tujuan:** desa jadi sekte, sekte punya pemimpin, diplomasi, dan Turnamen Murim pertama.

## Docs yang harus dibaca dulu
- [04-sects-factions.md](../docs/04-sects-factions.md) — sekte & keluarga kanonik + lokasi
- [09-systems-economy-war.md](../docs/09-systems-economy-war.md) — ekonomi, Turnamen Murim
- [03-map-murim.md](../docs/03-map-murim.md) — markas sekte di gunung + kota kaki gunung
- [05-cultivation-npc.md](../docs/05-cultivation-npc.md) — murid dalam / luar, tetua, pemimpin

## Checklist
- [ ] Sistem sekte: lahir (5+ pendekar + pemimpin), pemimpin (Jangmun), tetua, murid dalam/luar
- [ ] Wilayah sekte: markas + desa bawahan + tambang Batu Spiritual
- [ ] Diplomasi: aliansi / netral / rival / musuh (-100 sampai +100), dendam diwariskan
- [ ] Ekonomi sekte: makanan, kayu, besi, Batu Spiritual, pil obat
- [ ] Turnamen Murim pertama (tiap 5 tahun game, gelar "Pedang No. 1 Murim")
- [ ] Panel sekte: tap sekte → pemimpin, jumlah murid, wilayah, hubungan

## File yang dibuat / diubah
- `scripts/sect/Sekte.gd`, `scripts/sect/Diplomacy.gd`
- `scripts/npc/*` (peran murid / tetua / pemimpin)

## Definition of Done
- Minimal 3 sekte kanonik muncul (misal Shaolin, Wudang, Gunung Hua) di lokasi benar
- 1 Turnamen Murim selesai, pemenang dapat gelar + reputasi sekte naik
- Sekte bisa pecah kalau pemimpin mati tanpa pewaris jelas
