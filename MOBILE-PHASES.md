# SELA Mobile — Phase Focus

Acuan lokal: `docs/flutter/*` dan `docs/shared/09-roadmap.md`.
Sumber kanonik: `C:\Users\Ridwan\Documents\Default Project\sela-documentation`.
Checklist ini adalah ringkasan turunan, bukan salinan verbatim; status diambil
dari kondisi repo mobile saat ini.

Legend: ✅ selesai · 🟡 sebagian · ⬜ belum · ⛔ terblokir

## Ringkasan

| Fase mobile | Fokus | Status |
|---|---|---|
| Phase 1 | Walking skeleton: shell, auth, journal | 🟡 kode selesai; Android/staging belum |
| Phase 2 | Core MVP: Companion, memory, insight, profile | 🟡 Companion ✅; memory/insight ⬜ |
| Phase 3 | Beta hardening: quality, observability, offline L1 | ⬜ |
| Phase 4 | Post-MVP depth | ⬜ |

Posisi sekarang: **Phase 1 code complete**, gate resmi belum karena staging
(billing) dan validasi Android (dijadwalkan bulan depan).

## Phase 1 — Walking Skeleton

Tujuan: membuktikan jalur mobile → API → database untuk auth dan journal.

### Fondasi

- ✅ Flutter shell, theme, dan GoRouter
- ✅ Stateful bottom navigation
- ✅ Environment config (`APP_ENV`, `API_BASE_URL`)
- ✅ Design system Dawn Paper + font Lora/Plus Jakarta Sans
- ✅ Loading, empty, error states

### Authentication

- ✅ Register
- ✅ Login
- ✅ Refresh token single-flight
- ✅ Logout
- ✅ Session restore
- ✅ Secure token storage
- ✅ Re-authenticated account deletion
- ✅ Auth state transitions tested

### Journal

- ✅ List
- ✅ Detail
- ✅ Create
- ✅ Edit
- ✅ Delete
- ✅ Search
- ✅ Filter status
- ✅ Filter tanggal
- ✅ Cursor pagination
- ✅ Server-side draft
- ✅ Autosave setelah 2 detik
- ✅ Save status (belum tersimpan, menyimpan, draf tersimpan, gagal)
- ✅ Unsaved-changes guard
- ✅ `If-Match` optimistic concurrency
- ✅ `Idempotency-Key` untuk create

### Validation gate

- ✅ Local API + container smoke
- ✅ Browser flow 390×844 (login, list, detail, autosave)
- ⬜ Staging API validation ⛔ billing
- ⬜ Android emulator/device validation — dijadwalkan bulan depan
- 🟡 Offline/network state: baru error state; offline storage Phase 3

**Exit criteria resmi:** register, login, draft, publish, edit, list, delete di
staging; refresh berjalan; ownership test; log bersih; Android berjalan.
Status: kode ✅, staging ⛔, Android ⬜.

## Phase 2 — Core MVP Mobile

Tujuan: reflection loop lengkap di mobile.

### Companion

- ✅ Conversation list
- ✅ Create conversation
- ✅ Chat history
- ✅ Send message
- ✅ Idempotent retry
- ✅ Loading, error, retry state
- ✅ Safety copy / crisis note di onboarding

### Memory

- ⬜ List memory
- ⬜ Detail memory
- ⬜ Source memory
- ⬜ Confirm / correct / reject
- ⬜ Delete memory
- ⬜ Status: candidate, active, rejected, superseded, deleted

### Insights

- ⬜ List insight
- ⬜ Request asynchronous insight
- ⬜ Poll `/insight-jobs/{id}` dengan backoff
- ⬜ Evidence rows
- ⬜ Confidence/uncertainty
- ⬜ Feedback confirm/correct/reject
- ⬜ Delete insight
- ⬜ `insufficient_evidence` state
- ⬜ Stop polling saat screen tidak terlihat

### Profile dan privacy

- ✅ Lihat profile
- ✅ Logout
- ✅ Hapus akun
- 🟡 Privacy explanation (onboarding + profile section)
- ⬜ Edit display name
- ⬜ Edit bahasa
- ⬜ Edit zona waktu
- ⬜ Edit gaya komunikasi
- ⬜ Memory controls di Profile
- ⬜ Deletion consequences yang lebih lengkap

