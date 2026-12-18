# Home Badge Refresh & Login Flow UX

**Date:** 2026-12-18
**Status:** Approved via chat

## Intent

1. Badge jumlah proses kerja pada kartu modul Beranda admin harus mengikuti
   perubahan data setelah user memproses pekerjaan di modul lalu kembali ke
   Beranda — baik lewat tombol kembali maupun tab bottom bar **Beranda**.
2. Login memberi umpan balik jelas: layar loading saat proses login, dialog
   sukses berisi nama user, splash singkat, lalu masuk ke Beranda; jika gagal
   kembali ke form login dengan pesan error.

## Scope

- **Badge Beranda:** invalidasi `homeDashboardProvider` + `homeWorkProvider`
  saat user menekan tab Beranda di bottom bar (termasuk reset branch dari
  halaman modul); daftar Audit me-refresh daftar + provider Beranda setelah
  kembali dari detail audit (konsisten dengan 5S/P3/CAPA).
- **Login:** pisahkan autentikasi (`authenticateLogin`) dari pengesahan sesi
  (`completeLogin`) agar dialog sukses & splash bisa tampil sebelum redirect.
  - Form submit → layar loading `Memproses login...`.
  - Sukses → AlertDialog `Login berhasil` + `Selamat datang kembali, <nama>!`
    → splash `SplashView` ±1 detik → sesi authenticated → redirect ke landing
    (Beranda).
  - Gagal → kembali ke form login yang sama dengan pesan error; field tetap
    terisi; tidak ada dialog/splash.
  - Dialog tidak bisa ditutup dengan tombol back/barrier.
- Tidak mengubah backend atau dependency.

## Non-goals

- Perubahan aturan badge/pending status.
- Refresh otomatis berkala tanpa aksi user.
- Perubahan desain form login selain alur loading/sukses/gagal.

## Review Focus

- Kembali dari modul via back maupun tab Beranda memicu fetch ulang dashboard.
- Login gagal tidak meninggalkan status loading atau sesi setengah jadi.
- Timer splash dibatalkan saat widget dispose; tidak ada setState setelah
  unmount.
- Test: badge refresh via back + bottom nav; login loading/dialog/splash/gagal.
