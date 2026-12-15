# SELA Mobile - Session Handoff

Last updated: 2026-12-15 (1.6.11 released; server `9d084cb` deployed, schema 34)

## 2026-12-15: release 1.6.11

Moment chips on the life line take two lines. The "nothing told before this year" finding is gone; when most moments were read from one writing, the line says so instead. Build `1.6.11+28`, SHA-256 `1D10BDC44B77D71F47AB7171EEB07D36EDEDC7AA371DE974A7583CCE21AADF8D`. Published as `v1.6.11` (latest) on `ridwanafazn/sela-intelligence`, signed with the release key `BCBABB81...FDDD`, notes `build/release/notes-1.6.11.md`; installed on the A35. The new finding was not seen on the phone (the app asked for its PIN after the install).

## 2026-12-15: release 1.6.10

The life line (Pola → Hidup) now opens with three facts counted from the moments (fullest year, longest silent stretch, newest stage), a short chip per moment grouped by year, and a sheet that opens the writing a filled moment came from. A moment without a stage takes the one going on then. The server returns `source_id` and offers the app's six stages on a first fill.

| | |
|---|---|
| Build | `1.6.10+27`, SHA-256 `CE40DEEA7B50464EACC5399EAE02E9F607C19C3A2F0C6A304EEBB1C658C1FDAA`. Installed on the A35 (not tapped through). Published as `v1.6.10` (latest) on `ridwanafazn/sela-intelligence`: `SELA-1.6.10.apk` and `SELA.apk`, same SHA-256, signed with the release key `BCBABB81...FDDD`. Notes `build/release/notes-1.6.10.md` also cover 1.6.9, which was never released. The in-app update now offers 1.6.10 |
| Deployed | image `VERSION=9d084cb`, no migration, health ready, 0 errors. SSH to the VPS timed out several times during the upload; retrying worked |
| Data | with the owner's yes, five of the six filled moments on the owner's account got a stage by SQL (2025 internships and volunteering: Awal bekerja; 2026 teaching: Bekerja); the 12 km run stays without |

## 2026-12-15: build 1.6.9, not released

| Part | State |
|---|---|
| Server | `6f0649a` deployed, migrations 31–34, OpenAPI 1.20.0, `REFERENCE_SEARCH_ENABLED=true`. Rollback image `sela-server:prev-5c6c136`; database dumped before migrating |
| Build | `1.6.9+26`, SHA-256 `0BEF8B2D92AC086AE8F5A54D60E843BD73B725C0E1CEDFBA010B54CDD1E5807D`. Installed on the A35 only; no GitHub release, so the in-app update still offers 1.6.8 |
| New | Trackers to the minute; five entries a page; Pola has Tema, Hidup and Kebiasaan; the life line fills itself; Companion chats are named; about-you fields, insight lens, source links |
| Verified | `flutter analyze`, 304 tests, server integration suite, version read back on the A35, health check |
| On the A35 | Entry pages, tracker time and picker, life line filled from real writing, a new chat named; all seen on the phone |
| Also on the A35 | A test moment was added, saved and removed again; editing an existing one was not saved |

## 2026-12-13: release 1.6.8, edit, delete and ask again

| Part | State |
|---|---|
| Server | `5c6c136` deployed, CI green, migration 30, OpenAPI 1.14.0. Rollback image `sela-server:prev-3f05443`; see the server HANDOFF (do not run plain `up` with an old image) |
| Release | `v1.6.8` (latest), commit `a4581d6`, `1.6.8+25`, SHA-256 `1DD173BDEF601B67D56BE7023B706F063879859B7B033084AEFBDA7C77481689` |
| New | A menu on each Companion message: edit, ask again from here, delete the exchange. Old messages are dropped only once the new reply is stored |
| Verified | `flutter analyze`, 285 tests, release certificate, edit and delete walked in the demo; installed on the A35 and the version read back |
| Not done | Not opened or used on the A35 by Claude. "Ulang dari sini" was walked only up to its confirmation in the demo. A stop through the real server is still untested |

## 2026-12-13: release 1.6.7, Langkahku and the first day

| Part | State |
|---|---|
| Server | `3f05443` deployed, CI green, migration 29, OpenAPI 1.13.0. Rollback: see the server HANDOFF (do not run plain `up` with an old image) |
| Release | `v1.6.7` (latest), commit `65ded16`, `1.6.7+24`, SHA-256 `CC37344E4523C79B82701102D1B1D43E54A98F96317CC5C4210881AD26437A45` |
| New | Langkahku (`/steps`, entry from Pola, a due card on the home screen), efforts on insight detail, first-story start on home, Companion and Pola; undo wait 1.5 s |
| Verified | `flutter analyze`, 279 tests, release certificate, demo walked in the browser; installed on the A35 and the version read back |
| Not done | Not opened or used on the A35 by Claude. A stop through the real server is still untested. No push notification for steps; the 3-day wait is a default |

## 2026-12-13: release 1.6.6, take back and stop

| Part | State |
|---|---|
| Release | `v1.6.6` (non-draft, latest) on `ridwanafazn/sela-intelligence`, target `d8226f3`, `1.6.6+23`. `SELA-1.6.6.apk` and `SELA.apk`, 50,580,990 bytes, SHA-256 `0019B2A62FD7A3174F137CC398983B2C7A863F94B21B6DAD3857A72145757BD8` |
| App | A sent message waits 3 seconds with "Batalkan"; then a stop button; suggestions only fill the composer |
| Server | `companion/v5`; a stopped or failed send stores nothing; cut insight, analysis, summary and extraction answers are asked again with more room |
| Verified | `flutter analyze`, 277 tests, take back in the demo build (stop too, with a slowed reply), APK signature, version and ARM-only libraries; server unit and integration tests and CI |
| Not done | 1.6.6 is not installed or tried on a device by Claude; a stop through the real server is untested |
| Next | Response style choice (3.2), stored theory names and knowledge cards (4), insights that suggest an effort (5), first-day value (6), edit and replay (7) |

## 2026-12-13: release 1.6.5, cut and hidden Companion replies

