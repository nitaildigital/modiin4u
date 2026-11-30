# Release 1.0.0 (12) — no step counter, for App Review

Prepared 30 Nov 2026. Apple rejected 1.0 (11) on 28 Nov under Guideline
5.1.1(ix) (health or other sensitive data needs an organization account); the
client decided the same day to take the step counter out of both apps until
his account is an organization's. The decision and the code are in PLAN.md
("No step counter in the app — 30 Nov"). Nothing has been uploaded,
published, committed or pushed.

| File | For |
|---|---|
| this README | the checklist, and the evidence for every removal |
| `app-store-connect.md` | App ID, App Privacy label, metadata, review notes |
| `google-play.md` | the bundle, listing, Data safety, Health Connect declarations |
| `legal-text-changes.md` | the client and his lawyer: Privacy Policy and Terms passages, Hebrew and English |

## Pre-submission checklist

| # | Step | Who | State |
|---|---|---|---|
| 1 | Untick HealthKit on App ID `il.co.modiin4u.modiin4u` (app-store-connect.md §1) | account holder | **open** — the profile in today's IPA still has it |
| 2 | Rebuild the IPA (`tool/build_ios.sh`); check its profile has no `healthkit` | Harshit | after 1 |
| 3 | Lawyer approves, client publishes the Privacy and Terms edits in the panel (legal-text-changes.md: P/T/E step passages, R1–R10 registration and age, X3–X7) | client | **open** — drafts ready |
| 4 | App Privacy: remove Fitness, the other changes, Publish (app-store-connect.md §2) | Harshit | **open** |
| 5 | Metadata, screenshots, category, age rating (app-store-connect.md §3) | Harshit | **open** |
| 6 | Look at build 12 on an iPhone and an Android phone (below) | Harshit | iPhone **done** (30 Nov, below); Android **open** |
| 7 | Upload the IPA (Transporter), pick build 12, review note (§4), submit, reply in Resolution Center | Harshit | after 1–6 |
| 8 | Rebuild the bundle with Play's SHA-1, upload to production (google-play.md §1) | Harshit | needs the SHA-1 |
| 9 | Play listing, Data safety, Health apps and Health Connect declarations (google-play.md §2–4) | Harshit | **open** |
| 10 | Stored step data (below) | client | **done** 30 Nov — 123 daily counts deleted (approved); the walking group kept |
| 11 | After Play rollout: `min_build_android` = 12 in the panel, if the client wants | client | later |
| 12 | Commit (proposed in the summary to Harshit) | Harshit | not done |

### What to look at on the phones (item 6)

Builds for it, 1.0.0 (12), the same code as the IPA and the bundle:
`build/ios/iphoneos/Runner.app` (development-signed; `xcrun devicectl device
install app --device <id> build/ios/iphoneos/Runner.app` on an unlocked
iPhone) and `build/app/outputs/flutter-apk/app-release.apk` (upload-key
signed; install on any Android phone — uninstall the Play version first, as
the signatures differ). The APK's permissions match the bundle's.

- ☰ menu: no "Step Counter" row. Profile: no Step Counter row. Settings →
  Access: Location only, no "Fitness data".
- No Motion & Fitness question on iPhone, no activity-recognition question
  on Android, at any point.
- A step link opens home: on iPhone, a `www.modiin4u.co.il/join/<anything>`
  link from Notes or Messages; on Android, the same link.
- The rest works as before: home, businesses, map, news, events, deals, real
  estate, jobs, municipal, messages, Ask.

## On a phone — iPhone 8 Plus, iOS 16.7, 30 Nov

Build 12 (release, development-signed), watched with a screenshot every 3
seconds and the device log.

- Installed over an older build: no Step Counter in the ☰ menu or in
  Profile's list; Settings → Access shows Location only; no Motion & Fitness
  question. The iPhone's own Settings page for the app still showed a
  **Motion & Fitness** switch — the record iOS keeps from the build installed
  before, since an update keeps the app's permissions.
- **Deleted and installed fresh** (as App Review gets it): onboarding, sign-in
  and browsing put up no Motion & Fitness question; the signed-out ☰ menu has
  no מד צעדים; the iPhone's Settings page for the app lists only Siri &
  Search, Notifications and Background App Refresh — **no Motion &
  Fitness**.
- The app's log (1,750 lines): nothing about motion, no exception. The
  motion lines in the device log are iOS's own services (locationd,
  routined).
- Not exercised on the phone: opening a step link (`il.co.modiin4u://app/steps`)
  — the redirect is in the router (`_withoutSteps`).

