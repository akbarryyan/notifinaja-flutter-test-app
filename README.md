# Notifinaja Flutter Test App

Contoh app Flutter untuk mencoba `notifinaja_sdk` terhadap backend lokal dengan `firebase_messaging`.

## Jalankan

```bash
cd apps/flutter-test-app
flutter run
```

## Catatan

- Android fisik via wireless gunakan IP LAN komputer Anda, misalnya `http://192.168.18.134:3000`
- Android emulator gunakan `http://10.0.2.2:3000`
- iOS simulator biasanya bisa memakai `http://127.0.0.1:3000`
- App ini sekarang memakai `firebase_core` dan `firebase_messaging`
- Sebelum FCM token bisa diambil, Anda tetap perlu menyiapkan konfigurasi Firebase:
  - jalankan `flutterfire configure`, atau
  - tambahkan `google-services.json` untuk Android dan `GoogleService-Info.plist` untuk iOS

## Wiring Firebase yang sudah disiapkan

- Android Gradle sudah meng-apply plugin `com.google.gms.google-services`
- Kode Flutter sudah memanggil `Firebase.initializeApp()` dan `FirebaseMessaging.instance.getToken()`
- Yang masih perlu Anda tambahkan sendiri adalah file konfigurasi Firebase per platform

## Catatan Android fisik via wireless

- Error seperti `adb: device ... not found` biasanya berarti koneksi ADB wireless putus saat install APK
- Pastikan device muncul di `adb devices -l` sebelum menjalankan `flutter run`
- Jika serial lama hilang, sambungkan ulang dengan:

```bash
adb connect 192.168.18.160:41469
adb devices -l
```

- Setelah itu jalankan target device dengan serial IP:port yang aktif, bukan alias lama yang sudah hilang

## Penempatan file konfigurasi

- Android: simpan file `google-services.json` di `apps/flutter-test-app/android/app/google-services.json`
- iOS: tambahkan file `GoogleService-Info.plist` ke target `Runner` di Xcode pada folder `apps/flutter-test-app/ios/Runner/`

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
