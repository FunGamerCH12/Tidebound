# Tidebound — Fase 1

Prototype survival rakit 3D original menggunakan Godot 4.3 dan GDScript.

## Fitur Fase 1
- Laut 3D dengan shader gelombang (vertex displacement).
- Rakit mengapung dan sedikit miring.
- Karakter 3D dengan joystick kiri dan kamera sentuh di sisi kanan.
- Tombol lompat, ambil barang, inventaris, dan simpan.
- Barang hanyut: kayu, plastik, jerami, dan benih.
- Autoload GameState (inventaris, stat, save/load) dan Audio.
- GitHub Actions untuk ekspor APK debug Android arm64-v8a.

Seluruh visual dibuat dari primitive mesh dan shader original. Fase ini belum berisi sistem pertarungan atau senjata.

## Struktur
```
.github/workflows/build.yml
assets/ocean.gdshader
scenes/Main.tscn
scripts/Audio.gd
scripts/FloatingItem.gd
scripts/GameState.gd
scripts/Main.gd
scripts/VirtualJoystick.gd
export_presets.cfg
project.godot
```

## Build APK lewat HP
1. Push file ke branch `main`.
2. Buka tab **Actions** di repository.
3. Pilih **Build Android APK** dan tunggu sampai workflow selesai.
4. Buka run terbaru → **Artifacts** → unduh `tidebound-android-debug`.
5. Ekstrak ZIP artifact dan pasang `raft.apk` di perangkat Android.

Build ini APK debug untuk pengujian, bukan rilis Play Store. Template ekspor harus cocok dengan versi Godot 4.3.
