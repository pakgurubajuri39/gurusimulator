# Simulator Guru SMA 3D

Simulasi karier guru SMA Indonesia — Godot 4.3+ (GDScript), 100% prosedural (tanpa aset eksternal).

## Menjalankan
1. Buka folder ini di Godot 4.3+ (renderer GL Compatibility).
2. Tekan F5 (scene utama: `scenes/main.tscn`).

Kontrol: **WASD/panah** jalan, **Shift** lari, **E/Enter** interaksi, **Esc** menu.

## Alur permainan
Judul → Buat Profil Guru → Dunia 3D sekolah → (Kepala Sekolah + Akreditasi ≥ 90) Ending.
Waktu maju lewat aksi (mengajar, RPP, kegiatan, istirahat) atau tombol HUD; 8 JP/hari, 5 hari/minggu, 20 minggu/semester.

## Ekspor
- **Windows:** `godot --headless --export-release "Windows Desktop" build/Windows/SimulatorGuruSMA.exe`
- **Web:** `godot --headless --export-release "Web" build/Web/index.html`

## Test
```
godot --headless res://tests/load_all.tscn --quit-after 5
godot --headless res://tests/smoke.tscn --quit-after 5
godot --headless res://tests/features.tscn --quit-after 100000
```

## Struktur `scripts/`
| Berkas | Peran |
|---|---|
| `data.gd` (autoload `Data`) | database statis |
| `g.gd` (autoload `G`) | state global, waktu, karier, simpan/muat |
| `ui_kit.gd` (autoload `UIKit`) | tema Dark Slate + pembuat widget |
| `mats.gd`, `meshkit.gd`, `art.gd` | material, mesh, tekstur & dekorasi prosedural |
| `human.gd` | karakter 3D + animasi jalan |
| `scene3d.gd`, `world.gd`, `rain_fx.gd` | bangunan sekolah, kamera/cahaya dinamis, hujan |
| `school_sim.gd` | logika aksi harian, event, hari besar |
| `school_view.gd` | pemain, NPC, titik interaksi |
| `main.gd`, `title.gd`, `hud.gd`, `ending.gd` | alur & layar |
| `panel_base.gd`, `panels/*` | panel modular (registry di `PanelBase.REGISTRY`) |
| `modal.gd`, `action_menu.gd`, `chat_ui.gd` | kartu keputusan, menu aksi, dialog NPC |

## Deploy ke GitHub Pages
> **Penting:** upload lewat web GitHub (drag & drop) TIDAK menyertakan folder berawalan titik seperti `.github`.
> Tambahkan `.github/workflows/build.yml` lewat **Add file → Create new file** (ketik path lengkapnya di kolom nama), atau gunakan `git push`.
> Lalu set **Settings → Pages → Source: GitHub Actions** (bukan "Deploy from a branch").

1. Buat repo di GitHub, lalu dari folder proyek:
   ```
   git init -b main
   git add .
   git commit -m "Simulator Guru SMA 3D"
   git remote add origin https://github.com/<user>/<repo>.git
   git push -u origin main
   ```
2. Di GitHub: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
3. Push ke `main` menjalankan workflow `Build & Deploy`: tes → export Web → publish ke
   `https://<user>.github.io/<repo>/`.
4. Rilis Windows: `git tag v1.0.0 && git push origin v1.0.0` — zip `.exe` terlampir otomatis di halaman Releases.

Export Web memakai `thread_support=false` sehingga berjalan di GitHub Pages tanpa header khusus (COOP/COEP).

## Aturan permainan (versi terbaru)
- Jam sekolah 07.00-15.00. Senin 07.00-08.00 upacara bendera wajib (hadir di lapangan = +XP, tidak hadir = -XP).
- Saat JP berlangsung guru harus berada di ruang kelas (teori) atau laboratorium (praktikum); siswa selalu hadir. Tidak mengajar = -XP, kecuali sedang rapat/kegiatan kedinasan.
- Kegiatan sekolah berlokasi (Ruang Guru, Aula, Gerbang/luar sekolah), tidak boleh bersamaan, sekali per hari; guru harus pindah ke lokasinya (ikuti penanda biru).
- Wakasek mengajar 12 JP + 12 JP setara dari tugas jabatan. Jenjang karier bertahap (pangkat, Wakasek, Kepsek) dengan syarat dan proses SK berminggu-minggu.
- Simpan otomatis tiap pulang sekolah; di web disimpan ke localStorage browser.
- Kontrol: WASD/panah, Shift lari, Q/R putar kamera, E interaksi. Di layar sentuh: joystick kiri, tombol E/Lari/< > kanan.