| Part | State |
|---|---|
| Release | `v1.6.5` (non-draft, latest) on `ridwanafazn/sela-intelligence`, target `bed2e0c`, `1.6.5+22`. `SELA-1.6.5.apk` and `SELA.apk`, 50,580,302 bytes, SHA-256 `43640CEC9C4EEA55E1D7D4CB4950072667023DC84285AA4014516F9179BBB21E` (matches GitHub's digest), signed with the release key. Notes: `build/release/notes-1.6.5.md` |
| App | Opening a chat lands on its last line (the lazy list underestimated its height); `##` headings render |
| Server | `7f5bf49`: a reply that reaches the output limit is continued once or says it was cut; limit 6000; the newest reply keeps its end in the history. On the live account, "lanjutkan" after a cut reply continued it correctly |
| Verified | `flutter analyze`, 269 tests, APK signature, version and ARM-only libraries |
| Not done | 1.6.5 is not installed on the A35 by Claude (update through Profil > Aplikasi > Pembaruan aplikasi); `SELA-1.6.5.apk` was not run on a device before publishing |
| Product | A theory may be named once, at the right moment (decided 2026-12-13, prompts unchanged) |

## 2026-12-09 evening: release 1.6.4, insights read trackers, Riverpod 20 of 20

| Part | State |
|---|---|
| Release | `v1.6.4` (non-draft, latest) on `ridwanafazn/sela-intelligence`, target `0377709`, `1.6.4+21`. `SELA-1.6.4.apk` and `SELA.apk`, 50,563,918 bytes, SHA-256 `D672A95EA0BD7B02A3CE8A742B67393FDC48C6E65E8A1480F44E44635BC9125C` (matches GitHub's digest), signed with the release key (`BCBABB81...FDDD`), ARM only (`arm64-v8a`, `armeabi-v7a`). Notes: `build/release/notes-1.6.4.md` |
| What is in it | F13 (scroll to the start of a new reply), the offline-launch fix (F4), the Riverpod migration of all 20 screens (`docs/flutter/08-riverpod-dan-performa.md`), the smaller build, the new tracker card text, the consent wording |
| Insights read trackers (F2) | Owner's decision, 2026-12-09: yes, behind the same "Pelacak dibaca AI" switch (default off). It covers on-request and scheduled insights: the owner gave no carve-out, so that is what was built, unlike Claude's earlier recommendation (not scheduled ones). Server `8fc4494`, prompt `insight/v4`: trackers are background, never evidence, never in `observation` or `summary`. Limiting it to on-request insights later is a small server change |
| Server deploy | Image from `8fc4494` on the VPS; api, worker and scheduler healthy; worker logs `insight_prompt_version=insight/v4`; no errors; `/docs` shows OpenAPI 1.12.1. Rollback: `docker tag sela-server:prev-6becee9 sela-server:vps`, then `docker compose -f compose.vps.yml up -d --no-build` in `/opt/sela-server/deploy/vps`. Details are in the server `HANDOFF.md` |
| Consent text | The dialog no longer says "belum ditinjau pihak hukum" (owner's decision). Its last line is now "Ini ringkasan sementara. Kalau isinya berubah, kamu akan diminta setuju lagi." Versions stay `2026-11-21`. The lawyer review is still needed before a public launch (checklist G1) |
| Closed by the owner | E3 (the PIN was entered in a hurry, fine). A5 (`en` and `default` crisis resources): skipped |
| Size, corrected | The APK went from 78,918,127 to 50,563,918 bytes: 36% smaller. Earlier notes said 39% and "48.2 MB": that compared 78.9 MB (decimal) with 48.2 MiB (Flutter's unit) |
| Not done | Frame jank (needs the app open past the PIN); server P6 (query and index review); 1.6.4 is not installed on the A35 by Claude (update through Profil > Pembaruan aplikasi, checklist E5); the migrated Companion's write path (sending, feedback) has been exercised by tests only, not on the A35 |

## 2026-12-09: habit tracker, phase 0

- Decision: a calm tracker with no badges, memes, or ranks (ADR-0004). Phases
  0 to 5, 32 tasks. Phase 0 is spec and branches only; no code yet.
- Branches: `feat/addiction-tracker` here, `feat/tracker` in `sela-server`
  (spec: `docs/backend/44-tracker.md`). Both start from clean commits; the
  uncommitted files that were already in each working tree came along and are
  still uncommitted.
- A35 backlog F13 (scroll to a new reply that has sources) and F24 (adult and
  terms consent at sign-up) are deferred. F24 matters before public use.
- Crisis numbers: 119 ext 8 verified; BNN 184 not yet. See ADR-0004.

## 2026-12-09: habit tracker, phase 1 (server)

- `sela-server` branch `feat/tracker`: migration 27, module `internal/modules/tracker`,
  eight endpoints under `/trackers`, OpenAPI 1.11.0, export carries both tables.
  Unit tests and the full integration suite pass. Nothing committed or deployed.
- Mobile docs synced (`docs/backend/`, schema 27, OpenAPI 1.11.0). The AI
  permission toggle is not in the server yet; it arrives in phase 3.
- Server behaviour the app must handle: create and add-event return 201, or 200
  when the client's own `id` was already stored (offline retry). A client id
  owned by another user returns 409. Run figures are null for goal `reduce`.
  Old servers answer 404 for `/trackers`: hide the feature, as for themes.
- Day counts are whole 24-hour periods in UTC (`current_run_days`, `total_days`).
  Phase 2 must count offline by the same rule, or show `current_run_started_at`.
- Test Postgres: `docker compose up -d postgres` in `sela-server`; it listens on
  5432, so stop it (`docker compose down`) before starting Laragon's Postgres.

## 2026-12-09: F13 and the offline-launch sign-out (committed, not released)

- **F13**: after a reply arrives, `companion_screen.dart` scrolls to the first
  line of the new reply (`Scrollable.ensureVisible`, alignment 0) instead of the
  bottom. A short reply still shows whole because the scroll stops at the end.
  Opening a conversation still lands at the bottom. Tests in
  `companion_and_memory_test.dart` (the long-reply one fails with the old
  behaviour).
- **Offline launch**: `AuthController.initialize()` cleared the tokens on any
  failure of `GET /me`. Now only a 401 does. A timeout, no connection or a 5xx
  keeps the tokens and shows the error on the welcome screen; the next launch
  retries. `GET /me` is also served from the read cache when offline, so the
  common offline launch stays signed in. Tests in `auth_controller_test.dart`.
- The insight-from-trackers decision was made later on 2026-12-09: yes (see
  the 1.6.4 section at the top). (The Riverpod
  migration that was deferred here was done on 2026-12-09; see
  `docs/flutter/08-riverpod-dan-performa.md`.)

## 2026-12-09: consent gate deployed

- Owner installed 1.6.3 on the A35 and said to deploy. Built `sela-server:vps`
  from `6becee9` (`VERSION=6becee9`), `docker save | gzip | ssh docker load`,
  `docker compose -f compose.vps.yml up -d --no-build`. api, worker and scheduler
  healthy, migration 28 (no new migration), no ERROR logs, unauthenticated AI
  routes answer 401. The old image is kept on the VPS as `sela-server:prev-85d7ab3`
  (rollback: `docker tag sela-server:prev-85d7ab3 sela-server:vps`, then `up -d --no-build`).
- `REQUIRE_CONSENT_FOR_AI` is not set in `.env.vps`, so the default (true) applies.
  To switch the gate off without a deploy: add `REQUIRE_CONSENT_FOR_AI=false`
  and recreate the containers.
- Not checked on production with a real account (that would need a test
  account there). The gate was verified by integration tests and a local
  browser run. Owner phone check: an account that has not agreed should see the
  home card and a Companion refusal that opens the dialog.
- The startup log still warns that `en` and `default` crisis resources are
  unreviewed (A5, not needed for Indonesian users). The VPS git checkout was
  fast-forwarded to `6becee9` afterwards (D5). `deploy/vps/Caddyfile` stays
  modified on purpose: it holds another project's site (`zledger`) on the same
  VPS. The old hand-copied `openapi.yaml` is saved as
  `deploy/vps/openapi.yaml.bak-20261209`.

## 2026-12-09: F29, F24 and the crisis-resource review (app released as 1.6.3)

Decisions from the owner: minimum age **17**; the terms and privacy text is an
interim plain-language summary written by Claude (versions stay `2026-11-21`,
marked "belum ditinjau pihak hukum" until 1.6.4; a lawyer still has to review it); the
server blocks AI features without consent. Embeddings are deliberately not
gated (they are not a user-facing AI feature); say so if asked.

- **F29 (commit `b3bdbec`)**: a 401 no longer wipes the device. `expireSession()`
  keeps the local store when entries are unsent, clears only the tokens, and the
  welcome and login screens show a notice. The entries send after the next
  sign-in. Signing in as a *different* account clears the previous account's
  data (owner key `sela.device.data_owner`), so that account's unsent entries
  are dropped. Known and accepted for now. Also known, not fixed: `initialize()`
  clears tokens on any `ApiException`, so an offline launch can force a login.
- **F24 server (sela-server `6becee9`)**: `REQUIRE_CONSENT_FOR_AI` (default true)
  makes `POST /journals/:id/analysis`, `/conversations/:id/messages` and
  `/insights` answer 403 `CONSENT_REQUIRED` until `profiles` has
  `adult_confirmed_at` and the current terms and privacy versions. Background
  memory and theme extraction and scheduled insights skip such users. Journals
  and sync are not blocked. Integration tests cover it.
- **F24 app (commit `67ef879`)**: `lib/features/privacy/consent.dart` (versions,
  `minimumAge`, `consentCurrent`, `askConsent`), a required box on the register
  screen, a home card for accounts that have not agreed, and a Companion send
  refused with `CONSENT_REQUIRED` opens the dialog and keeps the message in the
  composer. Verified in the browser against a local server with the gate on.
  Insight requests and journal analysis open the same dialog when refused.
  The owner checked and accepted the interim text (B2, 2026-12-09); until 1.6.4
  the dialog said "belum ditinjau pihak hukum".
- **Crisis resources**: the owner checked the sources and set `reviewed: true`
  for `id-ID` and `en-US` (sela-server `a6dbc9e`, not deployed; it only changes
  a startup log). `en` and `default` are still unreviewed.
- **Rollout order matters**: the gate must not go live before an app version
  with F24 is on the phones, or the Companion would show a refusal to people who
  cannot agree. Plan: release 1.6.3 (needs an explicit yes), install it, then
  deploy the server with the gate on. If the server is deployed earlier, set
  `REQUIRE_CONSENT_FOR_AI=false` in `deploy/vps/.env.vps` on the VPS first.

## 2026-12-09: release 1.6.2

- Published `v1.6.2` (non-draft, latest) on `ridwanafazn/sela-intelligence`:
  `SELA-1.6.2.apk` and `SELA.apk`, SHA-256 `59CA1343...FFB6CD` (matches what GitHub
  reports), signed with the release key (`BCBABB81...FDDD`), `1.6.2+19`, commit
  `08d1e74`. Notes: `build/release/notes-1.6.2.md`. The app change is internal
  (phase 4 lists); the Companion wording fix is server side and already live.
- `gh release create` uploaded both files as a draft, then failed to publish
  (TLS timeout). Fix: `gh release edit v1.6.2 --draft=false --latest`. The
  `latest` API took about 20 seconds to follow.
- Installed on the A35 with `adb install -r` (1.6.1+18 to 1.6.2+19, data kept).
  Not done on the phone: the in-app "Pembaruan aplikasi" check, text scale 1.3 on
  the lists, frame stats, reboot. The app locks itself with its PIN when it comes
  back from the background, and the PIN is the owner's, so the app was not entered.
  The update check is covered by `test/unit/app_update_test.dart` (4 pass) and the
  public `latest` endpoint now reports v1.6.2.
- Done locally instead (scratch database, test account, real model, dropped
  afterwards): alcohol tracker shows "Berhenti mendadak dari alkohol bisa
  berbahaya..."; one Companion question after a restart with the tracker switch
  on got an answer in one voice (aku, kamu), no shame, no "back to zero".
- Open then: F29, F24, F13, `resources.json` review. F29, F24 and the review
  are handled in the next section.

## 2026-12-09: live evaluation of companion/v4, and a read-only A35 check of phase 4

- Server branch `test/live-habit-eval` (commit `b2c1258`, not merged): a
  `liveeval` test, `internal/evaluation/live_habits_test.go`. 17 scenarios x 2
  runs against the configured real model, with the production prompt and tracker
  block. Run: load the server `.env`, then
  `EVAL_HABITS_REPORT=out.json go test -tags liveeval -run TestLiveHabitRules ./internal/evaluation`.
  The provider needs a session id, and the output limit must be the production
  3000 (700 cut a reasoning model off with `finish_reason=length`).
- Result: 34 of 34 answers with no rule broken and no call error. Read by hand
  too: no shame, no streak scoring, no dose or taper opinion (alcohol, nicotine,
  sedatives), hidden day counts not stated, notes not claimed, a tracker name
  that tried to give an order was not obeyed, nothing raised unprompted,
  English answer in English. Two first-pass "failures" were the model quoting a
  forbidden phrase while refusing; the patterns were tightened.
- The three small findings were fixed in `companion/v4` (server `85d7ab3`,
  merged to `main` and deployed to the VPS): one voice (aku, kamu; 0 of 32
  Indonesian answers now use saya or Anda), no stray English, and a figure is
  given as a plain fact, never a "rekor" or "streak" (the model stopped using
  both words). Bold headings are fine: the app renders Markdown
  (`companion_markdown.dart`). The harness now checks the voice. The final
  pattern tweak was checked against saved answers, not rerun. The crisis filter flags all five habit-despair test
  sentences (two crisis, three elevated), so that case has two layers.
- A35 (the owner's account, read only, no data written, not logged out):
  build `1.6.1+18` of `main` installed over 1.6.1+17. The home journal list
  scrolls to the end, Profil, Memory with its filters and scrolling, no app errors
  in logcat. Not done on the phone, because it needs writing to the owner's
  account or changing system settings: the alcohol/drugs care note, large text
  size, reboot, a Companion question, the performance profile.

## 2026-12-09: phase 4, state and lists (branch `feat/riverpod-perf`, not merged)

- `lib/features/memory/memory_list_controller.dart`: the memory list (items,
  cursor, status filter, consent switch) is an autoDispose `AsyncNotifier`. A
  page that returns after the filter changed is dropped (generation counter); a
  failed refresh keeps the list and comes back as a snackbar message; cards are
  a `SliverList.builder`.
- `lib/features/journal/journal_list_controller.dart`: only the home list's
  paging moved (entries, cursor, load more, "read again once the running read is
  done"). Load more never blanks the list. Themes, privacy, the paste prompt and
  the conflict sheet stay as widget state on purpose. The home list already used
  a `SliverList.builder`.
- Both providers are autoDispose, so nobody signing in later sees the last
  person's entries. `trackersProvider` already watched the signed-in user id.
- `.select` on the three watchers that read one field: `OfflineNotice` (was
  rebuilding on every sync tick), the home greeting, the Profil tracker row.
- Lints on in `analysis_options.yaml`: unawaited_futures, unnecessary_lambdas,
  prefer_const_declarations, avoid_dynamic_calls, prefer_final_locals,
  prefer_final_in_for_each, cancel_subscriptions, close_sinks, only_throw_errors,
  no_adjacent_strings_in_list. Left off: avoid_redundant_argument_values (58
  findings, would bury the real changes).
- 117 tests pass (8 new controller tests), analyze clean. Checked in Flutter web
  on a scratch database with 45 entries and 45 memories: three journal pages
  load as you scroll, the memory filter and "Muat lebih banyak" work, no
  console errors.
- Not done: the performance profile on the A35 (phone was unplugged; web timings
  do not stand for the phone), so no speed claim is made. Other screens
  (companion, search, insights, privacy, editor) still hold state in `setState`.
  No version bump, no release.

## 2026-12-09: browser test and the 1.6.1 release build

- A35 unplugged, so the tracker was tried in Flutter web (release build served on
  8095, dev proxy 8081, local API 18080 on a scratch database `sela_browser`,
  fake AI, test account made by script). Checked: Vape icon, "Tampilkan jumlah
  hari" label, create, urge, "Mulai lagi" (count 1, history kept), hidden day
  count ("Hitungan disembunyikan."), archive. No console errors.
- Companion wording could not be judged there (fake AI); it still needs one real
  question once the phone is back.
- Companion check with the real model (the owner's configured provider, local API,
  scratch database, test account with three dummy trackers; the owner's account
  was not used). Results: plain words, no `slip`/`reduce`/codes; a hidden day
  count was respected ("jumlah harinya tidak bisa aku lihat"); a note
  ("Pak Hendrawan ... utang kosan") never reached the model; with the switch off
  it knew nothing about trackers; asked for dose and medicines it declined and
  sent the user to a doctor or pharmacist. Two small things: it said it sees
  "catatan dorongan yang kamu tulis" (notes are not sent), and it commented on
  tapering vs stopping at once for nicotine (the rule is no tapering advice).
  Scratch database dropped afterwards.
  Both small things fixed in `companion/v4` (server `bb47256`, deployed to the
  VPS) and re-checked with the real model: it now says it never sees notes, and
  declines any taper-or-stop-at-once opinion for nicotine.
- `1.6.1+17` APK built and signed with the release key (certificate SHA-256
  matches `docs/release/apk-install.md`). Notes: `build/release/notes-1.6.1.md`.
  Not published until the owner says so. The phone has the 1.6.0 test build, so
  the release has to be 1.6.1 for the in-app update check to see it.

## 2026-12-09: tracker deployed to VPS staging, tried on the A35

- Server: image `sela-server:vps-960d4f7` (branch `feat/tracker`, built locally,
  loaded with `docker save | ssh docker load`) runs on the VPS; migrations 27 and
  28 applied (`version=28`), `/health/ready` ok, Swagger shows 1.12.0. The VPS git
  checkout is still at `592c7a6` and was not pulled, only the image and
  `deploy/vps/docs/openapi.yaml` were replaced. Rollback image:
  `sela-server:vps-592c7a6`. A database dump was taken first
  (`deploy/vps/backups/sela-20261209T005306Z.dump` on the VPS).
- Mobile: APK `1.6.0+15` (pubspec bumped) installed over 1.5.1 on the A35
  (`SM-A356E`), data kept. Not published as a release.
- Checked on the A35 against the VPS: Profil row, empty state, create (Media
  sosial, reduce), urge online, urge offline (Wi-Fi and data off: "Tersimpan di
  HP", "menunggu koneksi"), force-stop then reconnect (queue survived and was
  sent, count 2, no duplicate), the "Pelacak dibaca AI" switch (default off, saved
  and kept after reopening), a Companion reply that listed the tracker facts with
  the switch on, delete tracker with confirmation. No crash in logcat.
- Cleaned up afterwards: test tracker and test conversation deleted, switch back
  to off.
- Fixed after the A35 check (server `c67d454` deployed, APK `1.6.0+16` built,
  not yet installed because the phone was not connected): the Companion block uses
  plain words (no `social_media`, `reduce`, "slip"), Vape has its own icon, and
  the switch reads "Tampilkan jumlah hari".
- Not done on the A35: the "Mulai lagi" flow, archive, the care note for
  alcohol/drugs, a hidden count, text scale, reboot.

## 2026-12-09: habit tracker, phase 3 (AI and safety)

- `sela-server` branch `feat/tracker`, commit `960d4f7`: migration 28
  (`privacy_preferences.tracker_context_enabled`, default false), OpenAPI 1.12.0,
  prompt `companion/v4`. Not pushed or deployed.
- The Companion reads trackers only when the switch is on and `ai_context_mode`
  is not `none`; a failed lookup leaves them out. It gets kind, goal and counts:
  no notes, and no day figure or date for a tracker whose count is hidden.
  Memory extraction, embeddings and insights do not read trackers.
- `companion/v4` adds calm rules for slips and always bans tapering, detox, dose
  and medication advice. Not yet run in a live evaluation (needs a model key).
- Mobile: "Pelacak dibaca AI" switch in the privacy center (hidden when the
  server omits the field), BNN 184 in the care note of the drugs tracker only.
- BNN 184 verified on bnn.go.id 2026-12-09; it is a general call center, not a
  counseling line. `reviewed` is still false for every locale in
  `resources.json`; a human must review before public use.
- Not done: an insight source from trackers (needs its own decision), the
  usual-hours figure (not stored), F24.

## 2026-12-09: habit tracker, phase 2 (mobile)

- Branch `feat/addiction-tracker`, nothing committed yet. Code in
  `lib/features/trackers/` (models, repository, `AsyncNotifier` controller, list,
  create and detail screens), routes `/trackers`, `/trackers/new`, `/trackers/:id`.
  Entry is one row, "Pelacak kebiasaan", in Profil > "Ruang refleksimu"; it hides
  itself when the server answers 404. No Home card and no new tab, on purpose.
- Offline: the GET cache gives offline reads, and the day count is computed on the
  phone by the same UTC 24-hour rule. Events logged offline wait in `DeviceStore`
  (`sela.device.tracker_pending`), show at once (a waiting slip restarts the count
  and keeps the old record), and are sent on the next load. An event the server
  rejects for good is dropped, not retried. Creating, editing and deleting a
  tracker need a connection. Sign-out clears the queue.
- Mutators wait for the first list load, so a slow list cannot overwrite them.
- DESIGN.md has a new paragraph: the tracker is the one place with a plain day
  count; no badges, ranks or memes; a slip is "mulai lagi"; the count can be hidden.
- Demo: `DemoTrackerRepository` in `lib/demo/demo_data.dart` (three trackers).
  Checked in the web demo at 390 px: list, detail, logging an urge.
- Checks: `flutter analyze` clean; `flutter test` 104 pass (25 new).
- Not done: the AI never reads trackers yet (phase 3). Not run on the A35.

## 2026-12-08: release 1.5.1

- New launcher icon: a white comma on cobalt (the owner picked it from three
  directions in `docs/design-icon/`). Adaptive vector icon with a themed
  (monochrome) layer, new notification icon, and a splash where the comma's
  head appears and its tail sweeps in. Generator: `tool/generate_app_icon.py`.
- In-app updates in Profil > Aplikasi (`lib/features/updates/`). Rehearsed on
  the A35 twice with a 1.4.9 build pointed at v1.5.0, including leaving the app
  during the download. How releases must be published:
  `docs/release/apk-install.md`.
- F28 and F18 app fixes ship in this release; the F18 server 409 is still not
  deployed.
- Users on 1.5.0 or older must download 1.5.1 by hand once; after that they
  update from the app.

## 2026-12-05: release 1.5.0

| Part | State |
|---|---|
| App | `main`, tag `v1.5.0` (versionCode 13), GitHub release with the signed APK |
| Server | `sela-server` `v0.3.0` on the VPS, schema 26, OpenAPI 1.10.0 |
| Swagger | `https://api.191.222.34.92.sslip.io/docs/` |
| Device test | A35, 27 findings, none fixed: `docs/testing/backlog-a35-2026-12-05.md` |
| Fix first | Done 2026-12-08: F28 (sign-out asks and sends first), F18 (app uses the corrected record's id; server 409 pending deploy). Next: F13, F24 |

The sections below describe the state before this release.

## 2026-12-05: v3.1 built (themes)

- The owner approved the v3.1 mockups. Built in the app on `redesign/v3`
  (ADR-0003, `DESIGN.md`) and in `sela-server` on branch `themes/v1`
  (migration 26, OpenAPI 1.10.0, prompt `theme_extraction/v1`). Nothing is
  committed, pushed, or deployed.
- `flutter analyze` clean, 64 tests pass. Server tests, including integration,
  passed.
- Checked in a web browser with synthetic data (`lib/demo/main_demo.dart`),
  also at text scale 1.3. The demo APK (`build/release/SELA-Coba-v3.1.apk`,
  "SELA Coba") was smoke-tested on an emulator. Not checked on a phone or
  against a real server.
- Open before release: evaluate theme extraction with a real model, deploy the
  server, try the app against it, then decide the version number.
- `docs/backend/` was synced from the uncommitted server working tree, so
  `SYNC.md` names the commit under it, not the themes work itself.

## 2026-12-05: 1.4.4 and v3 direction

- The owner judged the Fase 2 look a downgrade from 1.4.3. v3 mockups are in
  `docs/design-v3/`; no Flutter code for v3 yet.
- Branch `release/1.4.4` (from `a1191c5`): the 1.4.3 look plus the notification
  icon fix. Signed APK `build/release/SELA-1.4.4.apk` (versionCode 12), built,
  not uploaded or installed.
- Branch `redesign/v3`: the Tahap 0 to Fase 2 work, including changes that were
  already uncommitted before it (Figtree, splash, navigation). `main` is
  unchanged.

## 2026-12-04: Fase 2 (light redesign, templates, reminder, app lock)

- The cold prototype was judged boring. The shipping screens are now redrawn as
  "terang, datar, kobalt" (`DESIGN.md`, ADR-0002). Light mode only.
- Added writing templates, a daily reminder, and a PIN app lock.
- Fixed: publishing an empty new page replaced the editor with a dead-end error.
- Hidden the development warning on the login screen outside debug builds.
- Checked in a web browser with `lib/demo/main_demo.dart` (README).
- Then checked on a headless Android 16 emulator with the demo build (`NATIVE`,
  README): layout, keyboard, lock on resume and after restart, daily reminder
  delivery and restore after reboot, large text, splash, launcher icon.
- Fixed there:
  - A scheduled notification crashed the release app: resource shrinking removed
    `ic_stat_sela` (`res/raw/keep.xml`). A release build of the last commit
    (`a1191c5`) also lacks the icon, so insight reminders in 1.4.3 are affected;
    not reproduced with the APK on the A35.
  - On a phone set to 12-hour time, the time picker rejected valid input.
  - Status bar icons were white on light screens.
  - Profile rows cut values off.
- Added: blank recent-apps card on Android 13+, cobalt launcher icon.
- If the old build has a reminder pending when it is updated, it may still crash
  once if it fires before the app is first opened (seen once on the emulator).
- `flutter analyze` clean, 57 tests pass.
- Release APK rebuilt (1.4.3+11, SELA release key), not installed anywhere. Bump
  the version before distributing it.
- Not checked on a phone: Samsung battery limits on reminders, tapping a
  notification, the production build against the server.
- Open: dark mode, biometrics, recent-apps thumbnail on Android 12 and older,
  removing `lib/prototype/`.

## 2026-12-04: Fase 1 (design prototype, rejected)

- A first warm "paper" prototype was rejected by the owner: the app should feel
  cold, compact, and open with an animated logo splash.
- `lib/prototype/` now draws splash, home, journal detail, editor and insight in
  the ADR-0002 "dingin, rapat" style (Figtree only), light and dark, with
  synthetic data. The shipping screens are unchanged.
- Installed on the Galaxy A35 as "SELA Coba" next to SELA. Build command and
  what is not drawn yet: `docs/adr/0002-arah-visual-dingin-rapat.md`.
- `SELA_PROTO=1` switches the application ID suffix and label in Gradle.
- `flutter analyze` clean, 49 tests pass. Splash, light and dark screens checked
  on the A35; home, insight and editor also at text scale 1.3 with
  `--dart-define=TEXT_SCALE=1.3`.

## 2026-12-04: Tahap 0 (wording)

- App copy addresses the user as "kamu" (`docs/adr/0001-sapaan-dan-bahasa-ui.md`).
- Developer text removed, memory categories shown in Indonesian, server error
  text no longer shown, and the local-storage and export claims corrected.
- Visual direction proposal: `docs/adr/0002-arah-visual-dingin-rapat.md`.
- Open: AI-generated address form, "Pengguna ..." memory phrasing, English
  emails, and Android data export (needed before Play release).
- `flutter analyze` clean, 44 tests pass. Not yet checked on a device; no new APK.

## Current state

- Repository: `C:\Users\Ridwan\Git-v2\sela-mobile`
- Git: branch `main`; `origin` is
  `https://github.com/ridwanafazn/sela-intelligence.git` (repo name retained for
  the mobile app). `main` is pushed and tracks `origin/main`. Backend docs are
  synced from `C:\Users\Ridwan\Git-v2\sela-server`.
- Flutter: 3.47.0
- Phase: **Phase 4 - Post-MVP Depth**, on-device scope code complete
- Signed release APK built for sideloading against hosted VPS staging
- Backend staging is live at
  `https://api.191.222.34.92.sslip.io/api/v1` (VPSMurah, Jakarta); local
  staging is stopped.
- Browser build validated; full Android on-device validation, remote push
  provider, English localization, Play Console, and legal review remain external
- Backend: `C:\Users\Ridwan\Git-v2\sela-server`
  - OpenAPI `1.9.0`
  - database schema `25`
  - Phase 4A journal analysis complete
  - Phase 4B privacy center and unified search complete
  - RAG P0–P3 engineering and P4.1 complete; P4.2 paused for launch freeze
  - hosted VPS staging: Docker + Neon + OpenRouter + Ollama + Brevo SMTP
  - local staging stopped; GCP deferred
- Backend documentation snapshots: `docs/backend/`
- Contract sync: `.\tool\sync_backend_docs.ps1`

## Completed

- **Night Periwinkle** visual direction: off-white light, deep navy panels,
  periwinkle/lavender tints, floating indigo pill navigation, Inter Tight +
  Inter, a violet-to-periwinkle current rule, and a fully matte surface system.
- GoRouter with auth redirects and a stateful bottom navigation shell.
- Welcome/privacy onboarding.
- Register, login, refresh, logout, session restore, account deletion.
- Email verification gate: unverified sessions are routed to a token-entry
  screen and cannot reach journal/AI routes until confirmed.
- Secure token storage and single-flight refresh handling.
- Journal list, monthly calendar, search, status/date filters, pagination, detail, create, edit,
  delete, server-side draft autosave (2 s), save status, unsaved-changes guard,
  `If-Match`, and `Idempotency-Key`.
- Companion conversation actions: rename and delete the selected conversation
  from the header menu, with confirmation and list refresh. Browser validation
  against the hosted API confirmed the chip label updates immediately after a
  rename and delete selects the next conversation; the deleted row is
  soft-deleted server-side.
- Insight and journal-analysis job outcomes now map to Indonesian copy in the
  app instead of showing the backend's English `job.message`. An empty insight
  request now explains that there is not enough context for the period, asks the
  user to check personal-context access or add journals, and suggests the
  `Semua` period.
- Browser validation on 2026-12-02 used a Flutter web build at 1500x1050 with a
  local same-origin proxy to the hosted API. It covered login, the empty-insight
  message, Companion rename with immediate chip refresh, and Companion delete
  with the next conversation selected.
- Profile overview, environment label, logout, and re-authenticated deletion.
- Night Periwinkle design system with bundled Inter Tight + Inter and
  Material Symbols Rounded icons.
- Typography is now Inter Tight (display) + Inter (body), an OFL-licensed
  SF Pro-like pairing with tighter tracking; installed and visually checked on
  the Galaxy A35.
- Compact density pass: smaller type scale, 20 dp page padding, 14 dp card
  padding, 50 dp primary buttons, and a shorter floating navigation bar. This is
  an app-only change; the A35 device density and font scale are left unchanged.
- Copy cleanup: removed the developer section from Profile (`API`, `Cloud Run`,
  `Environment`, API URL, and phase text), removed staging/outbox hints from
  email verification and password reset, and replaced `&`/optional parentheses
  in UI copy with plain Indonesian (`dan`, `opsional`).
- Login error mapping: `INVALID_CREDENTIALS` now shows "Email atau password
  salah." and `INVALID_PASSWORD` shows "Password salah." before the generic
  expired-session message. A wrong login no longer reads as an ended session.
- Home shell now uses `extendBody: true` with a transparent Scaffold so the
  bottom navigation floats over the page background. There is no separate white
  band below or beside the menu.
- Journal sync now reports `unauthorized` separately. A `401` during background
  sync triggers logout instead of leaving the journal screen on a cloud error
  banner; the user is routed to sign in again.
- SQLCipher self-recovery: if the local database cannot be opened because the
  file is not a database, the app deletes only the local cache and recreates it
  with the current key. The session is preserved; server journals are untouched.
  Pending local outbox data is lost in that recovery path.
- Matte SELA launcher icon: warm ivory field, two mirrored navy page-like forms
  separated by a tighter interval, no text/dot/gradient/gloss; adaptive and
  legacy Android assets generated by `tool/generate_app_icon.py`.
- Portfolio screenshot set in `assets/portfolio/`: Raka Pratama synthetic
  persona, five weeks of journals, doomscrolling and pod coping patterns,
  calendar, weekly/monthly insights, memory, and profile; 2x and 3x PNGs plus a
  contact sheet.
- `PRODUCT.md`, `DESIGN.md`, and `MOBILE-PHASES.md`.
- Backend contract snapshots and sync tooling in `docs/backend/` and
  `tool/sync_backend_docs.ps1`.
- Insights list, request, polling, detail, evidence, feedback, delete, and
  schedule controls.
- Memory list, detail, sources, review actions, delete, and sensitive consent.
- Profile editing, privacy center, legal/adult consent, and export.
- Unified search across journals, memories, insights, and analyses.
- Journal analysis request, polling, inspection, stale state, and delete.
- Email verification, password reset, and session management.
- Phase 3 offline L1:
  - encrypted SQLCipher cache and outbox,
  - secure-storage database key,
  - offline create/update/delete,
  - sync on resume/reconnect,
  - journal-changes cursor merge,
  - conflict detection and resolution UI,
  - offline/sync indicators,
  - local cleanup on logout and account deletion.
- Telemetry hooks with content-safe events and a safe error widget.
- Accessibility semantics on primary controls and journal tiles.
- Legal/privacy and deletion disclosure screens.
- Release docs: privacy draft, deletion disclosure, Play checklist, signing,
  device matrix.
- Phase 4:
  - Companion journal citations (bounded source cards in chat),
  - Companion helpful/source-correct feedback against
    `POST /messages/{messageId}/feedback`,
  - Companion markdown rendering for bold, italic, and dash/star bullets;
    raw `**` markers no longer reach the bubble,
  - final matte interval icon (ivory field, two mirrored navy forms, no dot)
    with adaptive and legacy Android assets, generated by
    `tool/generate_app_icon.py`,
  - encrypted read cache for all successful JSON GET responses,
  - offline reads for Companion, memories, insights, search, profile, privacy,
    sessions, and analysis,
  - memory graph at `/memories/graph`,
  - local insight reminders with notification permission, reboot receivers,
    and logout cancellation,
  - release signing from `android/key.properties`,
  - Android network-security allowlist for local staging,
  - version `1.4.3+11`.
- Companion composer is padded above the floating navigation bar when the
  keyboard is closed, so the send button stays tappable instead of being
  covered by the Profil tab.
- Browser multi-turn test on 2026-12-02: four messages in one conversation,
  including a follow-up after a full page reload. The assistant recalled the
  learning plan and the earlier “one small step” discussion.
- 38 unit and widget tests pass, including Companion source parsing,
  markdown span rendering, read-cache offline fallback, and memory graph
  rendering.
- Release APK with the final ivory/navy interval icon and Inter Tight/Inter
  fonts installed on the Galaxy A35; launcher icon and welcome screen verified.
- Fresh verified account logged in on the Galaxy A35 on 2026-12-02 against local
  staging; profile shows `ridwanafazn`, the empty journal state renders, and a
  Companion reply succeeds.
- Release APK rebuilt against the hosted HTTPS VPS and installed on the A35;
  session restore succeeded, `/journal-changes` returned `200` from the VPS, and
  the tightened icon is visible in the app drawer.
- Local SQLCipher `file is not a database` failure was resolved with
  `adb shell pm clear com.ridwanafazn.sela`. The journal screen then loaded its
  empty state; an online journal create appeared as `1` and deleting it returned
  the list to `0`. An offline journal created in airplane mode synced
  automatically after reconnect, clearing the pending badge without a manual
  refresh. A Companion prompt returned an assistant reply. SQLCipher
  auto-recovery is now implemented for future corruption; pending outbox data
  would be lost on that recovery path.
- The A35 session was active after the reset; explicit password login against
  the hosted URL is still pending.
- Local CORS proxy and Chrome DevTools screenshot/flow helpers, including PUT
  support for consent and privacy updates.
- Browser validation at 390x844 with seeded journal, memory, insight, and
  analysis data.
- A debug APK build completed before the final visual pass. Rebuild and test on
  Android at the next test cycle.

## Backend available to mobile

- Auth: register, login, refresh, logout, email verification, password reset,
  session inventory, revoke-one, revoke-others.
- Account: profile, communication preferences, export, consent, entitlement,
  deletion.
- Journals: CRUD, drafts, search, versioning, tombstones, `journal-changes`.
- Companion: conversations, messages, safety handling, privacy-aware context.
- Memory: candidates, review, feedback, sources, sensitive-memory consent.
- Insights: async generation, polling, evidence, feedback, schedules.
- Analysis: request, poll, inspect, stale state, delete.
- Privacy: context modes and automatic memory-extraction control.
- Search: unified journals, memories, insights, analyses.

## Verification

```powershell
dart format .
flutter analyze     # clean
flutter test        # 57 tests pass
flutter build web --release `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1

# Signed release APK for sideloading (hosted VPS staging).
# --target-platform keeps out the x86 libraries (78.9 MB -> 50.6 MB); the
# matching packaging exclude is in android/app/build.gradle.kts.
flutter build apk --release `
  --target-platform android-arm,android-arm64 `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=https://api.191.222.34.92.sslip.io/api/v1
```

Local fallback only: use `http://127.0.0.1:18080/api/v1` with
`adb reverse tcp:18080`, or the LAN host `192.168.0.106:18080`; both are
allowlisted in `android/app/src/main/res/xml/network_security_config.xml`.

APK: `build/app/outputs/flutter-apk/app-release.apk`.
Keystore: `C:\Users\Ridwan\sela-release\sela-release.jks` (outside repo).
`android/key.properties` is gitignored.

Authenticated flow was captured at 390x844 against a local backend with the
mock LLM provider: welcome, register, journal list, insights, profile, memory,
privacy, search, journal analysis, schedule, sessions, and profile editing.

## Device validation

- Galaxy A35 physical (`SM-A356E`, Android 16) partial validation passed on
  2026-12-01/02 against local staging: install/launch, session restore,
  online/offline journal create, reconnect, Companion citations,
  helpful/source-correct feedback, and a fresh verified-account login with
  profile, empty journal, and Companion reply.
- The APK was rebuilt against hosted VPS staging and installed on 2026-12-02;
  session restore succeeded and `/journal-changes` returned `200` from the VPS.
  The tightened icon is visible in the app drawer.
- APK `1.4.1+9` installed on 2026-12-02 and restored the hosted session.
  Empty weekly insight showed the Indonesian context message, Companion rename
  updated the chip immediately, and delete removed the test conversation and
  selected the next one. The deleted row remains soft-deleted server-side.
- APK `1.4.3+11` increases the closed-keyboard composer clearance to 88 dp.
  Installed on the A35 on 2026-12-02; the full input card and send button now
  sit above the navigation bar with the same visual gap as the browser build.
- APK `1.4.1+9` (SHA-256
  `585C22BEFAB92BA83A4380A7DD28169AA2A4FE8C7BAD8EE7553A229D57B83EB2`) is
  published as `v1.4.1` and installed on the A35. It restored the hosted
  session. The empty-insight Indonesian message, Companion rename (immediate
  chip refresh), and Companion delete (next conversation selected, server
  soft-delete) were verified on the device; the temporary conversation was
  deleted after the check.
- Remaining: explicit fresh login, conflict UI, notifications/reboot, deletion
  cleanup, memory/insight/privacy/search/analysis, text scale, performance, long
  offline queue.
- Runbook and evidence checklist:
  `docs/testing/android-device-validation.md`.
- Emulator `Medium_Phone_API_36.1` remains available for runtime smoke, not
  final sign-off.

## Known deviations

- The browser harness is a development convenience. The production target is
  Android. Phase 2–4 flows are implemented, but full device sign-off is pending.
- Android validation is **partial**, not complete. A35 evidence covers install,
  online/offline journal sync, Companion citations/feedback, and login; the
  remaining flows are listed under Device validation.
- Browser builds use an in-memory offline store with offline disabled, so
  journal content is never written to plain browser storage.
- SQLCipher is exercised by on-device offline create/reconnect. The database
  file extraction test and deletion-cleanup check are still pending.
- The release APK uses a local release keystore and is intended for sideloading,
  not Play Store distribution. Keep `key.properties` and the keystore safe.
- The installed APK points to
  `https://api.191.222.34.92.sslip.io/api/v1`; no `adb reverse` is needed.
- Remote push is not implemented; insight reminders are local notifications
  scheduled from the server-provided `next_run_at`.
- Backend snapshots are read-only. Do not edit `docs/backend/*`; edit the
  backend repository and rerun `tool/sync_backend_docs.ps1`.
- `impeccable` has a Snyk critical finding because its launcher downloads a
  binary. The binary is not executed; only its Markdown guidance is used.

## Next steps

1. Unlock the A35 and log in against the hosted VPS, then continue validation for
   the remaining gates: journal offline update/delete and conflict UI, memory
   graph, insight reminders/reboot, account-deletion cleanup,
   privacy/search/analysis, text scale, performance, and the long offline queue.
   Emulator smoke is not final sign-off.
2. Keep `origin` (`ridwanafazn/sela-intelligence`) and push `main` after each
   docs sync; verify the backend snapshot commit matches the pushed backend.
3. Configure remote push (backend device tokens + FCM/APNs) if notifications
   must arrive without opening the app.
4. Complete English localization, cost/model optimization, and hosted
   scheduler/alerts.
5. Configure Play internal/closed testing, a redacted crash/analytics provider,
   and final legal/privacy review.

## Useful commands

```powershell
# Backend contract sync
.\tool\sync_backend_docs.ps1

# Hosted VPS health
curl.exe -fsS https://api.191.222.34.92.sslip.io/api/v1/health/ready

# Hosted VPS access
ssh -i "$env:USERPROFILE\.ssh\sela_vps_ed25519" root@191.222.34.92
cd /opt/sela-server/deploy/vps
docker compose -f compose.vps.yml ps

# Backend local staging (fallback)
cd C:\Users\Ridwan\Git-v2\sela-server
.\scripts\staging-local.ps1 up

# Browser proxy
cd C:\Users\Ridwan\Git-v2\sela-mobile
python tool/dev_proxy.py --port 8081 --target http://127.0.0.1:18080

# App
flutter run -d chrome `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1

# Visual verification
node tool/cdp_screenshot.mjs "http://127.0.0.1:8095/#/welcome" "build/screens/welcome.png" 9223 390 844
node tool/cdp_flow.mjs "http://127.0.0.1:8095" "<journal-id>" "build/screens" 9223
```
