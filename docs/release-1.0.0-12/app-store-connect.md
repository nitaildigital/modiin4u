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

Verified 30 Nov against the code, the database and the privacy manifests
inside the IPA (the SDKs' own declarations). For every type: **Used for
tracking: No** — no advertising or analytics SDK, no App Tracking
Transparency, and every manifest in the build that states it says
`NSPrivacyTracking = false`.

| Data type | Change | Linked | Purposes | Evidence |
|---|---|---|---|---|
| Health & Fitness → **Fitness** | **Untick** | — | — | Build 12 has no step code (IPA and bundle checks, README.md); `record_daily_steps` is never called. |
| Health & Fitness → Health | leave unticked | — | — | Never collected. |
| Contact Info → Name | keep | Yes | App Functionality | `profiles.full_name`; `job_applications.full_name` (with `profile_id`). |
| Contact Info → Email Address | keep | Yes | App Functionality | The account's e-mail; `job_applications.email`. |
| Contact Info → Phone Number | keep | Yes | App Functionality | `profiles.phone`; `job_applications.phone`; a listing's `contact_phone`. |
| Location → **Precise Location** | **Untick** | — | — | The phone's position is read only in `business_providers.dart` and `parking_providers.dart`, at medium accuracy, to sort by distance on the phone; it is never sent. Google Places calls send a place ID only; Hebcal gets Modi'in's fixed coordinates; the map's my-location layer is off (the default; never set). No SDK manifest declares location. |
| Location → Coarse Location | keep; **set Linked = Yes** | Yes | App Functionality, Product Personalization, **Developer's Advertising or Marketing** | Not the phone's position — the neighbourhood the person chooses (`profiles.neighborhood_id`, copied to `push_devices.neighborhood_id`) and the free-text `job_profiles.location`. It chooses local content and "Neighbourhood updates" notifications (`audience_type = 'neighborhood'`). *Developer's Advertising or Marketing*: the client confirmed (30 Nov) that promotional notifications will be sent to neighbourhoods. |
| User Content → **Emails or Text Messages** | **Tick** | Yes | App Functionality | `messages` (`sender_id`, `body`) in `conversations` between a resident and a business. |
| User Content → Photos or Videos | keep | Yes | App Functionality | Profile, listing, business and review photos, uploaded with the account. |
| User Content → **Other User Content** | **Tick** | Yes | App Functionality | `reviews` (`author_id`), `comments` (`author_id`), `listings` (`owner_id`), `job_applications` (message, CV file), `job_profiles`, `reports` (`reporter_id`), the Urban Profile's bio and `profile_places`. Questions typed into the Ask chat go to PersonaAI's page (not linked by the app). |
| User Content → Customer Support, Audio, Gameplay | leave unticked | — | — | Support is an e-mail link; nothing stored. |
| Browsing History, Search History | leave unticked | — | — | Searches are sent to get results and not stored (no search log table); no browsing is recorded. |
| Identifiers → User ID | keep; **add Analytics** | Yes | App Functionality, Analytics | The account. Analytics because the `google_maps_flutter_ios` manifest in the IPA declares User ID, linked, for Analytics (the app's own code does no analytics). |
| Identifiers → Device ID | keep; **add Analytics and Developer's Advertising or Marketing** | Yes | App Functionality, Analytics, Developer's Advertising or Marketing | The push token, stored with `profile_id` (`push_devices`). The GoogleMaps SDK manifest declares Device ID, linked, for Analytics and App Functionality; Firebase Messaging declares it for App Functionality. The push token is also what delivers the promotional notifications (client, 30 Nov) — hence Developer's Advertising or Marketing. |
| Usage Data → **Product Interaction** | **Tick** | Yes | App Functionality, Analytics | Linked: favourites (`favorites.profile_id`), likes and "helpful" (`reactions.profile_id`), message read times. Not linked: business, job and article view and contact counts (`business_events`, `job_events`, `article_views`) carry a random ID made on the phone, never joined to the account. The Google Maps SDK declares it, not linked, for Analytics. |
| Diagnostics → **Crash Data** | **Tick** | No | Analytics | GoogleMaps SDK and `google_maps_flutter_ios` manifests (not linked, Analytics). |
| Diagnostics → **Performance Data** | **Tick** | No | Analytics | Same two manifests. |
| Diagnostics → **Other Diagnostic Data** | **Tick** | No | App Functionality, Analytics | Firebase Messaging (App Functionality), Firebase Installations and GoogleDataTransport (Analytics), all not linked. |
| Other Data → **Other Data Types** | **Tick** | Yes | App Functionality, Analytics | Date of birth, family status, pet, interests (sign-up, Edit Profile, Urban Profile) — stored and shown, used by no targeting. Analytics because the GoogleMaps SDK manifest declares Other Data Types, linked, for Analytics (Firebase Messaging: not linked, Analytics). |

Leave unticked: Financial Info, Sensitive Info, Contacts, Purchases,
Physical Address, Other User Contact Info, Advertising Data, Other Usage
Data, Surroundings, Body.

If you would rather keep Location for the phone's position only: untick
Coarse Location as well, and add "neighbourhood, job-profile location" to
Other Data Types. Either is accurate; the table's choice describes the
neighbourhood as what it is.

### Where each answer comes from

**The app's own collection** is declared in `ios/Runner/PrivacyInfo.xcprivacy`,
aligned on 30 Nov (in the next IPA, built after the App ID change): Name,
Email Address, Phone Number, Photos or Videos, User ID, Other User Content,
Emails or Text Messages, Device ID, Other Data Types — linked, App
Functionality; Coarse Location — linked, App Functionality and Product
Personalization and Developer's Advertising or Marketing; Device ID also
for Developer's Advertising or Marketing; Product Interaction — linked, App
Functionality and Analytics. No Fitness (commented out), no Precise Location, no diagnostics
(the app's own code collects none), tracking false.

**The SDKs' own declarations**, read from the manifests inside the IPA, for
the installed versions (Podfile.lock / pubspec.lock):

| SDK (version) | Declares | Linked | Purposes |
|---|---|---|---|
| GoogleMaps 9.4.0 | Crash Data | No | Analytics |
| | Performance Data | No | Analytics |
| | Product Interaction | No | Analytics |
| | Device ID | Yes | Analytics, App Functionality |
| | Other Data Types | Yes | Analytics |
| google_maps_flutter_ios 2.17.4 | Crash Data, Performance Data, Product Interaction | No | Analytics |
| | Device ID | No | Analytics, App Functionality |
| | User ID | Yes | Analytics |
| FirebaseMessaging 12.19.0 (firebase_messaging 16.7.0) | Device ID | No | App Functionality |
| | Other Data Types | No | Analytics |
| | Other Diagnostic Data | No | App Functionality |
| FirebaseInstallations 12.19.0 | Other Diagnostic Data | No | Analytics |
| GoogleDataTransport 10.1.1 | Other Diagnostic Data | No | Analytics |
| Flutter, shared_preferences, SDWebImage, webview_flutter_wkwebview, file_picker, geolocator_apple, flutter_native_splash, package_info_plus, device_info_plus, path_provider, share_plus, DKPhotoGallery, DKImagePickerController, sqflite, SwiftyGif, app_links, nanopb, url_launcher, image_picker, FBLPromises, FirebaseCoreInternal, FirebaseCore, GoogleUtilities, quill_native_bridge, permission_handler | nothing collected | — | — |

None declares tracking, Health, Fitness or any location.

### How the label combines them

A type is **linked** if any collector links it, and its purposes are all the
collectors' purposes together:

| Label type | App | SDKs | Label |
|---|---|---|---|
| Device ID | linked, App Functionality, Developer's Advertising or Marketing | GoogleMaps linked (Analytics, App Functionality); plugin and Firebase not linked | **Linked** — App Functionality, Analytics, Developer's Advertising or Marketing |
| User ID | linked, App Functionality | google_maps_flutter_ios linked (Analytics) | **Linked** — App Functionality, Analytics |
| Product Interaction | linked, App Functionality and Analytics | GoogleMaps and plugin not linked (Analytics) | **Linked** — App Functionality, Analytics |
| Other Data Types | linked, App Functionality | GoogleMaps linked (Analytics); Firebase not linked (Analytics) | **Linked** — App Functionality, Analytics |
| Crash Data, Performance Data | — | GoogleMaps and plugin not linked (Analytics) | **Not linked** — Analytics |
| Other Diagnostic Data | — | Firebase not linked (App Functionality, Analytics) | **Not linked** — App Functionality, Analytics |
| Name, Email, Phone, Photos or Videos, Other User Content, Emails or Text Messages | linked, App Functionality | — | **Linked** — App Functionality |
| Coarse Location | linked, App Functionality, Product Personalization, Developer's Advertising or Marketing | — | **Linked** — App Functionality, Product Personalization, Developer's Advertising or Marketing |

## 2b. Final declaration checklist (Publish only after approval)

Data Collection: **Yes, we collect data from this app.**

- [ ] Contact Info: **Name**, **Email Address**, **Phone Number** — Linked; Tracking No; App Functionality
- [ ] Health & Fitness: **Health and Fitness both unticked**
- [ ] Location: **Precise unticked**; **Coarse Location** — Linked; Tracking No; App Functionality, Product Personalization, Developer's Advertising or Marketing
- [ ] User Content: **Emails or Text Messages**, **Photos or Videos**, **Other User Content** — Linked; Tracking No; App Functionality. Audio, Gameplay, Customer Support unticked
- [ ] Browsing History, Search History: unticked
- [ ] Identifiers: **User ID** — Linked; Tracking No; App Functionality, Analytics. **Device ID** — Linked; Tracking No; App Functionality, Analytics, Developer's Advertising or Marketing
- [ ] Usage Data: **Product Interaction** — Linked; Tracking No; App Functionality, Analytics. Advertising Data, Other Usage Data unticked
- [ ] Diagnostics: **Crash Data**, **Performance Data** — Not linked; Tracking No; Analytics. **Other Diagnostic Data** — Not linked; Tracking No; App Functionality, Analytics
- [ ] Other Data: **Other Data Types** — Linked; Tracking No; App Functionality, Analytics
- [ ] Unticked: Financial Info, Sensitive Info, Contacts, Purchases, Physical Address, Other User Contact Info, Surroundings, Body
- [ ] The summary page shows **no "Data Used to Track You"** section
- [ ] Publish — **only with approval**, before build 12 is submitted. The app is not live on the App Store, so the label shows to no one until a version is approved; it describes build 12.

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