### Exit criteria

- ⬜ Memory dan insight UI selesai
- ⬜ Profile preferences selesai
- ⬜ Staging end-to-end ⛔ billing
- 🟡 Companion sudah berjalan, tetapi belum divalidasi staging

## Phase 3 — Beta Hardening Mobile

### Quality

- 🟡 Lokalisasi Indonesia (UI + `id_ID`)
- ⬜ Accessibility pass
- ⬜ Performance pass
- ⬜ Crash reporting dengan redaksi
- ⬜ Error analytics tanpa konten sensitif
- ⬜ Manual device matrix

### Release

- ⬜ Privacy policy
- ⬜ Account deletion disclosure
- ⬜ Play Store internal testing
- ⬜ Play Store closed testing
- ⬜ Signing key dan release build
- ⬜ Store listing assets

### Offline L1

- ⬜ Drift + SQLCipher
- ⬜ Key di Android Keystore / iOS Keychain
- ⬜ Outbox create/update/delete
- ⬜ Sync on foreground/resume
- ⬜ `GET /journal-changes` + cursor
- ⬜ Conflict detection
- ⬜ Conflict resolution UI
- ⬜ Offline/sync indicators
- ⬜ Cleanup DB/key saat logout dan delete
- ⬜ Companion/Insights online-only copy

**Exit:** beta closed testing, offline journal sync benar, tidak ada silent
overwrite, account deletion verified, crash-free target, monitoring aktif.

## Phase 4 — Post-MVP Mobile

- ⬜ Journal analysis
- ⬜ Scheduled insights
- ⬜ Privacy center / granular consent
- ⬜ Data export
- ⬜ Push notifications
- ⬜ Encrypted read cache
- ⬜ Full offline-first
- ⬜ Multi-device sync dan conflict resolution
- ⬜ Advanced search
- ⬜ Memory graph
- ⬜ Additional localization
- ⬜ Cost/model optimization

## Pre-public gate (di luar Phase 1–4)

Wajib sebelum pengguna lain membayar:

- ⬜ Email verification
- ⬜ Password reset
- ⬜ Subscription + entitlement
- ⬜ Payment webhook (Midtrans/Xendit/Play Billing)
- ⬜ Free vs premium limit enforcement
- ⬜ Data export
- ⬜ Admin/support tooling
- ⬜ Consent + age gating
- ⬜ Privacy policy + terms
- ⬜ Review crisis resources Indonesia
- ⬜ Play Console + signing
- ⬜ Budget AI per user/global untuk multi-user

## Ketergantungan backend per fase mobile

| Fase mobile | Backend yang dibutuhkan | Status backend |
|---|---|---|
| Phase 1 | Auth, profile, journal, draft, version | ✅ frozen |
| Phase 2 | Companion, memory, insight, feedback, deletion | ✅ frozen |
| Phase 3 | `/journal-changes`, observability, backup, release policy | ⬜ Phase 3 |
| Phase 4 | Journal analysis, scheduled insights, export | ⬜ Phase 4 |

## Urutan eksekusi yang disarankan

1. **Phase 1 validation** — staging saat billing aktif; Android bulan depan.
2. **Phase 2 mobile** — Insights, memory review, profile preferences.
3. **Phase 3 mobile** — accessibility, performance, crash reporting, Play
   closed testing.
4. **Offline L1** — hanya setelah online MVP stabil.
5. **Phase 4** — berdasarkan bukti penggunaan.

## Verifikasi saat ini

```powershell
dart format .
flutter analyze     # clean
flutter test        # 12 tests passed
flutter build web --release \
  --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1
```

Debug APK pernah berhasil dibangun sebelum final visual pass; rebuild dan uji
device pada siklus test berikutnya.

## Catatan

- Browser adalah harness development; target produksi tetap Android.
- Jangan mulai offline sync sebelum staging dan online MVP stabil.
- Jangan tampilkan fitur yang backend-nya belum tersedia.
- Docs package OpenAPI 1.2.0; repo backend 1.3.0 — gunakan repo sebagai canonical
  sampai dokumen direkonsiliasi.
