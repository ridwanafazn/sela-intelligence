# SELA Mobile - Phase Focus

Sources:

- Backend contract snapshots: `docs/backend/` (synced from `sela-server`).
- Mobile specifications: `docs/flutter/`.
- Product truth: `PRODUCT.md`.
- Backend canonical docs: `C:\Users\Ridwan\Git-v2\sela-server\docs\README.md`.

Sync before changing API models:

```powershell
.\tool\sync_backend_docs.ps1
```

Legend: `[x]` selesai, `[~]` sebagian, `[ ]` belum, `[blocked]` tertahan
dependensi eksternal.

## Ringkasan

| Fase mobile | Fokus | Status |
|---|---|---|
| Phase 1 | Walking skeleton: shell, auth, journal | `[~]` kode selesai; Android/staging belum |
| Phase 2 | Core MVP: Companion, memory, insight, profile, privacy, search | `[~]` Companion selesai; sisanya belum |
| Phase 3 | Beta hardening: quality, observability, offline L1 | `[ ]` |
| Phase 4 | Post-MVP depth | `[~]` backend siap; UI Flutter belum |

Posisi sekarang: **Phase 1 code complete**, gate resmi belum karena staging dan
validasi Android. Backend sudah siap sampai Phase 4B.

## Baseline backend

| Item | Nilai |
|---|---|
| OpenAPI | `1.7.0` |
| Schema | `21` |
| Phase 4A | Journal analysis backend complete |
| Phase 4B | Privacy center dan unified search backend complete |
| Staging | Local Docker + Neon + OpenRouter + Ollama |
| GCP | Deferred |

Baca `docs/backend/SYNC.md` untuk commit sumber dan versi saat sync terakhir.

## Phase 1 - Walking Skeleton

Tujuan: membuktikan jalur mobile -> API -> database untuk auth dan journal.

### Fondasi

- [x] Flutter shell, theme, dan GoRouter
- [x] Stateful bottom navigation
- [x] Environment config (`APP_ENV`, `API_BASE_URL`)
- [x] Design system Dawn Paper + font Lora/Plus Jakarta Sans
- [x] Loading, empty, error states

### Authentication

- [x] Register
- [x] Login
- [x] Refresh token single-flight
- [x] Logout
- [x] Session restore
- [x] Secure token storage
- [x] Re-authenticated account deletion
- [x] Auth state transitions tested
- [ ] Email verification screen
- [ ] Password reset request/confirm
- [ ] Session inventory dan revoke-all

### Journal

- [x] List
- [x] Detail
- [x] Create
- [x] Edit
- [x] Delete
- [x] Search
- [x] Filter status
- [x] Filter tanggal
- [x] Cursor pagination
- [x] Server-side draft
- [x] Autosave setelah 2 detik
- [x] Save status
- [x] Unsaved-changes guard
- [x] `If-Match` optimistic concurrency
- [x] `Idempotency-Key` untuk create
- [x] `GET /journal-changes` client model tersedia di backend

### Validation gate

- [x] Local API + container smoke
- [x] Browser flow 390x844
- [blocked] Staging API validation - GCP/billing
- [ ] Android emulator/device validation
- [~] Offline/network state: baru error state; offline storage Phase 3

**Exit criteria:** register, login, draft, publish, edit, list, delete di
staging; refresh berjalan; ownership test; log bersih; Android berjalan.
Status: kode selesai, staging dan Android belum.

## Phase 2 - Core MVP Mobile

Tujuan: reflection loop lengkap di mobile.

### Companion

- [x] Conversation list
- [x] Create conversation
- [x] Chat history
- [x] Send message
- [x] Idempotent retry
- [x] Loading, error, retry state
- [x] Safety copy / crisis note di onboarding
- [ ] Privacy-aware context indicator

### Memory

- [ ] List memory
- [ ] Detail memory
- [ ] Source memory
- [ ] Confirm / correct / reject
- [ ] Delete memory
- [ ] Status: candidate, active, rejected, superseded, deleted
- [ ] Sensitive-memory consent screen

### Insights

- [ ] List insight
- [ ] Request asynchronous insight
- [ ] Poll `/insight-jobs/{id}` dengan backoff
- [ ] Evidence rows
- [ ] Confidence/uncertainty
- [ ] Feedback confirm/correct/reject
- [ ] Delete insight
- [ ] `insufficient_evidence` state
- [ ] Stop polling saat screen tidak terlihat
- [ ] Scheduled insight opt-in, edit, disable

### Profile, privacy, and new backend surfaces

- [x] Lihat profile
- [x] Logout
- [x] Hapus akun
- [~] Privacy explanation (onboarding + profile section)
- [ ] Edit display name
- [ ] Edit bahasa
- [ ] Edit zona waktu
- [ ] Edit gaya komunikasi
- [ ] Privacy center: `ai_context_mode` dan `memory_extraction_enabled`
- [ ] Memory controls di Profile
- [ ] Deletion consequences yang lebih lengkap
- [ ] Data export screen
- [ ] Entitlement/plan display
- [ ] Unified search screen
- [ ] Journal-analysis request, polling, inspect, stale state, delete

