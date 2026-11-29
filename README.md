# Tidebound

Game survival 3D di atas rakit (Godot 4.3, renderer Mobile, landscape). Semua aset dibuat lewat kode (tanpa file aset luar).

## Kontrol
- Joystick kiri: jalan/berenang. Geser layar kanan: putar kamera.
- **KAIT**: bidik barang hanyut dengan titik tengah lalu tekan.
- **AKSI**: menyesuaikan konteks (buka meja/peti/panggangan/penyuling/petak, tebang, pakai alat). Saat BANGUN aktif, tombol ini memasang bagian.
- **LOMPAT** (jadi **NAIK** saat berenang: naik ke rakit bila dekat), **SELAM** (tahan), **JANGKAR** (hentikan rakit).
- **TAS**: inventaris 20 slot (baris atas = hotbar), tab BUAT (crafting) dan RISET.
- **BANGUN**: pilih bagian di daftar kiri, bidik lokasi (hijau = valid), PASANG / BONGKAR / PERBAIKI.

## Fitur
Laut bergelombang, siklus siang-malam, cuaca (cerah/hujan/badai), kait dan barang hanyut (tong berisi acak), bangun modular (fondasi, dinding, atap, meja riset, layar, jaring, penyuling, panggangan, petak tanam, peti), riset, crafting (kapak, tombak, pancing, dayung, gelas, tali), lapar/haus/oksigen, memancing, memasak, menyuling air, bertani kentang, hiu yang menggigit rakit dan pemain, navigasi (layar, dayung, jangkar, arah angin), pulau sumber daya dengan peti harta, menyelam ke dasar laut, simpan otomatis.

## Build APK lewat HP
1. Push file ke branch `main` (atau jalankan manual lewat tab **Actions**).
2. Buka run terbaru, lalu unduh artifact `tidebound-android-release`.
3. Ekstrak ZIP artifact dan pasang `tidebound.apk`.

### Secret yang dibutuhkan (Settings, Secrets and variables, Actions)
- `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`

Jika secret belum lengkap, workflow tetap jalan dan menghasilkan APK debug (`tidebound-android-debug`).
Pakai keystore yang sama di setiap build supaya APK baru bisa meng-update yang lama.
