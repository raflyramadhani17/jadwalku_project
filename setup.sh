#!/usr/bin/env bash
set -e
flutter pub get
# Folder ios/ dibuat otomatis hanya di macOS
if [ "$(uname)" = "Darwin" ]; then
  flutter create --org com.jadwalku --project-name jadwalku --platforms=ios .
  dart run flutter_launcher_icons
  /usr/libexec/PlistBuddy -c "Add :NSCameraUsageDescription string 'Kamera dipakai untuk memindai QR jadwal'" ios/Runner/Info.plist || true
  (cd ios && pod install) || true
fi
echo "Selesai. Demo web: flutter run -d chrome"
