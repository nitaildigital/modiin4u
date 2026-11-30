# App Store Connect — changes for 1.0.0 (12)

Prepared 30 Nov 2026. Nothing here has been entered in App Store Connect;
each change is for Harshit (or the client) to make. Evidence for every line
is in README.md.

## 1. App ID — switch HealthKit off (before the final build)

Certificates, Identifiers & Profiles → Identifiers → `il.co.modiin4u.modiin4u`
→ untick **HealthKit** (it is on with *Clinical Health Records* and
*Background Delivery*) → Save. Needs the account holder or an admin of team
ZFRCFY62KJ.

Why: the App Store profile embedded in the IPA still lists
`com.apple.developer.healthkit`, `healthkit.access: health-records` and
`healthkit.background-delivery` (profile created 7 Oct 2026). The app's own
signed entitlements have no HealthKit, but the profile travels inside the
upload. Changing the App ID invalidates that profile; the next
`tool/build_ios.sh` fetches a new one. Then check:
`security cms -D -i Payload/Runner.app/embedded.mobileprovision | grep -c healthkit`
→ `0`.

*Sign in with Apple* is also on the App ID and unused; harmless, leave it.

## 2. App Privacy (App Privacy → Data Types → Edit, then Publish)

Today (screenshot, 30 Nov): linked — Health & Fitness (Fitness), Contact Info
(Email, Name, Phone), Identifiers (User ID, Device ID), User Content (Photos
or Videos); not linked — Location (Precise, Coarse).

For every type below: **Used for tracking: No** (no advertising or analytics
SDK, no App Tracking Transparency; every privacy manifest in the build says
`NSPrivacyTracking = false`).

| Data type | Change | Linked | Purposes | Collected by / why |
|---|---|---|---|---|
| Health & Fitness → **Fitness** | **Remove** | — | — | Build 12 reads no steps and sends none (`record_daily_steps` is never called). |
| Health & Fitness → Health | stays undeclared | — | — | Never collected. |
| Contact Info → Name | keep | Yes | App Functionality | Sign-up, job applications. |
| Contact Info → Email Address | keep | Yes | App Functionality | Sign-up, job applications. |
| Contact Info → Phone Number | keep | Yes | App Functionality | Sign-up, job applications. |
| Identifiers → User ID | keep; **add Analytics** | Yes | App Functionality, Analytics | The account. The google_maps_flutter plugin's manifest declares User ID, linked, for Analytics. |
| Identifiers → Device ID | keep; **add Analytics** | Yes | App Functionality, Analytics | Push token, saved with the account (`push_devices`); Firebase Messaging; the Google Maps SDK declares Device ID, linked, for Analytics and App Functionality. |
| User Content → Photos or Videos | keep | Yes | App Functionality | Profile, listing, business and review photos (chosen from the gallery). |
| User Content → **Other User Content** | **Add** | Yes | App Functionality | Reviews, comments and replies, listings, the Urban Profile's bio and places, reports, job applications and CVs. Questions typed into the Ask chat go to PersonaAI. |
| User Content → **Emails or Text Messages** | **Add** | Yes | App Functionality | The in-app Messages between residents and businesses. (If you count them as Other User Content instead, that is covered too; declaring both is safe.) |
| User Content → Customer Support | not collected | — | — | Support is an e-mail link; the app stores nothing. |
| **Other Data → Other Data Types** | **Add** | Yes | App Functionality, Product Personalization | Date of birth, family status, pet, neighbourhood, interests (sign-up and Urban Profile); push audiences can be chosen by neighbourhood. Add *Developer's Advertising or Marketing* if the panel sends business promotions to a neighbourhood. Firebase Messaging and the Google Maps SDK also declare Other Data Types. |
| Location → Precise Location | **Remove** | — | — | Not collected: the position is read at medium accuracy only to sort by distance and never leaves the phone; the map does not turn on its my-location layer; no SDK manifest declares location. |
| Location → Coarse Location | keep (or remove) | No | App Functionality | Not strictly collected either (as above). Kept to match the app's own privacy manifest (`PrivacyInfo.xcprivacy` declares Coarse Location, not linked). Over-declaring is allowed; under-declaring is not. |
| **Usage Data → Product Interaction** | **Add** | No | Analytics, App Functionality | Business-page, job and article view and contact counts, stored without the user's ID; the Google Maps SDK declares it. |
| **Diagnostics → Crash Data** | **Add** | No | Analytics | Google Maps SDK. |
| **Diagnostics → Performance Data** | **Add** | No | Analytics | Google Maps SDK. |
| **Diagnostics → Other Diagnostic Data** | **Add** | No | Analytics, App Functionality | Firebase Installations, Firebase Messaging, GoogleDataTransport. |

Not collected at all (leave undeclared): Financial Info, Health, Fitness,
Sensitive Info, Contacts, Browsing History, Search History, Purchases,
Audio, Gameplay Content, Physical Address, Other Contact Info.

## 3. Metadata (App Store tab, version 1.0)

App Store Connect could not be read from here; check each field for the step
counter: *steps, step counter, pedometer, walking, walk, challenge,
competition, leaderboard, prize, fitness, health, Health Connect, Apple
Health* and *צעדים, מד צעדים, הליכה, אתגר, תחרות, פרס, כושר, בריאות*.

- **Description (both languages):** if it was copied from Google Play, it
  has these blocks — remove them:
  - English: `🚶 Modi'in Steps – Health & Community` / `• Sync seamlessly with
    Health Connect.` / `• Track your daily steps and take part in
    neighborhood walking challenges.`
  - Hebrew: `🚶 מודיעין הולכת – סופר הצעדים העירוני` / `• חיבור קל
    ל-Health Connect.` / `• השתתפות באתגרי הליכה עירוניים וקבוצות צעדים
    שכונתיות.`
- **Also in the Play text, and worth fixing in both stores:** the
  description calls the app *"the official all-in-one local companion"* /
  *"האפליקציה הרשמית והמקיפה"* directly under the line saying it is *not*
  an official municipal app. Apple has already asked about government
  affiliation once (14 Oct). Suggest dropping "official" / "הרשמית".
- **Subtitle, keywords, promotional text, What's New:** none of the words
  above.
- **Screenshots** (every device size, iPhone and iPad): no Steps screen. The
  six Play screenshots (home, real estate, map, news, a restaurant, city
  services) have none; check the App Store sets the same way. The city
  services shot shows a "בריאות" (Health) tile — that is the clinics
  directory, information only; fine.
- **Category:** not Health & Fitness or Medical (Play uses Travel & Local).
- **Age Rating:** any answer given "Yes" because of the step challenges
  (health or wellness topics, medical information, contests) → "No".

## 4. App Review Information → Notes (replace the current note)

> Build 1.0.0 (12) addresses the review of 28 November (Guideline 5.1.1(ix)).
>
> - The step counter has been removed from the app. The app no longer uses
>   HealthKit or Core Motion, no longer asks for Motion & Fitness access, and
>   collects no health or fitness data. HealthKit has been removed from the
>   App ID, and the App Privacy details have been updated to match.
> - Modiin4U is an independent local guide to the city of Modi'in: news, a
>   business directory with reviews, events, deals, real-estate listings,
>   jobs and public municipal information. It provides no healthcare,
>   financial, gambling or other regulated services.
> - The app is not affiliated with the municipality; it says so at the top
>   of the Municipal tab and in the description.
>
> The demo account is unchanged (see Sign-In Information).

Send the note only once section 1 is done — it says HealthKit is off the App
ID. The same text can go to the Resolution Center reply.