### Exit criteria

- [ ] Memory dan insight UI selesai
- [ ] Profile preferences selesai
- [ ] Privacy center, search, dan analysis UI selesai
- [blocked] Staging end-to-end
- [~] Companion sudah berjalan, belum divalidasi staging

## Phase 3 - Beta Hardening Mobile

### Quality

- [~] Lokalisasi Indonesia (UI + `id_ID`)
- [ ] Accessibility pass
- [ ] Performance pass
- [ ] Crash reporting dengan redaksi
- [ ] Error analytics tanpa konten sensitif
- [ ] Manual device matrix

### Release

- [ ] Privacy policy
- [ ] Account deletion disclosure
- [ ] Play Store internal testing
- [ ] Play Store closed testing
- [ ] Signing key dan release build
- [ ] Store listing assets

### Offline L1

- [ ] Drift + SQLCipher
- [ ] Key di Android Keystore / iOS Keychain
- [ ] Outbox create/update/delete
- [ ] Sync on foreground/resume
- [ ] `GET /journal-changes` + cursor
- [ ] Conflict detection
- [ ] Conflict resolution UI
- [ ] Offline/sync indicators
- [ ] Cleanup DB/key saat logout dan delete
- [ ] Companion/Insights online-only copy

**Exit:** beta closed testing, offline journal sync benar, tidak ada silent
overwrite, account deletion verified, crash-free target, monitoring aktif.

## Phase 4 - Post-MVP Mobile

Backend sudah menyediakan:

- [x] Journal analysis
- [x] Scheduled insights
- [x] Privacy center / granular consent
- [x] Data export
- [x] Advanced search
- [x] Session inventory dan revoke-all
- [x] Email verification dan password reset

Flutter masih perlu:

- [ ] Journal analysis UI
- [ ] Scheduled insight controls
- [ ] Privacy center UI
- [ ] Data export UI
- [ ] Advanced search UI
- [ ] Push notifications
- [ ] Encrypted read cache
- [ ] Full offline-first
- [ ] Multi-device sync dan conflict resolution
- [ ] Memory graph
- [ ] Additional localization
- [ ] Cost/model optimization (ops/product)

## Pre-public gate (di luar Phase 1-4)

Backend selesai:

- [x] Email verification
- [x] Password reset
- [x] Subscription/entitlement state
- [x] Data export
- [x] Consent + adult/legal gate
- [x] Session inventory dan revoke-all
- [x] Privacy preferences
- [x] Unified search

Mobile/eksternal:

- [ ] Email verification, reset, session, export, privacy, consent screens
- [ ] Payment webhook (Midtrans/Xendit/Play Billing)
- [ ] Free vs premium limit enforcement
- [ ] Admin/support tooling
- [ ] Privacy policy + terms
- [ ] Review crisis resources Indonesia
- [ ] Play Console + signing
- [ ] Budget AI per user/global untuk multi-user

## Ketergantungan backend per fase mobile

| Fase mobile | Backend yang dibutuhkan | Status backend |
|---|---|---|
| Phase 1 | Auth, profile, journal, draft, version | `[x]` frozen + pre-public auth |
| Phase 2 | Companion, memory, insight, feedback, deletion, privacy, search, analysis | `[x]` |
| Phase 3 | `/journal-changes`, observability, backup, release policy | `[x]` backend; hosted alerts deferred |
| Phase 4 | Journal analysis, scheduled insights, export, privacy, search | `[x]` backend |

## Urutan eksekusi yang disarankan

1. **Contract sync** - jalankan `tool/sync_backend_docs.ps1`, baca `SYNC.md`.
2. **Phase 1 validation** - staging dan Android saat tersedia.
3. **Phase 2 mobile** - Insights, memory review, profile preferences.
4. **New backend surfaces** - email/reset/session, privacy, search, analysis,
   export, entitlement.
5. **Phase 3 mobile** - accessibility, performance, crash reporting, Play
   closed testing.
6. **Offline L1** - setelah online MVP stabil.
7. **Phase 4 Flutter-native** - push, cache, full offline, multi-device,
   localization.

## Verifikasi saat ini

```powershell
.\tool\sync_backend_docs.ps1
dart format .
flutter analyze     # clean
flutter test        # 12 tests passed
flutter build web --release `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1
```

Debug APK pernah berhasil dibangun sebelum final visual pass; rebuild dan uji
device pada siklus test berikutnya.

## Catatan

- Browser adalah harness development; target produksi tetap Android.
- Jangan mulai offline sync sebelum staging dan online MVP stabil.
- Jangan tampilkan fitur yang backend-nya belum tersedia.
- Backend snapshots bersifat read-only; edit backend lalu sync.