## Evidence — iPhone

IPA `build/ios/ipa/modiin4u.ipa`, built 30 Nov 15:03, 41,641,521 bytes,
SHA-256 `2068ba2dd2a53ca7…`.

| Check | How | Result |
|---|---|---|
| Version | `plutil` on Info.plist | 1.0.0 (12) |
| Permission texts | `plutil -p Info.plist` | `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription`, `NSPhotoLibraryUsageDescription` — no `NSMotionUsageDescription`, no `NSHealth*` |
| Localized permission texts | `plutil -p` on en/he `InfoPlist.strings` | the same three keys, no Motion or Health |
| App entitlements | `codesign -d --entitlements` | application-identifier, aps-environment (production), associated-domains, team-identifier, beta-reports-active, get-task-allow — **no HealthKit** |
| Notification extension | same | no HealthKit; its profile has none either |
| App's embedded profile | `security cms -D` | **3 HealthKit keys** (`healthkit`, `healthkit.access: health-records`, `healthkit.background-delivery`), profile of 7 Oct → checklist 1–2 |
| Frameworks | `ls Frameworks` | 29; none for health, pedometer or motion |
| Linked system frameworks | `otool -L` on Runner, every framework and the extension | none links CoreMotion or HealthKit |
| Any reference left | `grep -a` across the whole app | no file names `CMPedometer`, `CMMotionActivityManager`, `HKHealthStore`, `HealthKit.framework` or `CoreMotion.framework` |
| Privacy manifests | `plutil` on every `*.xcprivacy` | no Fitness or Health type in the app's or any SDK's |
| Flutter plugins | `.flutter-plugins-dependencies` | 19 for iOS; no `health`, no `pedometer` |
| Source | — | `AppDelegate.swift`: `MotionSteps` and `import CoreMotion` under `#if STEP_COUNTER`, defined nowhere; the Motion text in Info.plist and both InfoPlist.strings, and the Fitness entry in PrivacyInfo.xcprivacy, commented out |

## Evidence — Android

Bundle `build/app/outputs/bundle/release/app-release.aab`, built 30 Nov
15:06, 62,670,904 bytes, SHA-256 `c2aaf0cc7a7c4d36…` (debug SHA-1 for the
Places key — rebuild before upload, google-play.md §1).

