# BANANA TIM ELIT — Flutter starter

Starter source aplikasi Android untuk pengelolaan anggota dan tugas promosi yang sah.

## Fitur pada starter ini
- Login dengan username dan password (username dipetakan ke alias email internal Firebase Auth).
- Pendaftaran mandiri.
- Akun baru berstatus `pending`.
- Anggota dapat login dan melihat status menunggu persetujuan.
- Owner dapat menyetujui/menolak pendaftaran.
- Dashboard anggota menampilkan tugas aktif.
- Struktur Firestore Rules untuk melindungi data.

## Catatan penting
- Ini adalah **starter project**, bukan APK siap pasang dan belum terhubung ke proyek Firebase milik Anda.
- ID anggota dibuat otomatis dalam format `BTE-XXXXXXXX` dari UID Firebase yang unik. Format ini unik dan tidak memerlukan counter berbayar.
- Fitur pengiriman bukti tugas dan pencatatan komisi belum diaktifkan pada UI awal. Rules sudah menyediakan koleksi `submissions` dan `commissions`; tahap berikutnya perlu menambahkan formulir bukti dan proses verifikasi owner.
- Gunakan hanya untuk promosi produk/game yang legal dan tidak melibatkan perjudian, spam, atau pengumpulan nomor pribadi tanpa izin.
- Jangan pernah menaruh password owner, service account key, atau kredensial rahasia di aplikasi.

## Menyiapkan Firebase
1. Buat proyek di https://console.firebase.google.com/
2. Tambahkan aplikasi Android dengan package name `com.bananatimelit.app`.
3. Aktifkan Authentication > Sign-in method > Email/Password.
4. Buat Cloud Firestore dalam production mode.
5. Pasang Flutter dan FlutterFire CLI pada komputer.
6. Dari folder proyek jalankan:
   ```bash
   flutter pub get
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Perintah tersebut membuat `lib/firebase_options.dart` berdasarkan proyek Firebase Anda.
7. Salin isi `firestore.rules` ke Firebase Console > Firestore Database > Rules, lalu ganti `GANTI_DENGAN_UID_OWNER` dengan UID owner.
8. Jalankan aplikasi:
   ```bash
   flutter run
   ```

## Menyiapkan akun owner pertama
1. Daftarkan akun pertama melalui aplikasi.
2. Di Firebase Console > Authentication, salin UID akun tersebut.
3. Di Firestore, buka dokumen `users/{UID}` lalu ubah `role` menjadi `owner` dan `status` menjadi `approved`.
4. Ganti placeholder UID owner di `firestore.rules`, lalu Publish rules.
5. Jangan berikan akses Firebase Console kepada anggota biasa.

## Build APK
Setelah Firebase dikonfigurasi:
```bash
flutter build apk --release
```
APK akan dibuat di:
`build/app/outputs/flutter-apk/app-release.apk`

## Batasan versi awal
Pendaftaran memakai alias internal `username@bananatimelit.app` untuk memanfaatkan Firebase Email/Password. Alias ini bukan alamat email kontak dan tidak digunakan untuk verifikasi email atau pemulihan password. Untuk produksi, tambahkan alur reset password yang aman dan backend tepercaya untuk ID berurutan, verifikasi tugas, dan komisi.


## Build APK lewat GitHub Actions (cukup dari HP)
1. Upload seluruh isi folder proyek ini ke repository GitHub baru, branch `main`.
2. Di Firebase Console buat Android app dengan package name:
   `com.bananatimelit.banana_tim_elit`
3. Aktifkan Authentication > Email/Password dan buat Firestore.
4. Dari Firebase Project settings, salin `apiKey`, `appId`, `messagingSenderId`, dan `projectId`.
5. Buka `lib/firebase_options.dart` di GitHub, tekan Edit, ganti empat nilai `ISI_...`, lalu Commit changes.
6. Buka tab Actions pada repository. Workflow `Build BANANA TIM ELIT APK` akan berjalan otomatis setelah commit, atau pilih Run workflow.
7. Setelah selesai, buka run terbaru > Artifacts > `banana-tim-elit-apk` untuk mengunduh APK.

Catatan:
- Workflow membuat folder Android secara otomatis di runner GitHub.
- APK hasil workflow adalah untuk uji coba/internal. Sebelum distribusi luas, siapkan signing key release yang aman dan simpan sebagai GitHub Actions Secrets, bukan di source code.
- Untuk Firebase owner, ikuti bagian "Menyiapkan akun owner pertama" di atas.
