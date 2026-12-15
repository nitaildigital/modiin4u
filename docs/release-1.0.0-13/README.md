# 1.0.0 (13) — the app without the Municipal section (M4U-113)

App Review rejected 1.0.0 (12) on 4 Dec under Guideline 5.1.1(ix). Both of
Apple's screenshots were of the Municipal tab: a main tab named for the
municipality, with a government-building icon and tiles for health,
emergency, institutions, education and forms, reads as an app offering
government and health services. Apple publishes those only from an
organization's account, and the client's is a person's (Michael's review,
14 Dec).

## What changed in the app

- **Tab:** the fifth tab is "גלו" / "Discover", with a compass icon instead
  of a government building.
- **Contents:** the tab holds Shabbat times, parking and parks only.
  - Removed: the search bar, the "private app, not an official municipal
    app" notice, and the Institutions, Clinics & pharmacies, Education,
    Transport, Emergency and Forms tiles.
  - Clinics and pharmacies stay as normal categories in the business
    directory.
- **Old links:** `/municipal/<section>` links, such as an old link or an
  answer from the chat, open the Discover tab.
- **iPad:** in landscape the iPad shows the wide (desktop) layout, which has
  no bottom bar. Its home page has a Discover card in place of the Municipal
  one, and the Discover page has the wide layout's top bar.
- **Wording:** the Parking page's back link (iPad landscape) and the English
  name of one event category no longer say "Municipal".
- **Alert strip:** the municipal alert strip is not shown anywhere. It was
  already unused; the file is kept.

**Not deleted:** the removed parts are commented out, marked "M4U-113", and
come back by uncommenting them once the account belongs to an organization.
Commented out, they are gone from the Android app too. The website (Next.js)
keeps its municipal page.

**Checked** on the iPhone 17 Pro Max simulator (14 Dec):
- The tab, the three tiles, and the parks list (70 parks) work.
- `/municipal/health` and `/municipal/emergency` open the Discover tab.
- The home screen has no municipal strip.

**iPad:** checked on 15 Dec in a browser at the iPad Air 11-inch's landscape
size (1180 × 820), not on an iPad: this machine has no iPad simulator.

## Before building

1. **Build number:** raise it in `pubspec.yaml` (`version: 1.0.0+13`).
2. **Packages:** run `flutter pub get`.
3. **Pods:** check that `ios/Podfile.lock` has no `health` or `pedometer`
   entries. They return when `.dart_tool/package_config.json` was resolved
   without the `packages/*_android_only` overrides, for example after
   switching branches with the editor open. That would put HealthKit back
   into the build.

## App Store Connect

### Description

The store descriptions below are the descriptions of 1.0.0 (12)
(`docs/release-1.0.0-12/store-descriptions.md`) with the municipal wording
removed, and without the emoji icons (Harshit, 15 Dec). Nothing else is
changed.

**Changes in the English description:**
- **Opening paragraph:** shortened to one sentence that says the app is
  independent.
- **"municipal announcements":** removed.
- **"municipal points of interest":** changed to "points of interest".
- **"Municipal Information & Utilities" section:**
  - Its heading is now "Shabbat Times, Parking & Parks".
  - The line "Emergency numbers, municipal forms, and city services" is
    removed.
- **"Smart City Assistant":** renamed "Smart Local Assistant". It now
  answers "local questions" instead of "municipal and local questions".

The Hebrew description has the same changes.

**English:**

