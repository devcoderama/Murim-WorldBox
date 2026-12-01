# Murim-WorldBox — Game Design Document (GDD) v1.3

> Dokumen ini dipisah per fitur. File ini adalah salah satu bagian. Baca [README.md](README.md) dulu untuk peta keseluruhan, dan [../roadmap/AGENT-GUIDE.md](../roadmap/AGENT-GUIDE.md) kalau kamu AI agent yang mau mengerjakan game ini.

# 1. Visi & Fantasi Inti

# Murim-WorldBox — Game Design Document (GDD)

**Judul:** Murim-WorldBox  
**Genre:** God Simulator / Sandbox 3D — Murim (Dunia Persilatan Korea)  
**Platform:** Android (target RAM 6 GB+, Android 9+)  
**Engine:** Godot 4 — Mobile Renderer, GDScript  
**Art:** 3D Low-Poly Stylized (bukan pixel)  
**Status:** Desain v1.3 — 1 Des 2026 (rapi: peta digabung, nama kanonik, angka & balance)  
**Repo:** https://github.com/devcoderama/Murim-WorldBox

> Satu kalimat: *WorldBox, tapi lu jadi Dewa Murim — spawn sekte, besarkan pendekar dari murid luar sampai Grandmaster, lalu lihat mereka perang, berkhianat, dan naik ke legenda.*

---

## 1. Visi & Fantasi Inti

Pemain bukan pendekar. Pemain adalah **Dewa Murim** yang mengawasi satu dunia dari atas.

Fantasi intinya:
1. **Menciptakan** — taruh gunung, sungai, hutan bambu, lalu spawn manusia pertama.
2. **Membesarkan** — lihat desa kecil jadi sekte besar, murid cupu jadi master.
3. **Mengganggu** — kasih berkah Qi, turunkan Kesengsaraan Langit, atau picu Perang Besar Sekte.
4. **Menonton cerita muncul sendiri** — tidak ada skrip. Cerita lahir dari sistem: dendam, cinta, pengkhianatan, bakat langka.

Bedanya dengan WorldBox klasik:
| WorldBox | Murim-WorldBox |
|---|---|
| Ras: manusia, orc, elf, dwarf | Ras utama: **manusia saja** — tanpa elf, dwarf, orc |
| Kerajaan & raja | Aliansi Murim & Pemimpin Sekte (Jangmun) |
| Sihir & naga | Qi, ilmu bela diri, hantu / iblis / spirit |
| Peradaban naik level teknologi | Pendekar naik realm kultivasi |
| Bencana: meteor, wabah | Kesengsaraan Langit, racun, invasi iblis |
| Grafis pixel 2D | Grafis 3D low-poly, animasi duel & qinggong |

---

---

*Sumber: `GAME_DESIGN.md` v1.3 — kalau ada konflik, file ini yang jadi acuan untuk fitur ini, dan laporkan konfliknya di PR / commit message.*
