# Roadmap — Murim-WorldBox

Kerjaan game ini dibagi 5 fase. Tiap fase punya file sendiri di folder ini, dan tiap file ngelink ke file desain di [`../docs/`](../docs/README.md) yang harus dibaca sebelum coding.

Baca dulu: [`AGENT-GUIDE.md`](AGENT-GUIDE.md) — panduan kerja untuk AI agent / manusia yang mengerjakan fase apa pun.

## Ringkasan fase

| Fase | Tujuan | Docs utama | File roadmap |
|---|---|---|---|
| **Fase 0 — Prototype** (Minggu 1–2) | Project Godot jalan, terrain 3D + kamera orbit, 20 NPC jalan, 1 power Spawn Manusia | [12-tech-godot.md](../docs/12-tech-godot.md), [10-graphics-animation.md](../docs/10-graphics-animation.md), [02-world-rules.md](../docs/02-world-rules.md) | [phase-0-prototype.md](phase-0-prototype.md) |
| **Fase 1 — Core Loop** (Minggu 3–6) | World gen Jungwon, lifecycle NPC, Realm 1–3, 5 power dasar + Energi Dewa + kontrol waktu | [03-map-murim.md](../docs/03-map-murim.md), [05-cultivation-npc.md](../docs/05-cultivation-npc.md), [06-innate-bodies.md](../docs/06-innate-bodies.md), [07-balance-numbers.md](../docs/07-balance-numbers.md), [08-god-powers.md](../docs/08-god-powers.md), [11-ui-ux-audio.md](../docs/11-ui-ux-audio.md) | [phase-1-core-loop.md](phase-1-core-loop.md) |
| **Fase 2 — Sekte** (Minggu 7–10) | Sistem sekte, diplomasi, Turnamen Murim pertama | [04-sects-factions.md](../docs/04-sects-factions.md), [09-systems-economy-war.md](../docs/09-systems-economy-war.md) | [phase-2-sects.md](phase-2-sects.md) |
| **Fase 3 — Perang & Cerita** (Minggu 11–14) | Perang sekte besar, Story Log, hewan spiritual + Batu Spiritual | [09-systems-economy-war.md](../docs/09-systems-economy-war.md), [06-innate-bodies.md](../docs/06-innate-bodies.md), [08-god-powers.md](../docs/08-god-powers.md) | [phase-3-war-story.md](phase-3-war-story.md) |
| **Fase 4 — Polish & Rilis** (Minggu 15–18) | Animasi duel lengkap, optimasi RAM 6 GB, tutorial, save/load, Play Store closed test | [10-graphics-animation.md](../docs/10-graphics-animation.md), [07-balance-numbers.md](../docs/07-balance-numbers.md), [11-ui-ux-audio.md](../docs/11-ui-ux-audio.md) | [phase-4-polish-release.md](phase-4-polish-release.md) |

## Definisi "selesai MVP"

Pemain bisa main 30 menit, spawn sekte, lihat 1 pendekar naik ke Master, dan 1 perang sekte pecah — tanpa crash di HP RAM 6 GB.

## Cara pakai folder ini

1. Pilih fase yang mau dikerjakan, buka file fasenya.
2. Baca semua docs yang dilink di file fase itu — jangan coding dari ingatan.
3. Kerjakan checklist di file fase itu, satu per satu.
4. Kalau desain berubah saat coding, update file docs yang bersangkutan **di commit yang sama**, dan naikkan versi di `GAME_DESIGN.md`.
5. Tandai fase selesai dengan checklist tercentang + commit message `Fase X selesai: ...`.