```
Modiin4u is an independent, private app, not affiliated with any government body.

Welcome to Modiin4u (מודיעין בשבילך) – the all-in-one local companion for Modi'in-Maccabim-Re'ut!

Whether you are a longtime resident or new to town, Modiin4u connects you directly with everything happening across the city in one fast, beautiful app.

Key Features:

Local Businesses & Dining
• Comprehensive local business directory: opening hours, kosher details, and contact info.
• Explore the best cafés, restaurants, and shops with authentic resident reviews.
• One-tap navigation via Waze or Google Maps.

Real-Time City News & Alerts
• Stay updated with local news, community stories, and traffic updates.
• Instant push notifications for important local alerts and events.

Events, Culture & Leisure
• Live city events calendar: concerts, kids' activities, sports, and cultural happenings.
• Discover nearby parks, playgrounds, and points of interest.

Exclusive Local Deals
• Special discount coupons and resident promotions from local shops and restaurants.
• Claim deals and support the local Modi'in community.

Real Estate & Neighborhoods
• Search apartments for rent or sale across Modi'in neighborhoods.
• Post your own listing directly with photos and property details.

Shabbat Times, Parking & Parks
• Shabbat entrance and exit times.
• City parking lots with real-time location and navigation.

Smart Local Assistant (Ask)
• Fast AI answers to common local questions.

Download Modiin4u today and experience the best of Modi'in right in your pocket!
```

**Hebrew:**

```
מודיעין בשבילך היא אפליקציה פרטית ועצמאית, ואינה קשורה לשום גוף ממשלתי.

ברוכים הבאים ל"מודיעין בשבילך" (Modiin4u) – האפליקציה המקיפה לכל מה שקורה במודיעין-מכבים-רעות!

בין אם אתם תושבים ותיקים ובין אם חדשים בעיר, מודיעין בשבילך מרכזת במקום אחד את כל המידע והאירועים שאתם צריכים בחיי היומיום:

מה תמצאו באפליקציה?

מדריך מסעדות ועסקים מקומיים
• אינדקס עסקים מקיף: שעות פתיחה, תפריטים, כשרות ודרכי התקשרות.
• מסעדות, בתי קפה וברים עם ביקורות אמיתיות של תושבים.
• ניווט מהיר בוויז ובגוגל מפות ישירות לבית העסק.

חדשות ועדכונים מקומיים בזמן אמת
• מבזקי חדשות מקומיים, חינוך וספורט.
• עדכוני תנועה ועבודות בכבישים במודיעין.
• התראות פוש על אירועים ונושאים שחשוב לדעת.

אירועים, תרבות ופנאי
• לוח אירועים מקומי: הופעות, פעילויות לילדים, חוגים וסדנאות.
• פארקים, גינות שעשועים ומוקדי עניין בעיר.
• אפשרות לשריין מקום ולשתף עם חברים.

מבצעים והטבות בלעדיות
• קופונים והטבות שוות במיוחד לעסקים מקומיים בעיר.
• חיסכון אמיתי במסעדות, שירותים וקניות במודיעין.

נדל"ן בעיר
• לוח דירות להשכרה ולמכירה במודיעין.
• מידע על שכונות העיר ותמונות מהשטח.
• פרסום דירה בקלות ישירות מתוך האפליקציה.

שבת, חניה ופארקים
• זמני כניסת ויציאת שבת ולוח חגים.
• איתור חניונים פנויים בעיר וניווט אליהם.

עוזר חכם (Ask)
• מענה מיידי לשאלות על העיר בלחיצת כפתור.

הורידו עכשיו את "מודיעין בשבילך" והישארו מחוברים לכל מה שקורה בעיר שלכם!
```

### Subtitle, keywords, promotional text and What's New

None of these may say municipal, עירייה, עירוני, government, emergency,
health or forms. These fields are not in this repository; check them in App
Store Connect.

### Screenshots

Replace the "city services" screenshot, which shows the old tab with the
Health tile, on every device size (iPhone and iPad). Use a screenshot of the
Discover tab, or of another screen.

### App Review Information → Notes

Replace the current note with:

> Build 1.0.0 (13) addresses the review of 4 December (Guideline 5.1.1(ix)).
>
> We removed the municipal section entirely. Modiin4u is an independent local
> guide (businesses, events, news, map). It offers no government, health,
> financial or other regulated services and collects no sensitive data.
