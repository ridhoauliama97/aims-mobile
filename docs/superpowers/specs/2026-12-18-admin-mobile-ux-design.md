# Admin Mobile UI/UX Refresh

**Date:** 2026-12-18
**Status:** Approved via chat ("Lanjut")

## Intent

Membuat pengalaman mobile untuk `SYSTEM_ADMIN` lebih jelas dan efisien: akses
administrasi tidak lagi tersembunyi di Profil, daftar 87 unit organisasi bisa
dibaca sebagai hierarki, dan kartu pengguna tidak lagi memanjang karena semua
peran digabung satu baris.

## Scope

- **Beranda admin:** kartu pintasan `Mode Administrator` di atas daftar modul
  untuk role `SYSTEM_ADMIN`: tombol utama **Buka Administrasi** dan shortcut
  Pengguna, Unit Organisasi, Aksi Massal, Dashboard Eksekutif, KPI & Rasio.
  Shortcut hanya muncul jika izin terkait dimiliki.
- **Layar Administrasi:**
  - Ringkasan metrik di atas tab: Total pengguna, Total unit, Unit aktif,
    Tipe unit.
  - **Pengguna:** avatar inisial, nama/username/email, maksimal 2 chip peran
    + `+N peran`, status badge; tetap ada cari & filter status.
  - **Unit Organisasi:** tampilan pohon (indentasi + tombol expand/collapse)
    berdasarkan `parent_unit_id`; chip filter tipe unit; pencarian dan kode
    tetap ada; baris menampilkan nama, tipe, kode, status, dan toggle hanya
    untuk unit yang punya anak di hasil filter.
  - Pilihan induk di form tambah unit menampilkan `nama — kode` agar unit
    dengan nama sama tidak tertukar.
- **Navigasi:** `/admin?tab=units` (atau `users`) untuk membuka tab awal dari
  shortcut beranda; tab yang tersedia tetap mengikuti izin baca.
- Tidak mengubah tema warna, backend, atau dependency.

## Non-goals

- CRUD peran/izin/access scope di mobile.
- Mengubah scope akses backend atau menampilkan unit di luar izin pengguna.
- Redesign total layar detail/form yang sudah ada; hanya polish kecil yang
  relevan.

## Approaches

- **A. Hanya polish kartu list** — cepat, tapi akses admin tetap terkubur dan
  87 unit tetap datar. Ditolak.
- **B. Pintasan beranda + ringkasan + pohon unit + kartu pengguna ringkas**
  (dipilih): menjawab tiga masalah utama tanpa mengubah kontrak backend.
- **C. Admin hub baru sebagai landing penuh untuk admin** — lebih besar,
  mengubah alur login/beranda dan berisiko mengganggu modul lapangan. Ditolak.

## Review Focus

- Shortcut beranda hanya untuk `SYSTEM_ADMIN` dan mengikuti izin.
- Tab query `?tab=units` tetap menghormati izin; tab default `users`.
- Pohon unit benar untuk root ganda (parent di luar scope), unit dengan nama
  sama, hasil pencarian/filter yang memotong induk, dan expand/collapse.
- Badge peran `+N` muncul saat peran > 2.
- Metrik ringkasan tidak memicu request ganda yang tidak perlu dan tetap
  ter-update setelah tambah/ubah.
