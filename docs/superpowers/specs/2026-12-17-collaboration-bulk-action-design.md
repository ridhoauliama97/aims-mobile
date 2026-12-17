# Kolaborasi (Komentar/Mention) & Bulk Action — Backend + Mobile

**Date:** 2026-12-17
**Status:** Approved via chat ("boleh ubah + deploy backend live (termasuk migrasi DB) aksi yang perlu didukung sesuaikan dengan PRD saja ya")

## Intent

Menutup dua item lintas modul yang tersisa di PRD: **Comments / Mention**
("Contextual collaboration; @mention creates notification but does not bypass
workflow") dan **Bulk Action** ("Allowed only when business rule, SoD and audit
requirements are satisfied"). Backend live boleh diubah dan di-deploy termasuk
migrasi DB.

## Scope

### Backend

- Tabel baru `entity_comments` (migrasi Prisma + model):
  `id uuid`, `entity_type text`, `entity_id uuid`, `body text`,
  `author_user_id uuid fk users`, `created_at`, `updated_at`,
  index `(entity_type, entity_id, created_at)` dan `(author_user_id)`.
- Modul `comments`:
  - `GET /api/v1/comments?entity_type=...&entity_id=...` → daftar komentar
    (urutan terlama ke terbaru) termasuk `author_name`, `author_username`.
  - `POST /api/v1/comments` body `{entity_type, entity_id, body}` (body
    trim 1..2000) → komentar baru; parse `@username`, resolve user aktif
    (kecuali penulis), kirim notifikasi `notification_type = 'mention'`
    lewat `NotificationService` (source_type/entity, source_id=entity_id,
    payload comment_id/entity).
  - Entity type didukung: `finding`, `corrective_action`, `audit_plan`,
    `five_s_schedule`, `p3_schedule`. Akses mengikuti detail modul:
    permission `<resource>:read` + scope organisasi unit.
- Bulk action (PRD: ikuti business rule, SoD, audit — jangan bypass workflow):
  - `POST /api/v1/findings/bulk-cancel` dan
    `POST /api/v1/corrective-actions/bulk-cancel`.
  - Body `{ids: uuid[] (1..50), reason: 1..2000}`.
  - Cek izin `findings:cancel` / `corrective_actions:cancel` di awal; setiap
    item menjalankan `perform(principal, id, 'cancel', {comment: reason})`
    yang sudah menegakkan state workflow, role/SoD, komentar wajib, status
    history, audit trail, dan outbox.
  - Respons `{total, succeeded, failed, results: [{id, ok, status?, code?, message?}]}`
    untuk kegagalan sebagian.

### Mobile

- Model/API/repository/provider komentar; widget `CommentsSection` reusable
  dengan highlight `@mention`, daftar komentar, kirim komentar (online-only),
  loading/error/retry, validasi 1..2000 karakter.
- Pasang `CommentsSection` di detail: temuan, CAPA, rencana audit, jadwal 5S,
  jadwal P3.
- Notifikasi mention bisa di-tap untuk membuka entitas terkait (finding, CAPA,
  audit plan, jadwal 5S, jadwal P3) sambil menandai dibaca.
- Bulk action mobile:
  - `BulkActionApi/Repository`: `cancelFindings`, `cancelCapas`.
  - Layar `/capa/bulk-actions` dari ikon "Aksi massal" di AppBar Temuan &
    CAPA (tampil jika punya `findings:cancel` atau
    `corrective_actions:cancel`).
  - Menampilkan item yang boleh dibatalkan (temuan `open`/`assigned`; CAPA
    `open`/`root_cause_analysis`/`action_planned`), multi-select, alasan
    wajib, dialog konfirmasi destruktif, hasil per item (berhasil/gagal),
    refresh daftar & beranda setelah selesai.

### Deployment

- Terapkan migrasi DB live (`prisma migrate deploy`), build API, sync source
  + `dist` ke `Z:\aims\aims`, reload PM2 `aims-api`, probe endpoint live.
- Deploy mobile build debug dan smoke test komentar + mention + bulk cancel
  di perangkat.

## Non-goals

- Edit/hapus komentar (append-only).
- Komentar pada modul web-only (cases sudah punya endpoint sendiri).
- Bulk action selain cancel (aksi approval/close tetap satu per satu agar
  tidak mendorong approval massal).
- Perubahan web UI.

## Approaches

- **A. Komentar khusus per modul** (tabel/endpoint terpisah findings, CAPA,
  audit, 5S, P3): banyak duplikasi dan migrasi.
- **B. Satu tabel/endpoint komentar polimorfik + access checker per entity**
  (dipilih): satu migrasi, satu modul backend, satu widget mobile; akses tetap
  mengikuti izin & scope tiap modul.
- **C. Bulk action generik di backend untuk semua entity/aksi**: berisiko
  melewati aturan khusus tiap modul. Dipilih: endpoint bulk cancel per modul
  yang memanggil service `perform` yang sudah ada sehingga aturan workflow,
  SoD, dan audit tetap identik dengan aksi satuan.

## Review Focus

- Email seperti `a@b.com` tidak boleh dianggap mention; mention ganda hanya
  satu notifikasi; mention diri sendiri diabaikan; username tidak dikenal
  diabaikan.
- Entity di luar scope/izin harus ditolak (404/403), tidak membocorkan
  komentar.
- Bulk cancel sebagian gagal: item sukses tetap dibatalkan, item gagal
  mengembalikan pesan; alasan wajib; item terminal/state salah gagal; SoD
  tetap ditegakkan oleh `perform`.
- Batas 50 id dan 2000 karakter divalidasi backend dan mobile.
- Migrasi DB idempoten via `prisma migrate deploy`; deploy tidak menimpa
  perubahan backend lain yang sudah ada.
