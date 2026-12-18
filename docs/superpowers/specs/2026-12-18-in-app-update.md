# In-App Update

**Date:** 2026-12-18
**Status:** Approved via chat

## Intent

User yang sudah memasang APK bisa memperbarui aplikasi dari dalam aplikasi
tanpa mencari link download ulang: cek versi terbaru, unduh APK, lalu buka
penginstal Android.

## Scope

- Sumber versi: GitHub Release terbaru di repo publik
  `ridhoauliama97/aims-mobile-releases` (`/releases/latest`), tag
  `v<versi>-build.<N>`, aset `aims-mobile.apk`.
- Profil → Tentang menampilkan versi terpasang dan bagian pembaruan:
  - cek otomatis saat halaman Profil dibuka (silent; gagal tidak mengganggu)
    dan tombol `Periksa pembaruan` untuk cek manual.
  - jika build terbaru > build terpasang: kartu `Pembaruan tersedia` dengan
    versi/build, catatan rilis (maks 3 baris), dan tombol `Perbarui sekarang`.
  - unduh APK ke folder cache aplikasi dengan progress bar + persen; validasi
    ukuran file terhadap metadata aset.
  - buka penginstal Android lewat `open_filex` (FileProvider).
  - bila izin "install unknown apps" belum aktif, tampilkan langkah
    `Buka Pengaturan` + `Coba lagi`.
  - gagal unduh/cek/buka menampilkan pesan error + `Coba lagi`.
- Android: tambah permission `REQUEST_INSTALL_PACKAGES` dan MethodChannel
  `aims/update` untuk cek izin + membuka pengaturan izin.
- Tidak mengubah backend atau dependency (pakai `dio`, `package_info_plus`,
  `path_provider`, `open_filex`).

## Non-goals

- Update otomatis di background / silent install (butuh install-referrer atau
  perangkat terkelola).
- Play Store in-app update API.
- Update untuk aplikasi yang ditandatangani kunci berbeda (harus uninstall).

## Review Focus

- Perbandingan build number tidak salah saat tag/rilis tidak lengkap.
- Progress download terlihat; ukuran file divalidasi; error dibersihkan.
- Izin pemasangan ditangani sebelum mengunduh; penginstal tetap bisa dibuka
  ulang dari tombol `Pasang sekarang` tanpa download ulang.
- Data/login tetap aman saat update karena APK ditandatangani kunci rilis yang
  sama dan di-install di atas versi lama.
