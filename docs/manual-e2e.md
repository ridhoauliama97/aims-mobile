# AIMS Mobile — Manual E2E Checklist

Use a disposable dev database. The app starts against the LAN API:

```bash
flutter run --dart-define=API_BASE_URL=http://<LAN-IP>:4000
```

1. Log in with a NIK/password that has the `AUDITOR` role. The app shows **Audit Saya**.
2. The list contains only audits where the user is lead or team auditor. The role chip says **Lead** or **Anggota**.
3. Open a scheduled audit. Tap **Mulai Audit**, choose the published checklist, submit. The app opens the checklist.
4. Answer one item **Tidak sesuai** and add a remark. The rail turns red and the item shows a pending badge until sync completes.
5. Turn WiFi off. Answer two more items and take a photo from the camera. All of them stay in the outbox and show **Menunggu sinkron**.
6. Kill the app. Reopen it while WiFi is still off. The audit opens from cache; the queued answers and photos are still there.
7. Turn WiFi on. The banner syncs automatically. Verify on the web/server that each answer exists once and the photo is attached to the right item.
8. On a `non_comply` item, tap **Buat Temuan** (the answer must be synced). Fill the form and save. After sync, the item shows the finding number. If the server is configured for automatic findings, the item shows the auto-created finding instead.
9. Open **Ajukan Audit**. The dialog shows `x/y` answered, photo/finding counts, and blocks submit while the outbox is not empty. Submit. The plan status becomes **submitted**.
10. Open **Profil**. Check the name, roles, version, and pending count. Log out with pending work and choose **Keluar dan pertahankan data**; log in as another auditor and verify none of the first user's cache or queue appears.
11. Log back in as the first user and confirm the retained queue is not flushed under the second user's identity.
