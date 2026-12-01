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
| Phase 2 | Core MVP: Companion, memory, insight, profile, privacy, search | `[x]` kode selesai; browser validated; Android/staging belum |
| Phase 3 | Beta hardening: quality, observability, offline L1 | `[~]` kode selesai; device/Play eksternal |
| Phase 4 | Post-MVP depth | `[~]` scope on-device selesai; remote push/lokalisasi/ops eksternal |

Posisi sekarang: **Phase 2, Phase 3, dan scope on-device Phase 4 code-complete**.
APK release bertanda tangan sudah dibangun untuk sideload ke Galaxy A35. Gate
yang tersisa: validasi Android fisik, remote push provider, lokalisasi English,
Play Console, dan review legal. Lihat
`docs/flutter/05-phase-2-implementation.md`,
`docs/flutter/06-phase-3-beta-hardening.md`, dan
`docs/flutter/07-phase-4-post-mvp.md`.

## Baseline backend

| Item | Nilai |
|---|---|
| OpenAPI | `1.8.0` |
| Schema | `25` |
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
- [x] Design system Night Periwinkle + Poppins/Nunito Sans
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
- [x] Email verification screen
- [x] Unverified-session gate and verification redirect
- [x] Password reset request/confirm
- [x] Session inventory dan revoke-all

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
- [~] Android emulator/device validation: Galaxy A35 partial (install,
  online/offline journal, sync, citations, feedback); conflict/notifications/
  deletion/accessibility pending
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

- [x] List memory
- [x] Detail memory
- [x] Source memory
- [x] Confirm / correct / reject
- [x] Delete memory
- [x] Status: candidate, active, rejected, superseded, deleted
- [x] Sensitive-memory consent screen

### Insights

- [x] List insight
- [x] Request asynchronous insight
- [x] Poll `/insight-jobs/{id}` dengan backoff
- [x] Evidence rows
- [x] Confidence/uncertainty
- [x] Feedback confirm/correct/reject
- [x] Delete insight
- [x] `insufficient_evidence` state
- [x] Stop polling saat screen tidak terlihat
- [x] Scheduled insight opt-in, edit, disable

### Profile, privacy, and new backend surfaces

- [x] Lihat profile
- [x] Logout
- [x] Hapus akun
- [x] Privacy explanation (onboarding + profile section)
- [x] Edit display name
- [x] Edit bahasa
- [x] Edit zona waktu
- [x] Edit gaya komunikasi
- [x] Privacy center: `ai_context_mode` dan `memory_extraction_enabled`
- [x] Memory controls di Profile
- [x] Deletion consequences yang lebih lengkap
- [x] Data export screen
- [x] Entitlement/plan display
- [x] Unified search screen
- [x] Journal-analysis request, polling, inspect, stale state, delete

### Exit criteria

- [x] Memory dan insight UI selesai
- [x] Profile preferences selesai
- [x] Privacy center, search, dan analysis UI selesai
- [blocked] Staging end-to-end
- [~] Browser flow tervalidasi; Android belum

## Phase 3 - Beta Hardening Mobile

### Quality

- [x] Lokalisasi Indonesia (UI + `id_ID`); English tetap Phase 4
- [~] Accessibility pass: semantics utama selesai; device/text-scale pending
- [~] Performance pass: web build selesai; device pending
- [~] Crash reporting dengan redaksi: hooks selesai; provider eksternal
- [~] Error analytics tanpa konten sensitif: telemetry selesai; provider eksternal
- [~] Manual device matrix: Galaxy A35 partial pass (install, journal
  online/offline, sync, citations, feedback); remaining flows pending

### Release

- [~] Privacy policy: draft di `docs/release/privacy-policy-draft.md`
- [~] Account deletion disclosure: layar dan draft selesai; review legal pending
- [ ] Play Store internal testing
- [ ] Play Store closed testing
- [~] Signing key dan release build: panduan selesai; keystore eksternal
- [ ] Store listing assets

### Offline L1

- [x] SQLCipher local database (`sqflite_sqlcipher`)
- [x] Key di Android Keystore / iOS Keychain
- [x] Outbox create/update/delete
- [x] Sync on foreground/resume dan reconnect
- [x] `GET /journal-changes` + cursor
- [x] Conflict detection
- [x] Conflict resolution UI
- [x] Offline/sync indicators
- [x] Cleanup DB/key saat logout dan delete
- [x] Companion/Insights online-only copy

**Exit:** beta closed testing, offline journal sync benar, tidak ada silent
overwrite, account deletion verified, crash-free target, monitoring aktif.
Status: implementasi selesai; eksekusi device/Play/provider eksternal belum.

## Phase 4 - Post-MVP Mobile

Backend sudah menyediakan:

- [x] Journal analysis
- [x] Scheduled insights
- [x] Privacy center / granular consent
- [x] Data export
- [x] Advanced search
- [x] Session inventory dan revoke-all
- [x] Email verification dan password reset

Flutter:

- [x] Journal analysis UI
- [x] Scheduled insight controls
- [x] Privacy center UI
- [x] Data export UI
- [x] Advanced search UI
- [~] Push notifications: pengingat lokal insight selesai; remote FCM/APNs pending
- [x] Encrypted read cache untuk semua GET (SQLCipher, 500 entri)
- [x] Full offline-first jurnal + offline read untuk fitur lain
- [x] Multi-device sync dan conflict resolution jurnal
- [x] Memory graph
- [x] Companion journal citations
- [x] Companion helpful/source feedback
- [ ] Additional localization (English)
- [ ] Cost/model optimization (ops/product)

Catatan: write offline di luar jurnal belum didukung backend. Endpoint
`journal-changes` hanya tersedia untuk jurnal.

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

- [x] Email verification, reset, session, export, privacy, consent screens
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
7. **Phase 4 Flutter-native** - encrypted read cache, full offline jurnal,
   multi-device sync, memory graph, dan pengingat lokal selesai. Remote push,
   English localization, dan cost/model optimization tetap external.

## Verifikasi saat ini

```powershell
.\tool\sync_backend_docs.ps1
dart format .
flutter analyze     # clean
flutter test        # 36 tests passed
flutter build web --release `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1

flutter build apk --release `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=http://192.168.0.106:18080/api/v1
```

Debug APK pernah berhasil dibangun sebelum final visual pass; rebuild dan uji
device pada siklus test berikutnya.

## Catatan

- Browser adalah harness development; target produksi tetap Android.
- Jangan mulai offline sync sebelum staging dan online MVP stabil.
- Jangan tampilkan fitur yang backend-nya belum tersedia.
- Backend snapshots bersifat read-only; edit backend lalu sync.
