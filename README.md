# Tidebound — Fase 1

Prototype survival rakit 3D original menggunakan Godot 4.3 dan GDScript.

## Fitur Fase 1
- Laut 3D dengan shader gelombang (vertex displacement).
- Rakit mengapung dan sedikit miring.
- Karakter 3D dengan joystick kiri dan kamera sentuh di sisi kanan.
- Tombol lompat, ambil barang, inventaris, dan simpan.
- Barang hanyut: kayu, plastik, jerami, dan benih.
- Autoload GameState (inventaris, stat, save/load) dan Audio.
- GitHub Actions untuk ekspor APK Android arm64-v8a (rilis bertanda tangan jika secret keystore ada).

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
1. Push file ke branch `main` (atau jalankan manual lewat tab **Actions**).
2. Buka run terbaru, lalu unduh artifact `tidebound-android-release`.
3. Ekstrak ZIP artifact dan pasang `tidebound.apk`.

### Secret yang dibutuhkan (Settings, Secrets and variables, Actions)
- `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`

Jika secret belum lengkap, workflow tetap jalan dan menghasilkan APK debug (`tidebound-android-debug`).
Pakai keystore yang sama di setiap build supaya APK baru bisa meng-update yang lama.