| Check | How | Result |
|---|---|---|
| Version | merged manifest | 1.0.0 (12) |
| Permissions | merged manifest, comments excluded | `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `ACCESS_NETWORK_STATE`, `INTERNET`, `POST_NOTIFICATIONS`, `WAKE_LOCK`, `c2dm.permission.RECEIVE`, the app's own receiver permission — **no `ACTIVITY_RECOGNITION`, no `android.permission.health.*`** |
| Features | same | no `android.hardware.sensor.stepcounter` |
| Health Connect components | same | no `HealthDataSdkService`, no Health Connect package query, no rationale or permission-usage intent |
| The manifest packed in the bundle | string search | 0 matches for health, ACTIVITY_RECOGNITION, stepcounter (control: ACCESS_FINE_LOCATION found) |
| Code | string search of `classes.dex` | 0 references to `androidx/health`, `cachet/plugins/health`, `com/example/pedometer`, `HealthDataSdkService` |
| Files | `unzip -l` | the only "health" file is `m_municipal_health.svg`, the clinics icon |
| Flutter plugins | `.flutter-plugins-dependencies` | 21 for Android; no `health`, no `pedometer` |
| Source | — | the permissions, the step sensor feature, the Health Connect intent filter, alias and queries commented out in `AndroidManifest.xml`; `packages/health_android_only` and `packages/pedometer_android_only` declare no platform while the counter is off |

## Evidence — the app's code (both platforms)

- `stepCounterInApp = false` (`lib/features/steps/steps_in_app.dart`) hides
  the side menu's and Profile's Step Counter rows and Settings' Fitness data
  switch; `/steps`, `/steps/groups/:id` and `/join/:code` open home; the
  competition's win message is not read or shown.
- The step counter (`StepCounter`) is created only by the step screens, which
  nothing reaches. `record_daily_steps` and `record_challenge_steps` are
  called only from `steps_repository.dart`, so build 12 writes no step data.
- `flutter analyze lib`: 21 issues, the same as before the change.
  `flutter test`: 39 pass.
- Kept on purpose: the step screens and their code (to bring back), the
  panel's challenge and group screens, the website's `/steps` and `/join/`
  pages, migration 00088.

## Step data — deleted 30 Nov (client's decision)

Nitai decided (30 Nov) to delete the historical step data. Before deleting,
the affected tables were listed and exported:

| Table | Rows | Dependencies |
|---|---|---|
| `daily_steps` | 123, from 4 accounts (Apple's review account 30, a resident 71, two test accounts 21 and 1), 9 Sep – 26 Nov | none: no trigger, no view, no table refers to it |
| `step_groups` / `step_group_members` | 1 group ("קוצבות", made by that resident) / its 1 member | members cascade from the group |
| `challenges`, `challenge_participants`, `challenge_steps` | 0 | — |
| `profiles.health_enabled = true` | 2 (the hidden Fitness data switch) | a profile column, left as it is |
| push campaigns, automations, admin alerts linking to the step pages | 0 | — |

**Backup** (personal data — kept outside the repo, private):
`~/Documents/modiin4u-backups/2026-11-30-step-data/` — JSON of every row,
`restore.sql` (127 statements, each checked with EXPLAIN), and a README with
what happened.

**What happened.** A run meant as a read-only dry run of the deletion script
was not read-only (the database connection ignores the read-only setting it
was given) and deleted the 123 daily counts and the walking group with its
member. Harshit decided: keep the 123 counts deleted, as Nitai approved, and
restore the group. The group and its member were restored from the backup in
one transaction and checked equal to it; nothing else changed (22 profiles,
2 Fitness switches, no challenge data). Read-only checks now open a
`READ ONLY` transaction and confirm it first.

**Now:** `daily_steps` 0 rows; the walking group and its member as they
were. Build 12 writes no step data; Android build 11 can still add rows
until it is updated (google-play.md §5).

**Migration 00088:** its table (`challenge_steps`) and functions
(`record_challenge_steps`, `end_challenge_now`) are already in the database,
so it was applied before today. Nothing was run against the database today;
every check above was a read.

## PersonaAI (the Ask chat) — what reaches the external service

- **In the app** (`personaai_chat_button.dart`): the chat is PersonaAI's own
  page, `https://personaai.me/chat/embed.html?businessId=<the client's
  PersonaAI ID>&color=%235B21E6`, in a WebView. The address carries no name,
  e-mail, phone, account ID or token. The one script the app adds only
  passes the chat's close button to the app. The WebView has its own cookie
  store; the app's sign-in is not in it.
- **On the website** (`layout.tsx`): the widget gets the same business ID and
  display settings only; it loads with marketing consent, or on the first
  click of Ask.
- **So no account information is passed.** PersonaAI receives what the
  person types, and what any web page receives (IP address, browser and
  device type, language), plus whatever its own page records — not visible
  from here.
- **Disclosure today:** the privacy policy lists AI conversations with an
  "AI provider", kept up to 90 days; the terms say the assistant can be
  wrong. Nothing in the app says so before the chat opens.
- **Apple 5.1.2(i)** (not the reason for this rejection): personal data
  shared with a third-party AI must be disclosed and agreed to first. The
  app shares none itself; the exposure is what people type. A one-line
  notice when Ask first opens ("answers come from PersonaAI, an AI service —
  don't share personal details", with Continue) would close it. Not done:
  it is a new screen and needs approval.

## Other findings

- **The app's own privacy manifest** (`ios/Runner/PrivacyInfo.xcprivacy`) was
  aligned with what the app itself collects on 30 Nov — Coarse Location and
  Product Interaction now linked; Emails or Text Messages and Other Data
  Types added; no Fitness, no Precise Location. It ships in the next IPA
  (after the App ID change). app-store-connect.md §2 has the SDKs'
  declarations by installed version and how the label combines them.
- **The privacy policy describes things the app does not do**
  (legal-text-changes.md X1–X6): a phone number required (it is optional), a
  date of birth required and under-16s refused (optional, no age check),
  notifications by age group and interests (only neighbourhood or topic),
  account deletion under Settings → Account (it is in Profile), Sign in with
  Apple (there is none); and it has no English version.
- **The `delete-account` page** gives the wrong steps in both languages
  (X7); help text, not legal — proposed steps included.
- The store descriptions call the app "official" next to the line saying it
  is not (app-store-connect.md §3, google-play.md §2).
- Play's Data safety says data is not encrypted in transit; it is.
- `NSPhotoLibraryUsageDescription` mentions only apartment listings; photos
  are also used for the profile, businesses and reviews. Optional to widen
  in the same rebuild (needs approval: it is text the user sees).
