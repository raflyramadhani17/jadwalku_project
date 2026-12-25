# JadwalKu - Aplikasi Informasi Jadwal Kuliah Mahasiswa
Platform: Android, iOS, dan Web (Chrome).

## 1. Setup awal (sekali saja)
Folder `android/` (Gradle) dan `web/` sudah disertakan.
    flutter pub get
Khusus Mac (untuk iOS): `bash setup.sh` -> membuat folder `ios/`, ikon iOS, dan `pod install`.
Folder ios/ tidak disertakan karena file Xcode (project.pbxproj) hanya bisa dihasilkan oleh Flutter di Mac.

## 2. Demo di Chrome
    flutter run -d chrome
Di web, data disimpan di penyimpanan browser (tanpa sqlite3.wasm, tidak perlu setup tambahan).
Android & iOS memakai SQLite asli. Untuk reset data web: F12 > Application > Storage > Clear site data.
Build web: `flutter build web --release` (hasil di build/web).

## 3. Akun admin (konfigurasi awal)
Di `lib/database.dart`, class `AppConfig`:
- Email    : admin@jadwalku.com
- Password : admin123
Ubah sebelum aplikasi pertama kali dijalankan. Bila sudah terlanjur, uninstall/hapus data agar database dibuat ulang.

## 4. Rilis Android
1. Nama aplikasi sudah JadwalKu (AndroidManifest). Application ID: com.jadwalku.jadwalku (ubah di android/app/build.gradle.kts bila perlu)
2. Buat keystore:
   `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
3. Buat android/key.properties berisi: storePassword, keyPassword, keyAlias=upload, storeFile=../upload-keystore.jks
   (build.gradle.kts sudah otomatis memakai file ini untuk build release)
   (panduan resmi: https://docs.flutter.dev/deployment/android)
4. APK: `flutter build apk --release`  |  Play Store: `flutter build appbundle --release`
Tambahan: kalau build gagal soal minSdk, set minSdk = 21 (atau 23) di android/app/build.gradle.

## 5. Rilis iOS (wajib Mac + Xcode + akun Apple Developer)
1. `cd ios && pod install && cd ..`
2. Buka ios/Runner.xcworkspace di Xcode: isi Bundle Identifier, Team (signing), Display Name = JadwalKu
3. `flutter build ipa --release` lalu unggah lewat Xcode Organizer / Transporter ke App Store Connect
(panduan resmi: https://docs.flutter.dev/deployment/ios)

## Peran
- Admin: CRUD jadwal, mata kuliah, dosen, semester/tahun akademik.
- Mahasiswa: registrasi sendiri, hanya melihat jadwal (cari, filter hari, filter semester, detail, PDF).
