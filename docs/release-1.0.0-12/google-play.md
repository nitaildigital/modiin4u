# Google Play — changes for 1.0.0 (12)

Prepared 30 Nov 2026 from the live listing
(play.google.com/store/apps/details?id=il.co.modiin4u.modiin4u — released
12 Oct, updated 25 Nov, version 1.0.0, Travel & Local, rated 3+). Nothing
has been changed in Play Console; each item is for Harshit or the client.
Evidence for the build is in README.md.

## 1. The bundle

`build/app/outputs/bundle/release/app-release.aab`, 1.0.0 (12). **Rebuild
before uploading** with Play's app-signing certificate:

    ANDROID_CERT_SHA1=<SHA-1 from Play Console → Setup → App signing> tool/build_android.sh --aab

The bundle built on 30 Nov used the debug keystore's SHA-1 (the value was
not available), which only affects the car-park page's Google details
(the Places key checks the certificate). Its contents are otherwise what
will ship: no Health Connect permission, component or library, no activity
recognition, no step-sensor code.

## 2. Store listing (Main store listing, both languages)

Remove the step counter block from the full description:

- English:
  > 🚶 Modi'in Steps – Health & Community
  > • Sync seamlessly with Health Connect.
  > • Track your daily steps and take part in neighborhood walking challenges.
- Hebrew:
  > 🚶 מודיעין הולכת – סופר הצעדים העירוני
  > • חיבור קל ל-Health Connect.
  > • השתתפות באתגרי הליכה עירוניים וקבוצות צעדים שכונתיות.

Also suggested (not step-related): the description calls the app *"the
official all-in-one local companion"* / *"האפליקציה הרשמית והמקיפה"* right
under the line saying it is not an official municipal app — drop
"official" / "הרשמית".

Unchanged: the short descriptions, the six screenshots (home, real estate,
map, news, a restaurant, city services — none shows the step counter), the
category and the content rating.

## 3. Data safety (App content → Data safety)

Live today: collected — Device or other IDs; Photos; Personal info (Name ·
optional · Account management; Email address · Account management; Address
· optional · Personalization; Phone number · Account management); **Health
and fitness (Fitness info · optional · App functionality)**. No data shared.
**"Data isn't encrypted"**. Deletion can be requested.

| Section | Change | Details |
|---|---|---|
| Health and fitness → **Fitness info** | **Remove** | Build 12 reads and sends no steps. |
| Health and fitness → Health info | stays undeclared | Never collected. |
| Security → "Is all user data encrypted in transit?" | **Yes** (today: No) | Supabase, Firebase and Google are all reached over HTTPS; Firebase's own disclosure: "Firebase encrypts the data in transit using HTTPS." |
| Personal info → Name, Email address, Phone number | keep | Sign-up, job applications. |
| Personal info → Address | keep | The neighbourhood (optional). |
| Personal info → **User IDs** | **Add** | The account ID. Account management, App functionality. |
| Personal info → **Other info** | **Add** (optional) | Date of birth, family status, pet, interests. App functionality, Personalization. |
| Photos and videos → Photos | keep | |
| **Messages → Other in-app messages** | **Add** | Messages between residents and businesses. App functionality. |
| **Files and docs** | **Add** (optional) | CVs attached to job applications. App functionality. |
| **App activity → Other user-generated content** | **Add** | Reviews, comments, listings, the Urban Profile's bio and places, reports. App functionality. |
| **App activity → App interactions** | **Add** | View and contact counts (the app); map pan and zoom events (Maps SDK, "Depending on your app's configuration… when the Map Camera APIs are used"). Analytics. |
| **App info and performance → Crash logs, Diagnostics** | **Add** | Maps SDK for Android: "Stack traces and crash metrics", request metadata (device model, OS version, SDK version). Analytics. |
| Device or other IDs | keep | Push token (FCM), Firebase installation ID, the Maps SDK's pseudonymous identifier. App functionality, Analytics. |
| Location | stays undeclared | The position is used only on the phone (distance sorting), never sent. |
| Data shared | stays "No" | PersonaAI (the Ask chat), Firebase and Google Maps act as service providers; messages and CVs reach a business only when the person sends them. Google's Maps page says the SDK collects its data "to improve Google services" — if you prefer to count that as sharing, declare the Maps rows above as shared too; it is the conservative choice. |

Sources: developers.google.com/maps/documentation/android-sdk/play-data-disclosure
and firebase.google.com/docs/android/play-data-disclosure (read 30 Nov).

## 4. Health Connect

- **App content → Health apps:** answer that the app has no health
  features (untick Fitness / activity tracking or whatever was ticked).
- **App content → Health Connect permissions declaration** (READ_STEPS,
  READ_DISTANCE, READ_ACTIVE_CALORIES_BURNED): Play asks for it while any
  active release on any track — production, open, closed or internal
  testing — still requests those permissions. Once build 12 has replaced
  build 11 (and earlier) on every active track, remove the declaration, or
  answer that the app no longer uses Health Connect.
- Activity recognition needs no Play declaration.

## 5. After the rollout

When build 12 is live on Play, the panel's Settings can ask older Android
builds to update (`min_build_android` = 12, forced or not). Build 11 still
counts and uploads steps (`record_daily_steps`) until it is updated; this
stops that. The client's call.
