# Modiin4u — Implementation Plan

Working plan for connecting the app to the live backend. Internal document —
not for the client.

- **Branch:** `feat/live-data`
- **Supabase project:** `zbtgietqoxkglfxfocrb` (client's org, PRO, marked PRODUCTION)
- **Last updated:** 24 September 2026

---

## 1. Where we are

| Component | State |
|---|---|
| Mobile app | 44 screens built. News, businesses, restaurants, events, map, search, sign-in, favourites, settings, **real estate**, **deals** and **steps** are on live data. Community, games and the municipal services list still carry content packed inside the build. |
| Website | 17 screens built. The desktop layouts are reached through the same routes as mobile (>1100px), so they ship in the web build. Deployment assets are ready — see §1e — but no server exists yet. |
| Backend | Live. 58 tables deployed. Migrations `00014`–`00025` all applied. |
| Auth | Working end to end on a device: sign up, e-mail confirmation, sign in, password reset, profile row, account deletion. Blocked only on SMTP for the client's own first sign-in. |
| Admin area | 23 sections on live data, reachable from the app for an administrator (web build only). A moderation queue for resident-posted listings was added on 24 September. |

### The tables that are empty

Counted on 24 September. This is the single biggest thing standing between
the app and a demo, and it is content, not code.

`listings` 0 · `offers` 0 · `reviews` 0 · `challenges` 0 ·
`real_estate_agents` 0 · `business_hours` 0 · `business_menu_items` 0

Every one of those sections is built and reads its table. Each shows an
honest empty state. None of them can show anything until the client supplies
content — see §2.

### Live table row counts

`articles` 669, `businesses` 220, `entity_categories` 210,
`admin_role_permissions` 102, `tags` 71, `categories` 29, `events` 10,
`neighborhoods` 10, `home_blocks` 10, `admin_roles` 8, `ad_placements` 8,
`feature_flags` 8, `point_rules` 8, `profiles` 2.

Still empty: `offers`, `reviews`, `business_hours`, `listings`,
`real_estate_agents`, `challenges`, `daily_steps`, `games`, `media`,
`app_settings`, `campaigns`.

An empty table is not the same problem in each case. `listings` and `reviews`
are empty because nobody has posted one yet, which is correct. `offers`,
`challenges` and `business_hours` are empty because **nothing can create
them** — there is no admin form and no import — so the screens that read them
would show nothing even once wired.

---

## 1a. What is still made up

Audited 24 September by grepping every feature for database access and for
hardcoded lists, then fixing down the list. This is what the app *asserts*
that is not true, and what has been dealt with.

### Fixed this session

| Screen | What it was claiming | Now |
|---|---|---|
| **Real estate** (whole feature) | One invented flat — ₪3,650,000, agent "Zeev Schumacher" — on every listing page whatever the id; three invented Tel Aviv flats in My Apartments; a form whose fields had no controllers and whose Submit wrote nothing | On `listings`. Posting works, arrives `pending`, photographs upload |
| **Deals** (both screens) | Offers on shops that are not in Modiin — Nike, mCaffeine, "Urban Plate Kitchen & Bar" — with countdowns that were fixed strings; category counts of 62/48/31; eight "Upto 80% Off" tiles with nothing behind them | On `offers`. Claiming writes `offer_claims` and shows the real code |
| **Steps** | Three people who do not exist on a leaderboard — "Daniel Cohen", "Maya Levi", "Amit May" — plus a fabricated step count, streak, weekly chart, calorie figure and four walking routes | Reads the phone's pedometer, writes `daily_steps`; leaderboards from two SECURITY DEFINER functions, opt-in only |
| **Profile** | A "Real Estate Broker" badge on every resident; family status, pet and date of birth pre-filled with "Married", "Yes", "12 May 1990" and then discarded on save | Badge reads the real flag; the three fields save |
| **Municipal** | A fixed Shabbat date; a "High availability" parking claim; eight tiles that did nothing at all when tapped | Shabbat computed; parking claim removed; dead tiles greyed "coming soon" |
| **Business menus** | The Menu tab showed the same invented menu — hummus, lamb chops, Israeli beer — on all 220 businesses | `business_menu_items` (migration 00023); tab hidden when empty; admin editor gained a Menu tab |
| **Every sorted list** | `.order()` in postgrest-dart defaults to `ascending: false`. Seventeen calls relied on it meaning ascending, so categories, neighbourhoods, tags, events and admin lists were all in reverse | All seventeen made explicit |
| **Admin › real estate** | Creating a listing always failed — it wrote a column `type` that does not exist and a text `neighborhood` where the column is a foreign key, and never collected the NOT NULL `title`. Sale/let filters matched nothing. Rentals showed ₪0 | Fixed; adds approve / reject for the resident queue |

### Still to do

| Screen | What it shows now | Table | Blocker |
|---|---|---|---|
| **Games** | Placeholder screen | `games`, `game_sessions` | No content, and no admin form to create one |
| **Community** | Placeholder screen | `comments`, `reports` | Needs a product decision on what community *is* here |
| **Professionals** | Placeholder detail screen | `businesses` by category | Small — wire to the existing provider |
| **Business hours** | Nothing shown on a business page | `business_hours` | Table empty. The admin form exists (businesses › 2nd tab); needs the client to fill it, or an import |
| **Menus** | Tab hidden everywhere | `business_menu_items` | Table empty. The admin form now exists (businesses › Menu tab); needs the client to fill it |
| **Reviews** | Nothing shown | `reviews` | Table empty by nature — needs residents, and sign-in now works |
| **Web screens** (17) | A frozen JSON export in `assets/data/`, plus the hardcoded map pins | various | Separate track; not deployed anywhere yet |

### Translations

Roughly 400 hardcoded English strings remain on mobile screens, and ~600 more
on the `web_*` screens. Done so far: profile, edit profile, favourites,
change password, the whole real-estate feature, both deals screens, steps,
municipal. Biggest remaining: `business_detail_screen` (36),
`signup_screen` (27), `events_map_screen` (45), `restaurants_map_screen` (39).

## 1c. Design audit — 24 September

47 Figma exports in `~/Downloads/M4U/` compared screen by screen against the
code by six parallel read-only passes. Roughly 120 findings; grouped by cause
below, worst first. Nothing here has been fixed yet.

### A. Screens that are still entirely invented

These were never converted. Each shows the same fiction to every user.

| Screen | What it serves | File |
|---|---|---|
| **Real Estate tab** — the main one | 8 hardcoded flats. `listingsProvider` exists and this file imports nothing | `realestate/screens/realestate_screen.dart:55` |
| **Real-estate map** | 14 invented pins; every "View Full Details" pushes `/listing/1`, which cannot resolve | `realestate/screens/realestate_map_screen.dart:25` |
| **Neighbourhood detail** | Takes a `neighborhoodId` and never uses it — every neighbourhood renders as "Moriah" with invented counts | `realestate/screens/neighborhood_detail_screen.dart:39` |
| **Restaurants map** | 24 invented places; details push `/business/restaurant_<hashCode>` | `restaurants/screens/restaurants_map_screen.dart:45` |
| **Unearned ratings, on screen** | Business cards, restaurant cards and the business page all printed a gold star beside "0.0 (0)" — truthful, but it reads as a bad score rather than as no score. The restaurant card also carried "👁 0 Views", in English, against a column the table does not have | Reads "אין דירוג עדיין" until a review earns a score; the views figure is gone |
| **City map** | `/map` is one of five bottom-nav tabs. The desktop layout read a frozen WordPress export and, whenever that was empty, fell back to pins written into the source — "Cafe Greg", "Pizza Prego", four car parks, three apartments — each with a rating and review count nobody had given, each routing to `/business/demo_2` or `/listing/demo_0`, which match no row. The Events, Parking and Real Estate layers came from that list **always**, even after the export loaded. A generator then wrote a description for any pin lacking one: every property got the same paragraph about a "mini penthouse 6 rooms in Avni Chen, 140 m², balcony 18 m², payment schedule 20/80", every car park was declared open around the clock, and a business with no reviews was described as "rated - by 0 residents". "Property Type: Apartment" was printed for every listing whatever it was | Both layouts read `mapPoisProvider`: businesses, events and listings, all live, each pin opening its own row. The generator is gone — no description means no About section. Parking is dropped: there is no table and could not be one |
| **Community feed** | The worst of them. The screen opened with a feed written into the source: named residents holding conversations, a plumber and an electrician given as **real-looking telephone numbers** ("מוטי שרברב — 050-1234567"), a named restaurant recommended by a "resident" with a claim about its kashrut, and a pothole reported at a real street address with a note that the municipality had been told. Two composers offered to post; both wrote into a list held in the widget, so a post vanished on the next rebuild. Search and notification buttons had empty handlers | The feed is empty and says so — there is no `posts` table in the schema, so nothing can fill it. Both composers say the same rather than opening. The dead buttons are gone |
| **Events and Deals on the desktop layouts** | The same routes told a different story above 1100px. 16 invented events with venues, prices and interest counts; a "Load More" that re-showed the same pool as if it were new; category circles reading 157 / 32 / 24 / 45 / 15 / 41. The event detail page took an id and read nothing with it — every id rendered "Summer Music Night", the same two paragraphs, a five-line "What's Included", four coloured circles as attendee faces, an organiser named "Modiin Community Events" and a map pinned to one constant coordinate. Deals carried 8 offers on businesses that are not in Modiin, with discount badges, a "Residents Only" shield no column backs, and a countdown that was the literal string "2d : 14h" | All four on live providers. RSVP writes `event_attendees`; Save writes `favorites`; Share works; sort is a real menu over `start_date`. Category filters removed — `events` has no category column — while the Deals ones were wired, because `offer_categories` does back them. Counts are counted from rows in hand |
| **Admin dashboard** | It read four lists written into the source — six invented people, four businesses, four articles, three reviews — as `StateNotifier`s. So banning someone, approving a business or deleting a review **changed a list in memory and wrote nothing**. The client would have believed he had acted | On the live tables. `setBanned` writes `profiles.is_banned`; review moderation writes `reviews.status`, which migration 00025 then rolls into the business's rating. Businesses and articles use the live providers the panel's own sections already had. ~2,000 lines of dead widgets removed with it |
| **"Contact Us", everywhere on the web** | The header CTA on every web page had `onContactTap ?? () {}` — drawn on all of them, doing nothing. The footer published a phone, an e-mail and a WhatsApp number as plain text nobody could tap | The details are named once in `web_chrome.dart` and the header opens the e-mail. All three footer rows act. The address is `modiin4uoffice@gmail.com`, corroborated as the client's — it is the same account that owns the Kamatera server |
| **Two zero-counts on mobile** | Events printed "0 מתעניינים" on every row; the Deals banner sat under three page dots claiming it was one of three and could be paged, when it is a single box that does not scroll | Both gone |
| **Notifications** | The bell in the header opens this from every screen. It listed six notifications written into the source: a 20% offer from פיצה פרגו, a four-room property "matching your search" at ₪2,450,000 — with `listings` empty — fifty points awarded for a review nobody had written, roadworks on a named street, and a street-food festival tomorrow that told the reader **"you confirmed you were coming"**. The schema has `admin_notifications` and nothing for residents | Empty, and it says so. "Mark all as read" went with the list it was marking |
| **Help & Support** | Entirely hardcoded English, and two answers described screens that do not exist. One sent people to "Settings → Notifications" to toggle News, Deals, Neighbourhood Updates and Real Estate Alerts: Settings has no such row, nothing reads the `NotificationPreferences` model, and there is no preferences screen anywhere. Another listed the Favourites filters as Restaurants, Events, Bars, Apartments and News. "Contact Us" was an empty TODO | Translated, both languages. The notifications question is gone rather than answered wrongly; the Favourites answer names the real filters. Each remaining answer was checked against the screen it describes. Contact Us opens the address the footer publishes. A search with no match says so instead of leaving the page blank |
| **Professionals** | `/professional/:id` rendered the same invented person whatever id it carried: "יוסי רביבו", a plumber, 4.8 from 43 reviews, "available now", "replies within ~15 min", a 15 km service radius, six specialisms and two named reviews with quoted text. The feature was one orphan file — no list, no provider, no model, no table — and its only caller pushed `/professional/demo_$i` from a web screen | Screen and route deleted. A professional here is a business in a service category, which is what the web navbar's own "Professionals" link already pointed at |
| **Restaurant card "Contact"** | Empty handler, and drawn even for a business with no number on record | Dials the number, and is not drawn without one |
| **Events map** | 14 invented events; details push `/event/map_<hashCode>` | `events/screens/events_map_screen.dart:45` |
| **Home — "Deal Near You" / "Apartment Near You"** | Hardcoded tiles routing to `/deal/demo_0`, `/listing/demo_N` | `home/screens/home_screen.dart:390,455` |

### B. Invented values on screens that are otherwise live

- **Every event** is labelled "Music" (`event_detail_screen.dart:280`), attributed
  to "Modiin Community Events" (`:490`), pinned at one fixed coordinate
  (`:573`) while its real lat/long are parsed and ignored, and has a paragraph
  about "Summer Music Night" appended to its description (`:549`).
- **Shabbat candle-lighting** still prints `'Starts 18:42'`
  (`municipal_screen.dart:306`) — the same class of unknowable claim removed
  from the parking card the same day. Missed.
- **The challenge card** prints 82,450 / 150,000 / 55% regardless of the
  challenge (`steps_screen.dart:507`), now that a real one can exist.

### C. Controls that are drawn and do nothing

- **RSVP writes nothing.** `event_attendees` is untouched anywhere in `lib/`;
  the button is a local `setState` and the state is lost on re-entry.
  `event_detail_screen.dart:772`
- **Reviews, replies and photo uploads on a business are in-memory only** and
  show a success toast. `business_detail_screen.dart:1022, 1817, 783`
- **"Continue with Google"** is an empty TODO; no OAuth anywhere.
  `onboarding_screen.dart:150`
- **Sign-up discards** date of birth, family status and pet — the same bug
  fixed on Edit Profile, still present here. `signup_screen.dart:29` vs `:77`
- **Edit Profile discards an edited email** and never uploads the chosen
  avatar. `edit_profile_screen.dart:90`
- **Seven search fields are `Text`, not `TextField`** — restaurants, events,
  municipal, both maps, real estate, category lists.
- Hearts on browse and neighbourhood cards, the My Apartments kebab,
  "Contact Us", "View Challenge", "View on Map".

### D. Written screens nobody can reach

`/change-password`, `/change-language`, `/help-support`, `/terms` — all exist
and are routed; Settings links to none of them and opens hardcoded bottom
sheets instead. Also unreachable: `/events-map`, `/realestate-map`,
`/neighborhood/:id`, and the side menu has no Logout.

### E. Defects in the 24 September work itself

- Weekly chart Y-axis is a fixed `['12K'…'0']` while bars scale to the week's
  best day — bars do not line up with their own axis.
  `steps_screen.dart:444` vs `:402`
- Nearby-listing cards print "null m²", "4.0 Rooms", "Floor null".
  `listing_detail_screen.dart:1162`
- Nearby-listing cards ignore `coverUrl` and draw a gradient. `:1012`
- Municipal quick-info row is lopsided after the parking card changed.

### Correction to record

An earlier summary said the real-estate feature was "entirely on live data".
That was wrong. Three screens were converted — add apartment, my apartments,
listing detail. The main Real Estate tab, its map and neighbourhood detail
were not, and are listed in section A above.

---

## 1d. Fixed since the audit — 24 September

Worked through the audit in the order agreed: own defects first, then
controls that lie, then invented values, then whole screens. All verified on
a device against the live database, with every test row deleted afterwards.

| Area | Was | Now |
|---|---|---|
| **Own defects** | Step chart axis fixed at 12K while bars scaled; nearby cards printed "null m²" and "4.0 Rooms"; Shabbat card printed "Starts 18:42" every week | Axis follows the data on whole thousands; absent figures are left out; the lighting time is gone (no zmanim source) |
| **RSVP** | A local `setState`. Wrote nothing, forgot itself on re-entry, and the count beside it never moved | Writes `event_attendees`; migration 00024 keeps `rsvp_count` in step; state reads back; cancelling marks rather than deletes |
| **Reviews** | Inserted into a list held in memory, with "Review submitted! Thank you 🎉" | Writes `reviews` as `pending`; migration 00025 rolls an approved review into the business's rating |
| **78 business ratings** | "4.5 (87 reviews)" on businesses where `reviews` is empty — seeded with the import | Zeroed. Visible change; one revert if the figures are wanted for a demo |
| **Photo upload / reply** | Toasted success, wrote nothing | Removed — both need a product decision (moderation; and a resident reply has no home in the schema) |
| **Home rows** | "20% Off All Pizzas" and four invented flats, routing to `/deal/demo_N` and `/listing/demo_N` | On `offers` and `listings`; heading hides with the row when empty |
| **Real Estate tab** | 8 invented flats; dead search, dead chips, untappable cards, a button reading "Sign up with Email" | On `listings`; search, chips and tabs all filter; cards open; button opens the map |
| **Real-estate map** | 14 invented pins; "view details" pushed `/listing/1` | On `listings`; opens the right listing; pin is a house, not a person |
| **Listing detail map** | A flat pastel box with a faint glyph | A real map at the listing's coordinates; the button opens the phone's maps app |
| **Events list + map** | Search was a `Text`; pill read "Add to Calendar" with no handler; map served 14 invented events whose details pushed `/event/map_<hashCode>` | Search filters; pill opens the map; map reads `events` and opens the right one |
| **Event detail** | Every event labelled "Music", attributed to "Modiin Community Events", pinned at one fixed coordinate, with a "Summer Music Night" paragraph appended | All four gone; map uses the event's own coordinates |
| **Business menus** | The same invented menu on all 220 businesses | `business_menu_items` (00023); tab hidden when empty; admin editor added |
| **Sign-up** | Discarded date of birth, family status and pet; English form with two Hebrew fields; untappable terms links; "Business" contradicting its own subtitle | All saved; translated; links open `/terms`; reads "broker" |
| **Settings** | Four rows opened hardcoded bottom sheets while the real screens were reachable from nowhere | Opens change-password, change-language, terms and help |
| **Municipal** | Fixed Shabbat date, a "High availability" parking claim, eight tiles that did nothing | Shabbat computed; claim removed; dead tiles greyed "coming soon" |
| **Admin** | No section for `challenges` or `real_estate_agents`; creating a listing always failed (wrote a column that does not exist) | Both sections added; editor fixed; approve/reject queue for resident listings |
| **Sorting, everywhere** | `.order()` in postgrest-dart defaults to descending; 17 calls assumed ascending | All explicit |
| **Restaurants map** | 24 invented places — several addressed in Tel Aviv and Jerusalem, sharing a handful of copied ratings; "View Full Details" pushed `/business/restaurant_<hashCode>`; the list's "View on Map" went to `/map`, so the screen had no way in. The desktop layout of the same route carried 8 more, every row and pin pushing `/restaurant/1`, three of its five cuisine filters naming categories the database does not have, a "Sort by" chevron with no handler, and a "Contact" button with an empty one | 60 real food businesses from `businesses`, at their own coordinates, coloured by category; search filters; rating shown only where reviews earned it; cuisines come from the admin's sub-categories; sort works; Contact dials the number and is not drawn without one; every click opens the business it names |

### Migrations added: 00021–00025

Listing photo policies, steps leaderboard functions, business menus, RSVP
count trigger, review rating rollup. **00026** adds avatar storage policies.
All applied.

### Still outstanding

- **Neighbourhood detail** — every neighbourhood renders as "Moriah";
  unreachable on mobile.
- **Notification preferences** — `lib/features/settings/models/notification_preferences.dart`
  exists with flags for news, deals, neighbourhood and real estate, and
  **nothing reads it**. There is no preferences screen. Either build one or
  delete the model; leaving it invites another wrong FAQ answer.
- **`web_events_category_screen.dart`** — converted to live data, but nothing
  in `lib` constructs `WebEventsCategoryContent`. `/events` resolves to
  `EventsScreen`, so the three-panel category layout is unreachable. Route it
  or delete it.
- **The Deals banner** — a 200px gradient box with a faded icon, on both
  layouts. No source, no content, decorative filler. Needs a product decision
  rather than a fix.
- **News list** — the design's per-category sections replaced by one flat
  list. Confirmed blocked on 24 September, not merely unfinished: `articles`
  has no category column, and `entity_categories` holds 210 rows of which
  **every one is `entity_type = 'business'`** — no article is linked to a
  category anywhere. The `categories` table does carry news categories
  (municipal, business-news, sports, education-news, culture, safety), so the
  fix is a data job: link the 669 articles, then the sections follow. Nothing
  can group them until then.
- **Google sign-in** — an empty TODO on the first screen; no OAuth anywhere.
- **The terms of service exist only in English.** Ten const sections in
  `terms_conditions_screen.dart`, no Hebrew. The app opens in Hebrew and this
  is the document a resident agrees to when they sign up, so it is the one
  piece of text that ought not to be in the second language. The desktop page
  wraps it in explicit LTR so its punctuation does not land on the wrong end
  of every sentence, and says plainly that it is English only. **The client
  needs to supply a Hebrew version** — it is not something to translate on
  his behalf.
- **The 19 seeded businesses** — see §1f. Kept deliberately for now; must go
  before launch.
- **~300 English strings** on mobile screens, ~600 on `web_*`.
- **Games** — a placeholder, waiting on a product decision.
- **Community** — the invented feed is gone (see above), but the feature
  still needs a `posts` table and a moderation story before it can open. It
  is also reachable only from the **web** home screen; nothing on mobile
  links to `/community`.
- **Two orphaned widgets deleted** — `news_preview.dart` (pushed
  `/article/demo_0`) and `category_row.dart`. Neither was referenced from
  anywhere; both carried routes that match no row.
- **"Contact Us"** in the web header — still an empty handler, on the same
  footing as Help & Support above: there is no destination decided yet, and
  inventing one would be worse than leaving the button plainly unfinished.
- **Dine-in and take-away filters** — dropped from the restaurants map.
  `has_takeaway` is false on all 220 rows and there is no dine-in column, so
  one checkbox would have emptied the list and the other narrowed nothing.
  They come back when the data does.
- **The heart on a web listing row** — local `setState`; favourites are live
  elsewhere in the app but this row is not wired to them.

---

## 1e. Web deployment — Kamatera

No server exists yet. Nothing here has been run against one. The files are
written so that provisioning is the only remaining step, and so the shape of
the server is decided before it is paid for.

### What was written

| File | What it does |
|---|---|
| `tool/deploy_web.sh` | Builds with the redirect URL compiled in, rsyncs `build/web/` to the server, fixes ownership. `--build-only` and `--dry-run` supported. |
| `deploy/nginx/app.modiin4u.co.il.conf` | gzip, cache rules, the SPA fallback, security headers. |
| `deploy/README.md` | One-time server setup, the `.env.local` keys, and what will bite. |

### The bug this found

`lib/main.dart` had no `usePathUrlStrategy()`, so web URLs were `/#/…`. That
would have broken `AUTH_REDIRECT_URL` outright: the browser fetches
`/auth/callback`, nginx returns `index.html`, go_router reads an empty hash
and opens the home screen. Someone confirming their e-mail address would
have landed on the home page with no word that it had worked, and no way to
tell the confirmation had gone through. Fixed, with the reason in a comment —
it is the kind of line that looks removable.

It also makes the nginx `try_files … /index.html` fallback load-bearing
rather than a nicety: without it every route but `/` 404s on refresh.

### Recommendation, for the client to approve before anything is bought

| | |
|---|---|
| Size | 1 vCPU / 1GB RAM / 20GB SSD |
| Region | **Israel (Tel Aviv)** — the audience is in Modiin |
| OS | Ubuntu 22.04 LTS |
| Cost | roughly $4–6/month |

That is enough because the server only hands out static files. No Dart, no
Node, no database on it — every query goes from the browser to Supabase. If
traffic ever justifies more, the honest next step is a CDN in front, not a
bigger box.

**DNS is at uPress, not Kamatera.** `modiin4u.co.il` uses `ns1.upress.io`, so
the `A` record `app` → server IP is added in uPress's panel. Kamatera's DNS
settings have no effect on this domain.

**Kamatera's panel cannot be driven from here.** It would need the client's
login and almost certainly a second factor. The server gets created by hand;
what is needed back is the IP and SSH access, after which the deploy is one
command.

### After the server exists

1. `A` record at uPress: `app` → the IP.
2. nginx + certbot per `deploy/README.md`. Certbot must run *after* DNS has
   propagated — it proves ownership over port 80.
3. Add `https://app.modiin4u.co.il/auth/callback` to Supabase's redirect
   allow-list. Until then the confirmation link is refused.
4. `tool/deploy_web.sh --dry-run`, then for real.

### Open question

The web build contains the **whole** app. The admin area is gated on
`kIsWeb`, not built separately, so every resident screen ships with it. If
`app.modiin4u.co.il` is meant to be the admin panel only, that needs a
separate build flag — not done, and not guessed at.

SMTP is a separate matter and deliberately untouched here.

### The server's size — 30 Oct

The server was bought far larger than recommended above: 4 cores (type B,
General Purpose), 8 GB of memory, 100 GB of disk, daily backups, 5 TB of
traffic — $99 a month. The free first month (promo `1MONTH300`, 16 Sep)
hid it until Kamatera warned that the prepaid balance was running out. In
35 days the site used about 1.1 GB of memory, 12 GB of disk and some 22 GB
of traffic, and the CPU sat idle: it is built on our side and only runs the
Next.js server and nginx, with the data in Supabase.

With the client's approval it is now 2 cores and 4 GB, still type B — $54 a
month. Type A was $31, but its CPU is shared and guarantees nothing, and
this serves the public site and the panel. The backups stay: the
certificates, nginx settings and the site's service live only on the
server. The disk cannot be shrunk in place and is left at 100 GB. The
restart took about 20 seconds of downtime; going back up is the same change
under Configure.

The account is prepaid: the client deposits, and Kamatera warns before it
runs dry. He was advised to ask for monthly card billing.

---

## 1b. How the app is meant to work

Written down because the plan below only makes sense against it.

**Two kinds of account**, chosen at sign-up:

| | |
|---|---|
| **Regular user** (`resident`) | A resident. Browses, saves favourites, posts an apartment of their own, counts steps. |
| **Real estate broker** (`broker`) | Lists property professionally. Same app, and the listing is marked as coming from an agent. |

The choice is carried in the account's metadata as `is_broker` and lands on
`listings.is_broker`, which is what the card means when it says a listing came
through an agent rather than from the person who lives there.

**What a resident can create.** Only property: `/add-apartment` and
`/new-listing` write to `listings`, and `/my-apartments` lists what they
posted. Row level security ties each listing to `owner_id`, so someone edits
their own and nobody else's.

**What a resident cannot create.** A business. `businesses.owner_id` exists
and nothing in the app writes it — there is no "claim my shop" flow, and the
client enters every business from the panel. That matches his answer: he
manages the directory himself.

**Who manages everything else.** The client, from the control centre — the
directory, the news, categories, offers, events, and the property listings
residents post.

**The chain, end to end**

```
sign up  →  confirm the address  →  signed in
                                      │
                  ┌───────────────────┼───────────────────┐
             save favourites     post an apartment    count steps
                                      │
                             appears in the property
                             section and on the map
                                      │
                          client reviews it in the panel
```

Every step after "signed in" needs the session to be real. That is why the
authentication work below is first: nothing downstream of it can be finished,
or even tested, until it holds.

---

## 1g. The web build, looked at — 25 September

Built it, served it and opened it in a browser at 1440, 1600 and 1920. Until
now the desktop layouts had only been checked by the analyser.

**What holds.** The home page and the businesses page render real data:
genuine Hebrew headlines with their own photographs and real datelines, and
category tiles reading 54 / 37 / 19 / 18 businesses, which match the database
exactly. The eight desktop screens converted on 24 September work.

**The navbar did not.** The design is drawn at 1920 with a 160px gutter, and
that gutter was fixed. On a 1440 laptop it took a fifth of the window, the
seven links were each given an equal share, and every one ellipsised at
once — the bar read `Profess…  Modiin …  Real Estat…  Restauran…  Busine…`.
Three fixes, all in `web_chrome.dart`, so they land on every page:

- the gutter shrinks with the window, 160 down to 24
- each link takes the width its own label needs instead of an equal share,
  and the row scrolls if they genuinely do not fit
- below 1700 the three "… in Modiin" labels drop those two words. The whole
  site is Modiin; the long forms stay where there is room for them

Most laptops are 1440 or 1536, so this was the common case, not the edge.

**Onboarding.** Every word on the first screen anyone sees was hardcoded
English while the app opens in Hebrew, so English sat inside a right-to-left
layout and the punctuation landed on the wrong side: `,Everything in Modiin`,
`.in one place`, `?Don't have an account`. Translated.

### Desktop layouts, started

The Figma file has 17 web frames and all 17 are built. The screens below had
no web design at all, so they follow the pattern the existing ones
established — `WebNavbar`, a 1600px content column, `WebFooter` — rather than
anything invented.

**Business detail is done.** It mattered most: every business card on every
desktop page opens it, and it was drawing the phone column stretched across
the window, with no navbar and no footer. It is one file with two
arrangements rather than a second copy — `build` switches at 1100 and both
call the same builders, so the tabs, menu, photographs and reviews have one
implementation. The photograph runs across the top; the page sits in the
left column; rating, address, neighbourhood and the actions stay in a card
beside it instead of being scrolled past.

Two things found while looking at it in a browser:

- the action row is laid out for a phone's full width, and in a 440px column
  the call button's label ran past the card's edge. It stacks now, the four
  icons on their own line.
- the reviews panel drew "0.0", five hollow stars and five 0% bars for a
  business nobody has reviewed — which reads as rated badly rather than not
  rated. It says so instead, matching the rest of the app.

**Ten more desktop layouts.** Account — login, sign-up, profile, edit
profile, settings, favourites. Property and deals — add apartment, new
listing, my apartments, deal detail. Each is a new `web_*` file plus a
breakpoint in the mobile screen; the mobile bodies moved verbatim into
`_buildMobile` and not one line of them changed. No provider, query, route
or ARB key was added or altered — these screens were already on live data,
so only the arrangement is new.

Checked in a browser: `/my-apartments` and `/add-apartment` render with the
navbar, the footer, and an honest "No apartments listed yet" — `listings`
has no rows, and that is the right thing to show.

**The avatar that was never uploaded.** Edit Profile has had a photo picker
since it was built. It opened the gallery, put the chosen image in the avatar
circle, and `_save` then called `updateProfile` without it. Someone picked a
photograph, watched it appear, saved, and found it gone the next time. The
`media` bucket admitted an administrator (00017) and a resident writing to
their own listing folder (00021), but nothing for avatars — so there was
nowhere for it to go. Migration **00026** scopes `avatars/<uid>/` the same
way, and both the phone and desktop screens upload to it now.

### What rendering the pages caught that the analyser could not

Every screen now has a desktop layout except the auth callback and the
splash, which centre their content and read correctly at any width. Sixteen
this morning, forty-two now.

Five defects surfaced only because somebody looked at the pages:

- **`WebSection` shrink-wrapped its child.** `Center` passes loose
  constraints, so a section containing only text collapsed to the width of
  that text and sat in the middle of the window. Every existing page happened
  to contain a `Row` with an `Expanded`, which hid it. Two people hit it on
  the same afternoon. Fixed in `web_chrome.dart` so it stops being a trap.
- **The app theme fills its text fields** and rounds them to 50px, so a
  search field inside a custom-bordered pill drew a second, rounder pill
  within the first. `filled: false` on the municipal and restaurants-map
  fields.
- **A time range is bidi-neutral**, so "08:00–19:00" rendered in Hebrew as
  "19:00–08:00" — the opposite of what it says. Forced LTR.
- **`.gitignore` swallowed a new file.** Line 48 read `games/` with no
  leading slash, so it matched `lib/features/games/` as well as the Unity
  projects it was written for. `web_games_screen.dart` would have been
  written and never committed, silently. Anchored to `/games/`.
- **Two pieces of invented content still on the phone**, found while building
  their desktop twins. The community header carried "12,340 members · 48
  posts today" and a row reading "23 new posts · 5 new members · 1 active
  poll" — over a feed that has not opened, against a schema with no posts
  table, no membership table and no poll. And the steps screen's challenge
  card read "Walk 150,000 steps", "82,450 / 150,000", "55%" and "Prize: ₪500
  Shopping Voucher", all written in. That card is gated on there being an
  active challenge, so it draws nothing today — but the moment the client
  added one, it would have shown that challenge's name above somebody else's
  numbers. It reads the row now.

**A caching note for anyone verifying a web build locally.** Flutter
registers a service worker, so a rebuild keeps serving the old bundle even
after a reload with a changed query string. Serve each build on a fresh port,
or clear `caches` and unregister the worker first. Two rounds were lost to
this.

**Still true of the desktop layouts:** they are laid out for 1920 and only
the navbar was hardened. Content columns are capped at 1600 and centre, which
holds down to about 1100, but nothing below that has been looked at.

### Three policies that let the public key do anything — 25 September

**Found and closed the same afternoon.** Migration `00027_drop_dev_policies.sql`,
applied to the live database.

The anon key ships inside the JavaScript bundle at app.modiin4u.co.il; anyone
can read it out of the page source. That is normal and by design — the row
level policies are what stand behind it. Three of them did not.

- `dev_articles_full_access` and `dev_businesses_full_access` were
  `for all using (true) with check (true)` to role `public`, left over from
  development. `ALL` covers INSERT, UPDATE and DELETE, so **anybody at all
  could rewrite or delete any of the 669 articles and 220 businesses.**
  Confirmed without writing a row: an insert with no title returned `23502`,
  a not-null violation, rather than `42501`. The policy had already let it
  through; only the missing column stopped it.
- `profiles_select_public` was `for select using (true)`, with the comment
  "public profiles (name, avatar, neighborhood)". A policy applies to rows,
  not columns, so it handed out the whole row: reading `profiles` with the
  anon key returned `email`, `phone`, `date_of_birth` and `family_status`
  for every resident. Two rows today. Every resident in the city after launch.

**Why they survived.** Migration 00014 wrote the correct replacements —
`profiles_read_own`, `articles_read_published` — but dropped only the names it
was introducing. The 00013 and dev policies stayed, and Postgres ORs
permissive policies together, so the loosest one decides. A tightening
migration that does not drop what it replaces changes nothing.

Checked before dropping: the app reads `profiles` only by `id = auth.uid()`;
the steps leaderboard reaches other people's names through a `security
definer` function, which these policies do not govern; and both
administrators are active rows in `admin_users`, so `is_admin()` holds and the
panel keeps its access. Tested inside a transaction and rolled back before
being applied for real.

Verified with the anon key afterwards: articles 667 (drafts no longer
readable), businesses 219 (the pending one hidden), profiles 0 rows, and the
insert probe now returns `42501`. The news page and the admin panel both
still render.

**Worth a look before launch:** no other table was scanned for a policy of
this shape beyond the three named here. The `*_read_all` policies on
categories, tags, neighbourhoods, feature flags and the rest are SELECT-only
on reference data, which is intended.

---

### What the live admin panel caught — 25 September

Signed in to the deployed panel as the test account and worked the sections.
Two defects, both invisible from the code alone:

- **Analytics generated every figure at random.** `admin_analytics_provider`
  built its numbers with `rng.nextInt` — "127 active now", "1,834 sessions
  today", "6,720 page views" — and the Refresh button rolled them again, so a
  second look gave different numbers with the same confidence. The database
  holds two profiles. There is no analytics table behind any of it.
- **The list capped at 500 rows and said so as if it were the total.**
  `articles` has 669. The oldest 169 could not be seen, searched or edited,
  and the header read "500 כתבות" as though that were the whole table. Both
  notifiers now ask Postgres for the count separately from the rows
  (`CountOption.exact`), so the header reads "500 מתוך 669 כתבות" and a
  "load more" button under the table widens the window. **Both verified in a
  browser**: the header reads "500 מתוך 669 כתבות" with "טען עוד (169 נותרו)"
  beneath the table, and pressing it leaves the rows in place and the header
  reading "669 כתבות".

**The other twenty sections share that shape** and are under the cap today —
businesses 220, tags 71, categories 29, neighbourhoods and events 10, and the
rest empty. They will need the same two lines the day any of them passes 500;
the notifier already reports `totalCount` and exposes `loadMore()`, so it is
the header and the footer button only.

**The news feed fetches all 669 articles at once** — `article_repository`
orders by date with no limit, which works because Supabase's ceiling is 1000,
and will stop working when the client's 670th article makes it 1001. Paging
the reader's news list is a change to how that screen behaves, so it is
flagged rather than done.

---

## 1f. What `supabase/seed_remote.sql` put in the live database

**Decision on 24 September: leave them for now, remove before launch.**
Recorded here so nobody has to rediscover it.

The seed file wrote more than businesses. Matching its slugs against the live
tables on 25 September:

| | seeded | real |
|---|---|---|
| `businesses` | 19 | 201 (the WordPress import) |
| `articles` | **8** | 661 |
| `events` | **9 — all of them** | 0 |

**The eight seeded articles carry invented view counts** — 3,200, 2,100,
1,800, 1,450, 1,240, 890, 560, 430. They are the only articles in the table
with a non-zero `view_count`, so the 11,670 total on the analytics tab is
those eight numbers added up. The tab states that 8 of 669 articles carry a
count, which is true and visible, but the figure behind it is seed fiction and
will keep being reported as reach until the rows go.

**Two of them are flagged `is_featured`** — `anaba-park-upgrade` and
`light-rail-update` — so they are what the news page puts in its hero slot.
Neither has a `featured_image`, which is why that slot renders a placeholder.
The front page of the site leads on invented content with a missing picture.

**All nine events are seeded**, and their 7,740 views are invented the same
way. There is no real event in the table.

Separately, **25 published articles have no `featured_image`**, and 17 of them
are genuine WordPress imports (`water-park-ligad`, `ben-shemen-forest`,
`mitzpe-natan` and so on).

It was assumed on 25 September that their pictures had been lost in the
import. They had not. Asked the source site directly — `/wp-json/wp/v2/news`
for each slug — and every one comes back `featured_media: 0` with no `<img>`
anywhere in the body either. **The client's own site has never had a picture
on these articles.** So there is nothing to migrate and no tool to write: the
pictures do not exist, and only the client can supply them.

Until he does, those articles are text with a gradient where the photograph
would go, which is what the card already draws. Worth raising with him as
content to fill rather than a bug to fix.

`businesses` holds two populations, and they are easy to tell apart:

| | 200 rows | 19 rows |
|---|---|---|
| `created_at` | all `2026-09-23` — the WordPress import | spread over 2022–2025, **every one on the 18th of a month** |
| `website` | 120 have one | **none** |
| `cover_url` | 129 have one | **none** |
| `neighborhood_id` | none set | **all 19 set** |

The nineteen are seeded placeholders. Their telephone numbers give it away:

```
08-9711111  08-9712222  08-9713333  08-9714444  08-9715555
08-9716666  08-9717777  08-9718888  08-9712345  08-9714567
```

Repeating and sequential digits. Their names are generic — Modiin Laundry,
Eli's Garage, Modiin Flowers, Modiin Pet Shop, Vision Optics — and three of
them are the same names that were written into the old map pin list: קפה גרג
(Cafe Greg), פיצה פרגו (Pizza Prego), Japan Japan.

Two are worse than filler: **ד"ר שלומי כהן — רופא שיניים**, a dentist, and
**עורך דין דנה לוי**, a lawyer. Invented professionals with invented numbers.

### What they affect

- They appear in the app as ordinary businesses, with a call button that
  reaches nobody.
- They are counted in the category tiles — the "54 מסעדות" on the
  businesses screen includes them.
- **They are the only rows with `neighborhood_id`**, so the neighbourhood
  link added on 24 September, and the neighbourhood page's own counts, are
  driven entirely by them. When they go, both go quiet until the client
  files real businesses under neighbourhoods.

### Removing them

Identify by the signature, not by name — `created_at < '2026-01-01'` picks
exactly these nineteen and nothing from the import. Take the
`entity_categories` links with them. Count first, delete second.

---

## 2. Blocked — request these now

These unblock whole phases, so they should be chased in parallel with Phase A.

| Needed | Unblocks | Priority |
|---|---|---|
| ~~Supabase **service role key**~~ | Received. Content is loaded; the key should be rotated, since it was shared in chat | Done |
| Google Maps API key + billing enabled | Map provider swap, proximity features | Medium |
| Persona AI API details and credentials | Chat on the home search bar | Medium |
| Apple account access | Signing certificates, release builds | Requested |

With the anon key we can **read** everything but **write** nothing.

### ~~Blocking gap — real estate has no table~~ → now an empty-table gap

`listings` and `real_estate_agents` exist and the whole section reads them.
The gap moved: the tables are **empty**, and so are `offers`, `challenges`
and `reviews`. Counted against the live database on 24 September:

| Table | Rows | What depends on it |
|---|---|---|
| `articles` | 669 | News — fine |
| `businesses` | 220 | Businesses, restaurants, the maps — fine |
| `neighborhoods` | 10 | Filters throughout — fine |
| `events` | 9 | Events tab — thin but real |
| `profiles` | 2 | Us |
| **`listings`** | **0** | Real Estate — a bottom-nav tab, showing its empty state |
| **`offers`** | **0** | Deals — a whole section, empty |
| **`challenges`** | **0** | Steps challenges |
| **`real_estate_agents`** | **0** | Broker directory |
| **`reviews`** | **0** | Every rating on every business |

The screens are right and the empty states are honest. But a demo of Real
Estate or Deals shows nothing, which reads as broken rather than as new.
Either the client supplies the content or a seed is agreed — that is a
decision, not a task, and it is the one worth putting in front of him
first.

### Open questions for the client

- "Manage notifications" — does this mean sending push campaigns from the admin
  area, or users controlling their own notification preferences? Likely the
  former, given it was paired with "access".
- Does the WordPress site stay, or does the new build replace it? If it stays,
  content has two homes and needs a sync story.
- Where does the web build get deployed? `modiin4u.co.il` is taken by WordPress,
  and the Flutter web build renders through CanvasKit, which search engines do
  not read the way they read the current site. Working assumption:
  `app.modiin4u.co.il`, per §1e.
- Is `app.modiin4u.co.il` the admin panel only, or the resident web app too?
  The admin area is gated on `kIsWeb` rather than built separately, so today
  one build serves both.

---

## 3. Phase A — unblocked, in progress

Everything here works with the anon key alone. This is the largest single chunk
and it transforms how the app behaves.

- [x] **A1** News list on live data — featured hero plus the rest, Hebrew dates,
      loading / error / empty states, pull to refresh
- [x] **A2** Article detail on live data — hero, real view count, body,
      working share, related articles
- [x] **A3** Business model, repository and providers; real categories on the
      Businesses screen. Counts stay hidden until `entity_categories` is
      populated (B4)
- [x] **A4** Business list screen at `/businesses/category/:id` and
      `/businesses/all`; the category cards now navigate instead of doing
      nothing
- [x] **A5** Business detail on live data — name, description, rating, address,
      kosher certification, contact actions. Buttons with nothing to open are
      dimmed rather than inert, and the open/closed tag and distance stay hidden
      until there are hours and a device location to work from
- [x] **A5b-1** **Reviews are no longer invented.** The page carried four
      made-up reviews under made-up names — Daniel Cohen, Maya Levi and two
      others — attached to a real, named restaurant, in two separate places,
      beside a summary reading 4.6 with a rating distribution while the line
      under it said "based on 0 reviews". Anyone reading it would have taken
      them for real customers of a real business. Both lists now read the
      `reviews` table and share one widget, the summary is derived from the
      rows rather than written in, and a business with none shows an empty
      state. Verified on the device
- [x] **A5b-2** The join was ambiguous and failed at runtime, showing an error
      where the empty state belonged: `reviews` has two foreign keys into
      `profiles` — the author and whoever replied — so it has to name which
      one it means. The same shape as the `neighborhoods` join on businesses
- [x] **A5b-3** **Opening hours were invented for every business.** The page
      stated Mon-Sat 12:00-9:30 and closed Sunday for all 220 of them — hours
      a resident would act on and turn up to a shut shop. Two faults stacked:
      `Business.hours` existed, the repository already joined `business_hours`
      and `isOpenNow` was built on it, but the screen ignored all of that and
      drew a fixed block; and the table has no rows anyway. It reads the real
      field now, in Hebrew, and the section hides when there are none
- [x] **A5b-4** The Photos tab drew ten coloured squares — a "Business
      Gallery" and "Pictures from our Users", the same ten for every business.
      Replaced with an empty state until `media` has rows
- [x] **A5b-5** Two headings named a business that was not on screen:
      "Reviews for Shipudey Hatikva" and "Have you visited Shipudey Hatikva?"
      appeared on every business page. They use the real name now
- [ ] **A5b** The Menu tab is still hard-coded — there is no menu table in
      the schema at all. Raise it with the client
- [x] **A6** Restaurants comes from the database: the cuisine row is the
      sub-categories of "restaurants", and each section names a category by
      slug rather than carrying its own list. A best-rated row replaces the
      "lunch nearby" one, which needs a device location the app cannot ask
      for yet. Sections with nothing in them are hidden rather than shown
      empty
- [x] **A7** Events list and detail on live data, with Hebrew date badges.
      The RSVP button still only flips local state — saving it needs auth (C3)
- [x] **A8** Home screen — the businesses, events and news rows come from the
      database and their cards now open the matching detail page instead of
      doing nothing. Each row loads independently, so one slow table does not
      hold up the page
- [x] **A7b** "You may also like" on the event page listed four invented
      events — a Community Festival, a Family Fun Day, a Jazz Evening — under
      a real one, each linking to `/event/related_0`, a route that does not
      exist. It lists real events now, minus the one being read, and hides
      when there are none
- [x] **A7c** "What's Included" is gone. It listed live music, food and
      outdoor seating for every event; no column backs it
- [ ] **A8b** The deals row and the apartments row on Home are still
      hard-coded: `offers` has no rows, and there is no property table at all
      (see the blocking gap above)
- [x] **A9** Search runs against the database across businesses, events and
      news, with the filtering done server side rather than over a ten-entry
      list held in the screen
- [x] **A10** Map pins come from the database. The Businesses and Events
      layers are live — pins, their cards and the routes behind them. Parking
      and Real Estate stay empty because neither has a table
- [x] **A10b** The bottom navigation was sitting under the system navigation
      bar on a Redmi running Android 16, clipping the labels. `ShellScaffold`
      now pads by `MediaQuery.padding.bottom`
- [ ] **A11** Inactive controls and the home status bar overlap. What remains
      sits on screens that have no table behind them — professionals,
      community, deals — plus the dead `brand_header.dart`, which nothing
      renders
- [x] **A11h** Four more controls on live screens. The second share button on
      the business page did nothing while the first worked — both now send the
      same thing. "See More" sat under a full, unclipped paragraph; the text
      is clamped to four lines and the control only appears when something is
      actually hidden behind it. "Show all photos" opened nothing and is gone
      until there is a gallery. "View All" on each restaurant section now
      opens that category's full list — verified on the device
- [x] **A11f** The sign-in keyboard no longer covers the button. The
      photograph at the foot of the screen is 200px of decoration and that was
      exactly the room the button needed, so it stands down while someone is
      typing
- [x] **A11g** A third runtime overflow, again only visible in the device log:
      the type badge on the home business card carries the shop's own
      description, which runs longer than the placeholder did. It now takes
      what room is left and ellipsizes
- [x] **A11c** The `מסעדות` shortcut on the home screen opened `/businesses`;
      it opens `/restaurants` now
- [x] **A11d** Two runtime overflows fixed, both found by reading the device
      log rather than by static analysis. The deals row overflowed by two
      pixels; the text block under the image now takes the space left over.
      The restaurants row then overflowed by one, because real descriptions
      are longer than the placeholder strings were — the name and type lines
      are bounded to one line each, with headroom on the row
- [x] **A11e** The share controls on the business page do something
- [x] **A11a** Back button no longer leaves the app. `context.go` throws the
      whole stack away, and it was used for ten destinations that are not
      bottom-navigation tabs — so Home → Events → back landed on the phone's
      launcher. Added `context.goOrPush` in the router, which switches tab for
      the six shell destinations and pushes for everything else, and moved
      those call sites onto it
- [x] **A11b** Back from a tab other than Home now returns to Home instead of
      leaving the app, via a `PopScope` in `ShellScaffold`
- [x] **A13** Photography now renders everywhere. The cards were all drawing a
      gradient with a glyph on it, so even records that carry a photo looked
      empty. `lib/shared/widgets/network_photo.dart` wraps `CachedNetworkImage`
      with a 250ms fade and falls back to that same gradient at the same size,
      so a record with no picture looks deliberate and nothing shifts either
      way. Wired into the home business, event and news rows, the business
      cards, all three restaurant cards, the events list, the event hero, the
      map card and the search results. Coverage in the live data: businesses
      129/220, articles 642/669, events 0/10, categories 0/29 — so events and
      the cuisine tiles show the fallback until B5 fills them
- [x] **A13a** The restaurant card linked to `/business/restaurant_<hashCode>`,
      an id that does not exist; it uses the business id now

- [x] **A12** Loading, error and empty states across the app. The generic
      three-shape shimmer is gone; every screen now has a skeleton built to the
      geometry of the widget it stands in for — the same card widths, image
      sizes, line positions and corner radii — so nothing shifts when the
      content lands. Card chrome stays solid while only its contents shimmer,
      since a shimmering border reads as a glitch. Primitives live in
      `lib/shared/widgets/skeleton.dart`

---

## 4. Phase B — needs the service role key

- [ ] **B1** Close the RLS hole — `businesses` and `articles` currently accept
      writes from the anon key, which ships inside every build
- [x] **B2** The site export is loaded: 200 businesses and 659 articles, plus
      61 taxonomy terms as tags. Rows are keyed on the canonical link, so the
      loader can be run again to update rather than duplicate. Images are still
      served from modiin4u.co.il rather than from storage — see B5
- [ ] **B5a** Checked against the live site before assuming the import lost
      anything: it did not. `modiin4u.co.il` publishes 200 businesses and only
      128 of them carry a featured image, which matches the 129 in our table
      (one more comes from `og_image_url`). The site has no events post type at
      all — its content types are news, business, professionals, apartments and
      real-estate-agents — so the 10 events and 29 categories showing the
      fallback are rows we seeded ourselves and never gave a picture. The
      missing photography has to come from the client, not from a re-import
- [x] **B5a** **The web build cannot show a single business photograph, and
      this is why.** `modiin4u.co.il` sends no `Access-Control-Allow-Origin`
      header, so a browser refuses to load its images into the Flutter web
      app — the directory and the admin panel both come up blank. It only
      shows in a browser: on a phone there is no such rule, which is why
      months of testing on a device never surfaced it. Supabase storage sends
      `*`, so moving the files fixes it. Found by opening the admin panel in
      Chrome for the first time
- [x] **B5b** 908 files moved into the `media` bucket — 129 business covers,
      137 logos, 642 article images — and the records repointed.
      `tool/migrate_images.py` is idempotent: a URL already in storage is
      skipped, and one photograph used by two records is uploaded once and
      shared. Article filenames carry raw Hebrew, which an HTTP request cannot
      send, so the path is percent-encoded first
- [x] **B5c** 96 of the 220 business slugs were unusable — the import turned
      percent-encoded Hebrew into `d7-9e-d7-a2-…`, which the admin list showed
      under each business name. All 96 decoded back to Hebrew, no collisions.
      `tool/fix_slugs.py`, dry run by default
- [ ] **B5** Move the photography into Supabase storage. 129 of the 200
      businesses carry an image URL pointing at the WordPress site, so the app
      depends on that site staying up
- [ ] **B3** Create the first admin user and verify `is_admin()` resolves.
      Needs an email address to own it
- [ ] **B6** Decide what happens to the 20 demo businesses and 10 demo
      articles from the original seed. They sit alongside the real content now
- [x] **B4** `entity_categories` is populated: 210 links, so category counts
      and filters work. The 61 site terms are mapped to the curated categories
      by hand rather than by keyword — a first pass matched substrings and put
      every petrol station under shopping, because "חנות" sits inside
      "תחנות". 44 businesses carry no category; their terms are situational
      ("open during the war", "kosher for Passover") and stay as tags only

---

## 5. Phase C — authentication

### Where sign-up actually stands — 25 September

Read from `/auth/v1/settings`, which is public:

- **`mailer_autoconfirm` is `true`.** No confirmation e-mail is sent at all;
  every sign-up is confirmed the moment it is made. So the dead link below is
  not stopping anyone from registering today — but **nobody's address is
  verified either**, and anyone can register with an e-mail they do not own.
  Turning verification on is the client's call, and the day it goes on, the
  link has to work.
- **Password reset does send mail**, and it uses the same redirect, so that
  flow is the one the redirect URL matters for right now.
- `disable_signup` is false; e-mail is the only provider — no Google or Apple,
  and the app does not offer them either, so nothing is mismatched.

**The redirect.** `AUTH_REDIRECT_URL` is compiled in, defaulting to
`https://app.modiin4u.co.il/auth/callback`. That host does not resolve:
`modiin4u.co.il` points at uPress (185.108.148.183) and `app` has no record at
all. Until the A record exists the deploy is built with
`AUTH_REDIRECT_URL=http://45.93.94.49/auth/callback` so the flow can be tested
against the server directly.

That is a testing arrangement, not a shipping one. The link carries a
one-time token in the URL, and over plain HTTP anyone on the path can read it
and use it. A bare IP in an e-mail also reads as phishing to most filters.
Both go away with the A record, HTTPS, and a rebuild.

**Still to be done in the Supabase dashboard**, which needs an account there:
the redirect must be listed under Authentication → URL Configuration or the
link is refused whatever the build says; and Brevo has to be set as the custom
SMTP server, or reset mail goes through Supabase's own mailer, which is for
testing and rate-limited to a handful an hour.

### The front page led on a grey rectangle — 25 September

Both articles flagged `is_featured` carry no `featured_image`, so the hero —
a full-width picture with the headline across it — drew the brand gradient
with a "picture missing" glyph in the middle of it. It read as broken.

Two changes, neither of which touches the client's data:

- **The hero prefers a featured article that has a picture**, falling back to
  a featured one without, then to any article with a picture. Which article
  is featured is his to set in the admin panel, and the moment he features one
  with an image the slot fills.
- **`NetworkPhoto`'s glyph is now optional**, and the hero passes none. A
  glyph reads as "picture missing", which is right on a thumbnail and wrong
  across a slot the size of the page. Gradient alone looks deliberate.

The rule itself moved into `pickHeroArticle` because the phone's list had
built its own copy of it — the same duplication that let the web and phone
copy drift apart elsewhere.

Note that those two featured articles are seeded rows (§1f), so this is
cosmetic until they go or the client features something of his own.

---

### Feature flags were a switch wired to a list in memory — 25 September

`admin_flags_provider` held both its tabs in Dart lists. A toggle flipped the
copy in the list, the row lit up, and the next reload put it back. The client
could turn the community module off, watch it turn off, and find it on again
the next morning with nothing to explain why.

What the invented rows claimed:

- **Eight flags that do not exist** — DARK_MODE, PUSH_NOTIFICATIONS,
  STEPS_TRACKER among them — while hiding the eight the table does hold:
  AI_SEARCH, COMMUNITY, EVENTS, GAMES, MARKETPLACE, OFFERS, REAL_ESTATE,
  STEPS.
- **Every change credited to "ניתאי לוי"** on dates he never touched
  anything. The create dialog wrote that name into `updated_by`, which is a
  uuid column keyed to `admin_users` — so the insert could only ever have
  failed, had it reached the database at all.
- **Eight remote-config entries**, including an About text and
  `TERMS_URL: https://modiin4u.co.il/terms`. The table has none.

Both notifiers now read and write their tables. `updated_by` is the signed-in
administrator's `admin_users` row, resolved two joins deep to a name for
display and shown as "—" where nobody has edited the flag — which is every
row today. Verified in the browser: eight flags, the real keys, COMMUNITY off
as the table says, counters matching (5 enabled of 8), and Remote Config
reading "0 הגדרות · אין הגדרות".

**A flag still does nothing.** Nothing outside this panel reads
`feature_flags`, so switching one off records the decision and changes
nothing users see. The panel now says that in a note above the list rather
than implying otherwise. Wiring the app to honour flags is a separate piece
of work and wants the client's go-ahead, since it decides how modules get
turned on and off after launch.

---

### The web screens carry their own copy, and it drifts — 25 September

The auth flow was walked end to end against the live server and checked
against the Figma frames. The flow itself matches: one form with e-mail,
password and confirm password, then a confirmation link. Figma has no
"e-mail first, password after" step and no code screen, so neither does this.

What did not match was the words, and always in the same way. Every `web_*`
screen writes its copy inline through `_t(en, he)` rather than reading the ARB
files the phone reads. So each one is a second copy of the same strings, and
a second copy drifts:

| | Figma and the phone | the web screen said |
|---|---|---|
| account type | Regular User — For residents and community members. | Resident — I live in Modiin. |
| phone | Enter your phone number | Enter your phone |
| neighbourhood | Select your neighborhood | Select a neighborhood |
| date of birth | Select your date of birth | Select a date |
| sign-in title | Hi, welcome back! 👋 | Welcome Back |
| sign-in subtitle | Hello again, you've been missed! | Sign in to save places, follow the city… |
| password hint | Please enter password | Enter your password |
| | Remember Me · Forgot Password? | Remember me · Forgot password? |

Two went the other way — the change-password labels are Title Case in Figma
and on the web, and were sentence case in the ARB, so the phone was the one
that had drifted. Both sides are now on Figma's wording.

**This will keep happening** while the web screens hold their own strings.
Moving them onto the ARB files is the fix, and it is not small: 1,204 `_t()`
calls across 42 screens, 40 of which have a phone twin. Doing it blind would
change wording by accident, which is the thing being fixed.

So the drift was hunted instead of the duplication. `tool/copy_drift.py`
takes the English half of every `_t()` on a web screen, the ARB values behind
every `l.something` its phone twin uses, and reports pairs that are close but
not equal. It found **36**. Each was settled against the Figma frames, which
are the authority, and where Figma is silent the web was moved onto the ARB
value, since that is where both sides are meant to end up.

Figma disagreed with the phone more often than with the web:

| | Figma | the phone said |
|---|---|---|
| favourites | `Favorites` | Favou**r**ites |
| listings | `For Sale` · `For Rent` | For sale · For rent |
| a field label | `Confirm Password` | Confirm password |
| the buttons | `Sign In` · `Sign Up` | Sign in · Sign up |

and once with the web: the home search hint is `What are you looking for
today?`, which the web had shortened.

### A button that said nothing, and the expired link it caused — 28 September

The sign-in page reported everything through a `SnackBar`, and on this page a
SnackBar never appeared. So:

- **A wrong password failed in silence.** Nothing on screen at all.
- **"Forgot Password?" looked like pressing nothing.** With the field empty
  it silently refused; with an address in it the mail went out with no sign
  that it had.

The second one caused a worse thing downstream. Supabase invalidates a reset
token the moment a newer one is issued, so pressing a button that appears not
to work — several times, as anybody would — quietly kills each link in turn.
Opening any but the last then lands on
`/auth/callback?error=access_denied&error_code=otp_expired`.

And that screen was a dead end: the action button was drawn `if (!kIsWeb)`, on
the reasoning that a browser has nowhere to send anybody. But a browser is
exactly where a dead link lands. "The link has expired" with no way to ask for
another is the worst version of that page. It has the button now, everywhere.

Fixed:

- Messages are drawn **inside the card** instead of thrown at a messenger
  that was not listening.
- "Forgot Password?" opens a window of its own with its own address field.
  Borrowing the sign-in field was wrong twice over: somebody resetting a
  password usually has not typed anything, and somebody who mistyped their
  address would have sent the mail to the mistake. On send it names the
  address back and says the link is **good for one use** — which is the
  sentence that would have prevented the whole thing.

**That was not the whole story, and the rest was worse.** After the button
was fixed the links still arrived dead. Timing was tested and ruled out — an
untouched link still worked after three minutes.

What was spending them was **the mail provider's link scanner**. The templates
used `{{ .ConfirmationURL }}`, which points straight at Supabase's
`/auth/v1/verify` — and that endpoint spends the one-time token on any request
at all. Gmail, Outlook and most security filters fetch every link in an
incoming message to check it is safe. The scanner used the token; the person
clicking a minute later found it gone. Every reset, for everybody on Gmail,
which is the client.

The fix is the one Supabase built `{{ .TokenHash }}` for. The mail now links
to a page in the app, `/auth/confirm?token_hash=…&type=recovery`, and nothing
is spent until that page's code calls `verifyOTP` in a real browser. A scanner
fetches the page and does not run it.

Tested the way it fails: fetched the new link twice as a scanner would, then
opened it in a browser — reset went through, new password signs in, old one
refused. Opening it a third time, once genuinely spent, shows a page that says
so and offers a new link.

**Live mail is not fixed until the new templates are pasted into Supabase.**
The app side is deployed; the templates in `supabase/email_templates/` carry
the new link and have to replace what is in the dashboard.

---

### The auth pages wore the whole site — 28 September

Sign-in, sign-up and "choose a new password" each carried the full navbar —
seven links, three category menus and a Contact Us button — above one card
asking for an e-mail address. On the way to the control centre it read as the
wrong screen: somebody who asked for the admin panel was handed what looked
like the front page of the public site. `WebAuthHeader` replaces it: the logo,
which leads back to the site, and the language toggle. The nine screens a
signed-in resident browses — profile, settings, favourites and the rest —
keep the navbar, because there it belongs.

**And a category page could not say its own name.** `/businesses/category/:id`
took its heading from a `?title=` on the URL and fell back to the word
"עסקים", so every category read "Businesses" — and a link shared without the
query string lost the name altogether. The name is on the row; the page reads
it by id now.

---

### The website opened on a sign-in wall, and the menus were arrows — 28 September

Three things, from one screenshot.

**The site opened on onboarding.** `initialLocation` was `/splash`, and
go_router treats an incoming location of `/` as no location at all and falls
back to it — so somebody typing the address got a 2.2-second splash and then
a sign-in screen instead of the city's website. A phone should open that way;
a website must not. `kIsWeb ? '/' : '/splash'`. Onboarding stays reachable at
`/onboarding`.

**The navbar chevrons were decoration.** "Professionals", "Modiin News" and
"Businesses" each drew a `keyboard_arrow_down` and had nothing behind it —
the whole item just navigated. The design has the menu: a frame named "News
Menu" listing Municipality Updates, Urban, Business, Real Estate, Sports and
Fitness, People, Culinary, Attractions and Trips.

Which led to the real find. **The article import carried the articles and
left their filing behind.** `entity_categories` held business links only, not
one of the 669 articles was in a category, and that is why the news page's
category headings had been removed as unbacked. But the categories were never
missing — they are on the client's site in a taxonomy called `new`, and they
are exactly the nine the Figma menu shows. `tool/import_article_categories.py`
brings them over: 6 categories created (three matched rows already there),
**718 links written**, and it has an `--undo`.

Two things that would have gone wrong quietly, both caught by the dry run:

- Matching on the name alone would have made a second נדל״ן, because the site
  writes it with a gershayim and the database with an ASCII quote — the same
  spelling split fixed in the app's own strings three days ago. It normalises
  both before comparing.
- `עירוני` slugs to `municipal`, which was already taken by the older
  `עירייה`. Slugs are unique across the whole table, so the insert would have
  failed. It checks and suffixes.

Five of the older article categories — חינוך, תרבות, ביטחון, ספורט, עירייה —
hold no articles at all; they look like an early guess at the taxonomy. Rather
than delete somebody's rows, **the menu lists only categories with something
in them**, which is the honest rule anyway.

**PostgREST cannot join a polymorphic link table.** The obvious filter —
`articles?select=*,entity_categories!inner(...)` — answers PGRST200: there is
no foreign key from `entity_categories` to `articles`, because `entity_id`
holds an article, a business or an event depending on `entity_type`. So the
ids are fetched on their own and matched against the articles the page has
already loaded.

**The first menu I built was wrong**, and the live site showed it plainly:
each link owned its own menu, so running the pointer along the bar opened all
three and left them stacked on top of one another. It also drew a count beside
every name and an "All" row above them, neither of which the site being
replaced has.

Rebuilt against that site. The bar owns one panel and one open item, so there
can only ever be one. It is drawn through an `OverlayPortal`, because the bar
is the first child of the page's Column and anything it paints itself is
painted over by the content below — the panel came out sliced off at the bar's
edge. Leaving closes it after 120ms, which is long enough to move down into
the panel without it vanishing. Names only.

Verified on the live site, in both languages: sweeping across the bar leaves
one menu open, moving into it keeps it open, choosing a category narrows the
page, and moving away closes it.

### The client's first look — 28 September

Nitai went through the live site and sent six points, plus a decision: **login
and apartment creation belong to the app**. The website is for reading; the
admin panel keeps its sign-in there.

**The website now has no resident accounts.** The app-only routes — sign-up,
profile, favourites, settings, notifications, my apartments, add apartment,
new listing, onboarding — redirect to `/` on web. `/login`, `/reset-password`
and `/auth/*` stay, because that is how an admin gets into `/admin`. Everything
that could only have said "sign in first" is gone from the web build: the
hearts on every card, RSVP and Save on an event, "Sell a Property" on real
estate, and the bell and avatar that sat on top of the home header.

**"The side menu opens a login."** On a phone-width browser, ☰ pushed
`/profile`, which for a stranger is the sign-in screen. On web it now slides in
the site's own sections — the same list as the desktop bar — and Contact.

**"Businesses on the home page aren't near me."** They were never meant to be:
the row was the table in whatever order it came back, under a heading that
implied more. It now sorts by distance when the phone has already allowed
location, and the heading says which it is — קרוב אליך when sorted, עסקים
במודיעין when not. A chip asks for the permission; nothing asks on load.

The website cannot do this yet, and no code will change that: a browser only
gives out a position on a secure page, and `http://45.93.94.49` is not one. The
chip is not drawn there. It comes with the domain and its certificate. The
unsorted fallback is verified on the live site; **the sorted order has not yet
been seen on a phone.**

**"Where are the events from?"** Nowhere real. The client's WordPress has no
events post type; all ten events in the database come from `seed_remote.sql`
(nine published and one pending — 1f counted the published nine), and every
one is in the past. The home page's "Upcoming Events"
fell back to showing past events when there were no upcoming ones — so it was
showing samples, under a heading that was false. It now shows upcoming events
only, and the section is not drawn when there are none.

**"The latest articles are from 2024."** All 669 imported articles carry the
same `created_at` — the day of the import — and the list sorted on it, so
"latest" was whatever order Postgres returned. It sorts on `published_at` now,
newest first, with `created_at` only to break ties.

**"The business page doesn't pull About Us, images or the logo."** Three
separate faults, and all three were real:

- *Images.* The client's site keeps each business's gallery in a JetEngine
  field (`photos-gallery`) that the business import never read. Nothing in the
  app asked for gallery rows either — the Photos tab showed the cover and
  nothing else. `tool/import_business_galleries.py` matches all 108 businesses
  by their permalink slug and brings over **513 photos** into `entity_media`
  (role `gallery`). Four were HEIC, which the bucket refused; they are
  converted to JPEG with `sips` first. It has an `--undo`. The tab is a grid
  now, and a tap opens a full-screen viewer.
- *About.* Two faults stacked. The business import cut `full_description` at
  400 characters, and the model never read that column anyway —
  `description` is `short_description ?? full_description`, so the About
  section printed the one-line summary ("עיצוב פנים"). The model has an
  `about` field now, and `tool/restore_business_about.py` put back the full
  text from the site's WordPress export for **63 businesses**, paragraphs kept.
  It only replaces a row that is still exactly the truncated first 400
  characters, so nothing edited since is touched. Nineteen were missed on the
  first pass because the export percent-encodes Hebrew slugs.
- *Logo.* `logo_url` was loaded and never drawn. It sits in a white circle on
  the cover (phone) and beside the name (desktop), with the shop icon when
  there is none.

Also on that page: the "ביקרתם?" card and the "write a review" prompt are gone
from the web build. The card's 👍 and 👎 are plain icons with nothing behind
them — **still true in the app**, and still to be wired or removed there.

Verified on the live site at 390 and 1600 wide: הדס וייצמן shows its logo,
its full About (1,129 characters, "הצג עוד" opens all of it), and its gallery
opens in the viewer.

**"The hero's palm tree icon isn't showing."** ~~Not found~~ — **found, and I
was wrong.** I looked at the hero's frames and the logo and missed five loose
image layers on the Homepage frame itself: `01 1` (the palms), `image 23`
(the torch), `image 24` (reeds on water), `image 25` (the stadium) and `02 1`
(a cloud), each at 50%. The city's skyline in line drawing along the foot of
the hero. They are in now; see the next section.

### The web, rebuilt against the Figma file — 28 September

The client: "the web is way different than figma … icons are different,
screens and everything." He was right. Pulled every web frame through the
Figma MCP and compared each against the live site at 1920.

**What was wrong, page by page, and what it is now.**

- *Navbar.* The home page had a navbar of its own — seven short labels in a
  different order, no menus — and every other page had a third arrangement.
  The design has one bar ("Header/07") in two forms: 1600 pill floating over
  the home hero, 1920 bar with a hairline elsewhere. Logo right, Businesses in
  Modiin beside it, Contact Us far left, in both languages. One widget draws
  both now, with the design's chevron SVG.
- *Menus.* News is the design's "News Menu" card (264 wide, 16 in, 20
  between names). Businesses and Professionals are shaped after the client's
  WordPress mega menu, which the design does not draw: three (two) columns of
  names in a wide card centred on the page, and photographs fading beside them
  — which on the client's site are paid placements. Here they come from
  campaigns booked for `MENU_BUSINESSES` / `MENU_PROFESSIONALS`, and the
  column is not there until one is. Professionals lists the businesses filed
  under Services (the client's `professionals` post type — 6 posts — was never
  imported). All three read right to left: the names are Hebrew.
- *Home.* Hero line art (above), the design's 14px pill icons, search and
  sparkle SVGs, 32px category icons, Avenir-style headings (Nunito — the
  design's Avenir Next Rounded is licensed and not bundled), news cards at
  286×181 and 207×131, the map card at 518 with the design's switch and
  layer icons, business cards at 404 with the category pill, the kosher pill
  and the round café/restaurant badge on the photo's edge, a third row faded
  under an outlined "View all", the "Join the community" banner, professional
  cards at 302. Businesses with a photograph come first.
- *Footer.* The design's icons (phone, e-mail and WhatsApp circles, social
  rings), white 120×40 store badges, "Read more", fixed column positions. The
  links were plain Text — fourteen of them, none clickable; all lead
  somewhere now. Social buttons are the client's real Facebook, Instagram and
  TikTok (from his site); YouTube and LinkedIn, which he does not have, are
  not drawn.
- *Business page.* It drew the phone layout's pieces on a wide screen. It is
  the design's "Restaurant Detail" now (`web_business_detail_screen.dart`):
  the cover full width with the name on a dark half, the logo in a 140
  circle, category · kosher, open now / closes / "See all hours", Show all
  photos, About with the full text, Highlights from the row's true flags
  (kosher, delivery, parking…), the gallery carousel, reviews with the
  average, the bars and "Load more", Location & Hours with a map and the week,
  More Info (website, phone), and five more businesses from the same
  neighbourhood or category. `/restaurant/:id` — a page built around one
  invented grill restaurant whatever id it was given — now opens the real
  business, and both of its files are deleted.
- *Restaurants.* The hero is the design's photograph with the blue sky wash,
  the white quick-pick chips (three of the design's five have a category —
  Bars and Takeaway do not), the dotted band behind it. Category tiles show a
  photograph from a place in that category (no category has an image set).
  Section headers use the design's round icons; each "View all" opens its
  category. The card is the design's: no heart, badges, 404/348 heights.
- *News.* Front page is the design's: the lead and two beside it, badges
  ("Now in Modiin" for featured, the article's own category in turquoise),
  then a section per category — its six newest — each heading leading to that
  category. A category's own page keeps the paged grid.
- *Events, Real Estate.* The design's hero photographs (concert crowd; the
  city from above) in the dotted band; the design's six property-type icons.
- *Deals.* Promotion row from `DEALS_TOP` bookings.

**Also:** the language switch lasted one page — every screen started at
English. It is held in one place now and survives a reload. The theme's grey
input fill showed through every hero search field; turned off there.

**Deliberately not copied from the design,** because it has no source or
belongs to the app: view counts, "AI Picks", favourites hearts, the traffic
alert, TikTok LIVE strip, "Have you visited?", Upload, Write a Review, Save,
"Lunch Nearby" addresses, invented reviews and hours.

**Needs a step I could not take: migration `00028_public_banners.sql`.**
Writes `active_banners(code)` (a security-definer read of running campaigns —
`campaigns` itself stays admin-only because a row carries clicks, salesperson
and agreement) and five new slots. Until it runs, every banner slot simply
draws nothing; the one console 404 on each page is that call. The auto-mode
guard stopped me applying it; `python3 tool/run_migrations.py --apply 00028`.

Verified on the live site at 1920: home, restaurants, news, events, deals,
real estate and a business page, all three menus, the language persisting
across a reload.

**"The UI is cut off on the right."** Two things, one of them mine.

- The screenshots were of the Chrome window Playwright drives. I had set its
  page to 1920 (and later 1440) for testing, and that setting does not follow
  the window, so a 1600 window showed a 1920 page with the right side cut, and
  later a 1440 page with grey beside it. In an ordinary browser the site
  follows the window — checked fresh at 1600 and 1440, and after a resize.
- But the complaint underneath was right: below 1648 the side gap fell
  straight from 160 to 24, so on a laptop the navbar, cards and footer ran
  nearly to the edge. And each page had its own copy of the column — the news
  and article pages' copy sat 24 inside the navbar on every width. One rule
  now, `webGutter()` in web_chrome.dart: the design's 160 at 1920, never below
  ~4.5% of the window (65 at 1440, 58 at 1280). Navbar, footer, `WebSection`
  and all ten private wrappers use it, so everything lines up. The nav links
  shrink slightly to fit a narrow window instead of scrolling out of sight,
  and the business page keeps two columns down to 1000 wide.

**"The palm tree loads slowly — are these local assets?"** They are — our own
files in `assets/web`, served from our server, never Figma links. But
Flutter web fetches an asset the first time a widget draws it, so the page
appeared bare and the pictures arrived one by one. Now
`precacheWebAssets()` (lib/shared/web_asset_precache.dart) starts fetching
every web picture and icon when the app starts, alongside the Supabase
connection, and the first page waits for the home set (up to 3s) so it opens
whole. Files were also far heavier than they need be: the hero line art went
from 344 KB to 50 KB (256-colour PNG; the worst pixel differs by 12/255 once
drawn at half strength on the blue), the dot grid 410 → 14 KB, the community
banner 366 → 58 KB (JPEG). nginx already caches them for a week.

The first version waited on all 111 web assets before the first frame; they
queued behind each other and on a slow line cost three seconds. It waits now
for the ~20 files the home page's first screen shows (70 KB), at most 1.5s,
and fetches the rest after.

**The fonts were the bigger cost, and were never compressed.** Flutter
downloads every font in the manifest before it draws anything — 3.5 MB of
Inter, Rubik, Nunito and Iconsax. Ubuntu's mime.types has no `.ttf`, so nginx
sent them as `application/octet-stream`, which `gzip_types` does not list.
`font/ttf` and `font/otf` are named in the site config now, and gzipped: 1.6
MB. Applied to the server (old config backed up in /root), `nginx -t` clean,
other types unchanged. Worth doing next: subset Inter and Rubik to the scripts
the site uses, and find out why Iconsax's tree-shaking keeps 554 of 557 KB.

**"Photos take a long time on Restaurants and Real Estate."** Mostly not the
local files — the directory's. Business photos are stored as uploaded:
median 270 KB, the largest a 4.3 MB PNG, and the restaurants page alone asked
for 6.9 MB of them. Storage can resize on the way out (the project's plan has
image transformations), so `sizedPhotoUrl()` in network_photo.dart asks for
the width a photo is drawn at — rounded up to a few steps, doubled for sharp
screens — and the browser gets WebP. `NetworkPhoto` measures its own box; the
direct `Image.network` calls pass their size. Anything not a stored
JPEG/PNG/WebP is left alone, and a failed resize falls back to the original.
Measured on the live restaurants page: the same 23 photos, 6.9 MB → 1.9 MB.
**Cost to raise with the client:** Supabase bills transformations per origin
image — 100 a month on Pro, then $5 per 1,000 — so a few dollars a month at
this size. The alternative is a one-time pass that stores resized copies,
with no running cost; not done, it writes to storage and the database.

**The first resize stretched them.** Given only a width, storage keeps the
original height and crops to a strip — a 2560 × 1708 photo came back
800 × 1708, and the card enlarged the strip to fill itself. It asks for
`width=W&height=2500&resize=contain` now: aspect kept, and smaller again
(31–68 KB for those same photos). Checked on the live businesses page.

**Heroes still came up blank on the way back from Events.** Flutter's image
cache holds 100 MB and drops the least recently used; the businesses and
restaurants pages fill it with directory photos, which pushed out the heroes
preloaded at start. The preload now keeps the site's own photographs live
(about 18 MB), which the cache never drops, and `WebHeroPhoto` shows the
photograph's average colour and fades it in if one is not there yet. Checked
live: after filling the cache on the businesses page, Events → Restaurants and
→ Real Estate each show the photograph 150 ms after the click. A failed
preload can no longer surface as an error; it is named in the console and
skipped.

The local hero photographs are WebP now, encoded from the design's lossless
originals (Restaurants and Real Estate 350 → 236 KB), and the page a visitor
lands on preloads its own photograph first. The dotted field was one 4096 ×
1505 image — 24 MB decoded; it repeats every 199 px, so it is drawn from
that tile (5 KB) at the same scale and strength.

**Pages slid in from the side in the browser.** 26 routes used a hand-made
slide, and the rest took Flutter's platform default — which in a browser on a
Mac is the iPhone's slide. A website swaps pages in place. On the web every
page now fades in over 150ms (`appPageTransitions` in app_theme.dart, and
`_slideTransition` in the router); the phone keeps its slide. Checked on the
live site: 60ms after a click the new page is in place with no sideways
movement. Not yet looked at: widths below 1250, and the inner pages
not listed here (listing detail, neighbourhood, article, event detail, map,
municipal) — those were not in this pass.

### The phone's real-estate map, and a filter the design never drew — 29 September

`/realestate-map` on a phone now follows "Real Estate in Modiin Map View" and
its tapped-pin card "Map Card Overlay 2": the design's teardrop pins (the same
drawing as the map page's business pin), a photo card with the kind, the
price, the address and the figures two to a row. The card is headed by the
title when a listing has no price. The chosen pin is lifted 1.2×, as the
website lifts a hovered one, because the frame draws every pin alike.

The frame's search bar ends in a filter icon, and there is no filter screen in
Figma. It opens a bottom sheet (`widgets/m_listing_filter_sheet.dart`) made of
pieces the design does have — the Bars sheet's frame, the Add Apartment
form's cards, toggles, dropdowns and chips, the listing page's outlined pill.
It offers exactly what `ListingFilter` can ask the database: sale / rent /
all, property type, neighbourhood (from `neighborhoods`), a price range, and
at least N rooms. The price range shows only once sale or rent is chosen,
because the query has no one column that holds both a sale price and a rent.
The choices are a draft until "Show results"; the icon carries the Bars
page's turquoise dot while any filter is set. `copyWith` gained
`clearNeighborhoodId`, `clearMinPrice`, `clearMaxPrice` and `clearMinRooms`
so a field can go back to "any".

### The panel, section by section, and who may write what — 29–30 September

The handover's first priority: the sections the audit found broken. Every
one of the 28 was then opened as a temporary admin and loads with no page
error.

**Everywhere.** `whenData(...).value` in the toolbars rethrew a failed load
and greyed the whole section; it is `valueOrNull` now, and a failed load
shows `AdminLoadError` — the database's message and a retry. Row actions are
awaited through `runAdminAction` and a failure is a red SnackBar. A write
that row level security refuses updated nothing and said nothing; the table
notifier's `updateRow` now asks for the ids back and throws
`AdminWriteRefused` when none come. A load overtaken by a newer one (a search
typed on) drops its answer instead of painting the older result over the
newer. Menus that offered two items doing the same thing have one; the
sidebar headings moved when חניונים was inserted and are back over their
groups. Agents and challenges could be deleted outright — the client's rule
is that removal can be undone — so they only deactivate.

**Moderation, audit, trash (00031).** Comments and reports had policies that
checked only the author, so an admin's update was refused; they have admin
update policies, and their screens read the real columns and statuses. The
audit log was empty because nothing wrote it: `AdminTableNotifier` records
every create, update, status change and hide through `recordAdminAction`
(table, row, changed field names, before/after only for status-type
columns), and a trigger stamps the acting admin. The trash was a table
nothing wrote to, promising deletion after 30 days; it now lists what each
table holds as removed (archived, closed, cancelled, expired, hidden,
inactive) and Restore puts a row back to the status the log recorded before
its removal.

**Drafts were public.** `home_blocks_read_all USING (true)` from 00014 let
anyone read unpublished home blocks; 00031 drops it. Re-running 00014 on its
own would bring it back — run migrations in order.

**Media and businesses (00034).** The media library read `filename` and
`file_size` for `file_name` and `size_bytes`, uploaded nothing and stopped at
500 of 516. It pages through all of them with thumbnails, uploads for real,
and before removing a file asks `media_usage()` — an admin-only function that
finds the file's address in every column of every table, since it is copied
into about fifteen — and refuses while anything uses it. The `media` table
has no hidden flag, so an unused file's removal is permanent; a reversible
hide needs a column and is the client's call. The shared image field removes
a replaced or abandoned upload once its form has closed and only if nothing
uses it. A business's menu is saved by difference, keeping its rows' ids;
closing sets `closed_at` and reopening clears it.

**Team, agreements, revenue, push, flags, tags (00035).** All on their real
columns. Team roles come from `admin_roles`; you cannot deactivate yourself
or remove the last active super admin. Revenue can be entered in the panel,
since nothing else writes it, and the analytics total leaves out cancelled
and refunded charges. Push never marks a campaign sent — there is no
Firebase set-up — and says so; 00035 adds `cancelled` to `push_status` so
cancelling is a status. Flags and tags say plainly that nothing reads them
yet. Deleting a tag stays permanent (the table has no hidden flag) behind a
confirmation that names it and its use count.

**Who may write what (00032, 00033).** Residents' policies limited which row
they wrote, not which columns: one could clear their own ban, set their own
points, post a comment already approved, approve their own review or
listing, mark their own offer claim redeemed, write any step count. Guard
triggers now reset or refuse those columns for a resident (admins, the
service role and SECURITY DEFINER functions pass): profiles' ban, points,
level and verification; comments' and reports' status; reviews' status and
reply; listings may only be `draft` or `pending` from a resident, with the
featured and published fields frozen; businesses' status, verification and
counters; offer claims' redemption; challenge progress and game scores.
`daily_steps` is held to 0–100,000. The audit log is insert and read only.
Tested on the live project with a throwaway resident: 74 checks, the
throwaway and its rows deleted after.

`tool/run_migrations.py --api` applies a migration through the management
API, for a machine without `psql`.

### The phone's city map, a Parkings layer, and the events map — 29 September

**The city map** (`/map`, "Map" 521:4754) had three layer chips where the
frame has four, locate and zoom buttons the frame does not have, and round
pins. It now has the frame's search pill, the four checkbox chips in its
order — Businesses, Events, Parkings, Real Estate, all on — the frame's
teardrop pins and its card, laid out per layer after "Map Card Overlay"
(property), the restaurant card (business) and "Map Card Overlay 3 Event".
The pins are the SVGs the website's map already draws, turned into marker
bitmaps with the shadow painted by hand, since flutter_svg drops SVG filters.
The colours follow the frame, which the website already did: blue
businesses, purple events, turquoise parking, green property. The phone had
drawn businesses turquoise and property blue from `mapLayers`, which would
have made a business and a car park look alike. The property card's figures
were English strings ("7 Rooms") that read back to front in Hebrew; the pin
now carries the numbers and the card words them.

**Parking** is the client's point 4: every lot in the city with its
location, managed by him. Migration **00030** adds `parking_lots` — a name
(Hebrew, optional English), address, coordinates, a free-text note (hours,
price, residents' permit), a photo, `is_active`, sort order. Public reads
see only shown lots; writes are admin-only. No capacity or live occupancy:
there is no feed for either. The panel has a new section, חניונים, after
נדל״ן: list, search, shown/hidden filter, and an editor whose single
coordinates field takes what Google Maps copies on a right-click. Hiding a
lot takes it off the map and keeps the row. A lot's card on the map has its
name, address and note, and a Navigate button that opens Waze, as the
business page does — a lot has no page of its own.

The layer is the phone's only. `parkingLayer` is kept out of `mapLayers`,
which the website's map and home page list as toggles; their frames have
Parkings too, but that is its own piece of work. If the table is missing or
refuses the read, the layer is empty and the other three still load.

**Not yet applied:** 00030 needs `tool/run_migrations.py --apply 00030`,
which needs `.env.local`. Until then the layer is empty and the panel
section says the table cannot be read.

**The events map** (`/events-map`, 604:5832 and its card 604:6148): the
frame's teardrop pins, search pill, List View pill and card, 220 px as
drawn. Category from the event's primary category, the interested count from
RSVPs and only above zero, price or "free". The frame's filter icon is left
out — there is nothing on this screen for it to open.

### Every web page against its frame, with sample content — 28 September

"Put lots of sample data in the DB for every section, and match every screen
to Figma — icons, titles, pixel by pixel." The database is ours alone until
launch, so sample rows are fine as long as they come out again in one step.

Done as seven agents working side by side, one per group of screens, each
building to its own folder and checking its pages against the Figma frame at
1920, 1440 and in Hebrew: home; restaurants; news and article; events (list,
category, detail); deals, business page and business lists; real estate
(landing, sale/rent search, map); listing and neighbourhood detail. A data
agent filled the database meanwhile. Then one build of the whole, deployed,
and every page captured on the live server beside its frame.

**The sample content.** `tool/seed_sample_content.py` (`--apply`, `--verify`,
`--undo`, `--undo --dry-run`) writes what the frames picture: 16 upcoming
events, 12 offers, 22 sale and rent listings with their agents, reviews by six
sample residents, the banner campaigns, four neighbourhoods with photographs
and Moriah's text and gallery. 71 photographs in storage. Every row and file
it writes is listed in `tool/sample_content_registry.json`, and every value it
changed on an existing row is kept there with the old value. The sample
residents are auth users at `.test` addresses with no password: nobody can
sign in as one. The source photographs are in `tool/sample_content/images/`
(5 MB), kept out of git. **Before launch: `python3 tool/seed_sample_content.py
--undo`.**

**Real content, not sample, found on the way:**
- *Article bodies.* 659 articles were showing their excerpt as the whole
  text. `tool/restore_article_bodies.py` put back the HTML WordPress actually
  served (paragraphs rebuilt as WordPress does, block-editor comments removed
  — the renderer would print them), matched by slug or old address with the
  title required to agree, and only where the body still equalled the
  excerpt. Its 334 inline photographs are re-hosted in our storage, none left
  pointing at the old site. Has its own `--undo`.
- *Professionals.* The client's six WordPress professionals were never
  imported, so "Find a Professional" listed a bank and a laundry.
  `tool/import_professionals.py` added five as businesses (sk nails already
  existed) and seven trades under Services with the old site's names, which
  are the home page's pills. Phone, photo and text come from the site's
  export; no street address exists for any of them, so it reads "מודיעין".
  Own `--undo`.

**Changes shared by every page:**
- *Text measured as designed.* Material 3 gives body text a 1.43 line and
  0.25 letter spacing; the design uses the font's own. On the web the theme
  now keeps size, weight and colour and drops both, so text is as wide and as
  tall as drawn.
- *The address bar follows the page.* Screens open one another with `push`,
  which go_router keeps out of the URL: a visitor on a deal saw `/deals`, and
  a refresh or a shared link took them back to the list.
  `GoRouter.optionURLReflectsImperativeAPIs` in main.dart.
- *One promotion carousel.* `WebBannerRow` is the design's now — corners of
  12, round arrows on the edges from three banners on — and Restaurants and
  Deals use it instead of two private copies.

**What the pages still cannot show, because the database has no field for
it** — to put to the client, not to invent: English names for categories and
neighbourhoods (English pages show the Hebrew); view counts on businesses;
opening hours (`business_hours` is empty for every business); a bedrooms
count on listings; parks and schools per neighbourhood; the offer's discount
and a brand's rewards (the badge is read out of the offer's title); attendees
of an event, which are private; users' photos of a business. Accounts are
app-only, so Save, RSVP, Write a Review, Upload and comments stay off the web.

**Open decisions:** the language button in the navbar is not in the design
(the site needs it); "Powered by PersonaAI" under the footer is not in the
design either and predates this work; ten businesses (bank, money changers,
laundry) still sit under Services and so appear under "All" among the
professionals.

Verified on the live server: sixteen pages at 1920 beside their frames, with
no console error on any; Hebrew and 1440 on home, deals and a listing.
`flutter analyze` 95, down from 99, none in the files touched.

### Every button, "near me", https, Google's map, and an admin that saves — 28 September

"The functionality buttons should work", "the near by as the client said",
Google Maps as he chose on 22 September, and "is the admin working, up to
date?" Two audits first (every control on the website; the admin against
everything the website now shows), then the fixes.

**Buttons.**
- *Language.* 41 pages copied `webIsHebrew` when they opened and flipped their
  own copy, so the page underneath — the one Back returns to — stayed in the
  old language. `WebLanguageState` (web_chrome.dart) makes each page follow
  the shared value and redraw when it changes.
- *Contact / Call Now* went straight to `tel:`, which on a computer does
  nothing visible. `showWebContactMenu` (web_contact_menu.dart) shows the
  number, Copy, Call, and WhatsApp where the place has one; the business page
  shows its WhatsApp number, which five businesses had and nobody saw.
- *Share.* Events copied the address (and threw on http, where the browser
  has no clipboard); the article's opened an e-mail, which is what
  `share_plus` falls back to without https. `showWebShareMenu`
  (web_share_menu.dart): WhatsApp, Facebook, X, e-mail, Copy link — plain
  links, so they work on any page; Copy shows the link when the clipboard is
  refused. Both menus open in the app's RTL overlay, so every row is given the
  page's direction.
- *Professionals* led to the general directory everywhere. It is
  `/businesses/category/services` now; the category page and its name read a
  slug as well as an id, and the heading says Professionals. The menu's list
  loads with the navbar, in two requests instead of three.
- *A business by slug.* ~140 article links name a business the old site's
  way (`/business/<slug>/`, often on modiin4u.co.il). The article opens those
  here, and the business page reads a slug; a business that is not there gets
  a page with the navbar and "Back to Businesses" instead of "check your
  internet" and a retry that could never work.
- Smaller: sub-cuisine restaurants were missing from "View all restaurants";
  "View all properties" dropped the type; the map card had no ×; footer Coffee
  Shops / Bars opened the unfiltered page; "Back to Settings" (no such page on
  the web) is "Back"; Community's chips filtered nothing and are gone until
  there is a feed.
- Still open: About Us and Accessibility Statement open the help page — the
  client has to supply both texts (an accessibility statement is a legal
  requirement in Israel); banners with no link do nothing (data);
  /realestate-map, /events-map and /municipal have no link on the desktop
  site.

**Near me.** The client's first point ("businesses not near my location")
had come back: the rebuilt home page's row no longer used the distance sort.
With a location it is "Near You", nearest first (those with a photograph
ahead); without one, "Recommended for You" and a "Show what's near me" button.
A browser gives a location only to a secure page, so on http the button is
not drawn.

**https.** The server now also serves the site at
`https://45-93-94-49.sslip.io` (a name that resolves to the server's own
address), certificate from Let's Encrypt by webroot, renewing itself;
http://45.93.94.49 is unchanged. Checked in a browser there: secure context,
the location given, "Near You" drawn. nginx is split into a shared snippet
and one file per address (deploy/nginx/, identical to the server);
`certbot --nginx` must not be used — it would move the bare IP's port 80.
**The domain is one DNS record away:** `app` A → 45.93.94.49 at uPress (the
client's panel; we have no access), then `tool/enable_domain.sh`. The Supabase
redirect list has both https callbacks. One build carries one
AUTH_REDIRECT_URL, and sign-up's e-mail link completes sign-in only on the
address it started from (PKCE).

**Google's map on the website.** `WebMapTiles` / `WebMapCredit`
(web_map_tiles.dart): the ten web maps keep their renderer — the pins, the
hover that lights a row and its pin, the cards over the map — and take
Google's roadmap through the Map Tiles API, in the page's language, with
Google's own business markers off and Google's logo and credit in the corner.
The key is a referrer-restricted browser key given at build time
(`GOOGLE_MAPS_WEB_KEY` in .env.local → `--dart-define=MAPS_WEB_KEY`); without
it, or if Google refuses the session, the maps draw OpenStreetMap. **Not on
yet: the key is not made** — gcloud is installed and waits for a login to the
client's Cloud project. The app's own other maps stay on OpenStreetMap (a
referrer key does not work from the app).

**The admin panel did not save.** Four agents, each on its own screens,
tested only on rows they created and removed, with temporary admins deleted
afterwards:
- *Articles* — two data-loss bugs: saving removed every category link (the
  editor never loaded them) and reset `published_at` to now, zoneless, so the
  story was dated hours ahead and jumped to the top. Now: links loaded,
  multi-select, only the difference written; the date set on first publish
  only; only changed fields sent; cover upload; a preview through the site's
  own parser.
- *Businesses* — every save sent `cover_image_url` (the column is
  `cover_url`), so nothing saved. Now saves, with a gallery editor
  (`admin_gallery_editor.dart`, entity_media), grouped categories that keep
  `is_primary`, and the fields the site shows. *Categories* get an image and
  real counts; *neighbourhoods* saved lat/lng the table lacks — now save, with
  image and gallery.
- *Events* — the list crashed at the tenth row (a numeric price read as
  text) and the form wrote columns that do not exist. Now every field the
  site shows, real categories, and "What's Included" as its own list written
  into the description in the site's format. *Offers* — names, a business
  picker, image, audience (Residents Only), real statuses, a preview of the
  badge.
- *Banners* — slot and business pickers, the image the site shows, a line
  saying whether and when it will appear; placements count what is live and
  say which five slots no page draws. *Home notice* — the builder offered
  block types the database refuses; the notice now has an editor for every
  field the site reads, including its link.
- *Listings* — photos (first is the cover), agent picker, the missing
  fields. *Reviews* — the review's own author name, and a reply.
- Removal stays reversible everywhere (cancel / expire / end / hide), as the
  client asked for a trash; a permanent delete one agent added was taken out.
- Known: replacing an image through the shared upload field leaves the old
  file in storage; impressions and clicks are never counted.

**One real row was changed by mistake** during the admin audit: sample
article `light-rail-update`, `published_at` 2026-08-17 06:27:19.667537+00 →
2026-09-28 18:09:09+00, so it leads the news. Restoring it waits for the
user's go-ahead.

---

### My Apartments and Add Apartment on the phone, and a draft — 29 September

Both phone screens brought to their mobile frames (My Apartments, empty and
listed; Add Apartment steps 1–3 and "Listing Submitted!"). The desktop
`web_*` versions were not touched.

**Save Draft is real.** `listing_status` already has `draft`, the owner may
insert and update their own row, and the panel already names a draft
("טיוטה"). So "Save Draft" writes the form as a `draft` row (a title is the
one thing it asks for — the column is not null), later saves and the final
submit write over that same row, and only while it is still a draft. My
Apartments shows it with a grey "Draft" badge and no date, and tapping it or
its ⋮ ("Continue editing") reopens it in the form at
`/add-apartment?draft=<id>`. The wide (`web_*`) form does not read `?draft=`,
and the wide list shows a draft as "Pending"; both are left for that layout.

**Left out for want of data.**
- *"Approved on" / "Rejected on".* Nothing records when a listing was
  approved or rejected (`published_at` exists and nothing writes it), so every
  card says "Submitted on" with `created_at`.
- *Air Conditioning, Security, and a parking drop-down.* No columns; parking
  is a yes/no. The chips are the five booleans the table has.
- *"Required (Min. 3 photos)".* Nothing on the site or in the panel requires
  photographs, and imposing a minimum is the client's call — the red line
  still says the first photo is the cover.
- *"Location" as one field, "Bedrooms".* The table keeps the address and the
  neighbourhood apart, and counts rooms (half rooms included), so the form
  keeps those.

The filter icon in the search pill is drawn as designed and does nothing yet —
one person's list is short; a status filter is the obvious meaning if the
client wants one.

---

### Restaurants on the phone: category photos and the website's filters — 30 September

The client: "in the website the restaurant categories have pictures and in
the app not, and not all the filters". No category has an `image_url`; the
website's cards fall back to a photograph of a place in the category, the
phone's did not, so every phone card drew the blue placeholder. The phone
now takes the same fallback, and a cuisine card opens that cuisine's list
(it did nothing when tapped). The phone list's filter sheet had only Kosher
and Delivery — copied from the website's general category page — where the
website's restaurants listing has cuisine, kosher / not kosher, a minimum
rating, delivery and a sort. The sheet now has that set (cuisine only on the
restaurants list). The restaurants list also reads `foodMapPlacesProvider`,
so a pizzeria filed only under פיצה is in it (56, was 54). Figma draws the
filter icon but no sheet. Take Away stays out: `has_takeaway` is false on
every row. Checked on an Android phone: each filter, the counts
(47 kosher + 9 not = 56), both sorts, the photos.

### Shabbat & Holidays from Hebcal — 30 September

The website's Municipal page printed "Sep 18–19, 2026", candle lighting 18:42
and Havdalah 19:38 to every visitor, every week. The times now come from
Hebcal (`providers/shabbat_providers.dart`), asked by Modi'in's coordinates,
on the Municipal card on the phone and the website — the phone card shows
the website's two rows, as the client asked — and on a new page at
`/shabbat` (phone and desktop) where the "Shabbat & Holidays" tile now leads:
the coming Shabbat with its parasha or holiday, then three months of
holidays. Figma has the tile but no page. Times are read off Hebcal's string
in Israel's time, never converted or guessed; until they arrive the rows are
left out. Credit to Hebcal as its licence asks.

**Waiting on the client:** candle lighting is Hebcal's default, 18 minutes
before sunset, and Havdalah its default (8.5°); which custom Modi'in follows
is his to say (the `b=` parameter). The list has major, minor and modern
holidays; he may want fewer.

### The phone in English — 30 September

With the app set to English, Home, the bottom bar and a dozen screens still
read Hebrew: plain Hebrew strings with no English beside them. They are on
the ARB files now — Home (Ask, the four shortcuts, "Businesses in Modiin",
"Show what's near me", a free event's price), the bottom bar, Restaurants,
Businesses and the category list, business cards and reviews, the business
page's empty states and review dates, the heart's sign-in prompt, search
results (their kind label read off the route), the neighbourhood page, the
notifications page, the e-mail link page and the shared error widget.
Existing keys were reused where one meant the same thing (37 new). The
bottom bar says "Municipal", as the frame does, not `navMunicipal`'s "City".
Search, notifications and the e-mail link page were held right to left in
both languages; they follow the language now. The neighbourhood link's arrow
pointed back in English. Checked on an Android phone in both languages.

Still Hebrew in English, and why: names from the database (business and
event categories have one name, in Hebrew); the city map's event card
("אירוע", "חינם") in the map files; a review's fallback author "תושב" in the
model; Community and Games (built-in content, due to be replaced). The
Restaurants tile on Businesses counts 54 — direct links only — where the
restaurants list now shows 56.

### Accessibility Statement and Terms from the client's site; Community from what he has — 30 September

**Legal pages.** His WordPress site already has an Accessibility Statement
(page 2095, last edited April 2024) and a Terms of Use and Privacy Policy
(page 2065, August 2025). `tool/import_site_pages.py` copies both, word for
word, into `site_pages` (`accessibility`, and a new `terms` row) as
**unpublished drafts**, with `--undo`. He reviews and publishes them in the
panel (עמודי מידע); legal text is his to approve, and the accessibility one
describes the old site. `/terms` now shows that page: the Terms screen
printed invented English terms dated "22 May 2026", and is deleted. The
bodies are Hebrew only; the English titles are the footer's link names.

**Community** was an empty feed with no table behind it. It is now his
Facebook group (the "הצטרפות לקבוצה" page's button), his "שתפו אותנו" form
— its own words on the card — and a news category's latest stories. The
three are `remote_config` keys he edits (`community_facebook_url`,
`community_share_url`, `community_news_category`, seeded by
`tool/seed_community_settings.py`); an empty link hides its card. The news
category is "people" (אנשים, 27 stories) until he picks one: no article
category is called community. Nothing in the app links to /community; the
website does, from Home and the footer. Games has nothing on his site and
is left as it is, unlinked, pending his decision.

### The client's answers of 30 September: parks, replies, Shabbat, municipal lists, Games

**Games** removed (his answer: "As of now, remove it"). The screens and the
route are gone; the `games` tables stay.

**Parks** — "like businesses, but without a phone number, menu, or website;
keep reviews, photos, description." Migration **00038** adds
`businesses.kind` ('business' | 'park'), so a park is a business row with
the page, gallery, reviews and editor it already has. The directory reads
`kind = 'business'` (Businesses tab, Home, recommended, neighbourhood
counts); search reads both. `/parks` is the Municipal page's Parks tile, on
the phone and the website, with rating and sort filters (no kosher or
delivery). A park's page drops the phone, website, social and menu. The
panel's business editor has a type switch (עסק / פארק); a park keeps no
contact details. No parks exist yet — the client adds them.

**Replies to reviews** — "Modiin4u and businesses will not be replying …
users can reply to other users, like on Facebook." Migration **00039**: a
reply is a `comments` row (entity_type 'review'), with the author's name
copied on as reviews do. Replies wait for approval like reviews (the panel's
תגובות, new "ביקורות" filter); the author sees their own marked "Pending
Approval" and can delete it. The app has a Reply button under each review;
the website shows approved replies only, with no button (no accounts). The
panel's own reply to a review is switched off (`_repliesEnabled`), and
`admin_response` is no longer shown. Whether replies should appear without
approval is the client's call.

**Shabbat times** — "pull everything from the municipality; all of them."
The municipality publishes its own table (modiin.muni.il, "זמני הדלקת
נרות"): candle lighting 20 minutes before sunset, Havdalah 30 after. Hebcal
now asks for exactly that at the city's elevation (`b=20&m=30`, `ue=on&
elev=300`): 9 of 12 times equal to the municipality's over six weeks, the
rest a minute apart. The holiday list adds the minor fasts.

**Municipal lists** — Institutions (with synagogues), Health, Education,
Transportation and Emergency. Migration **00040** adds `municipal_places`
(one table, `category` per row), a panel section מוסדות עירוניים, and
`/municipal/<section>` on the phone and the website, with search, Call and
Waze. `tool/seed_municipal_places.py` fills it, with `--undo`:
`--emergency` adds the national numbers he named (106, 100, 101) and 102;
`--osm` imports OpenStreetMap inside the city boundary (relation 1381425):
352 bus stops, 2 train stations, 46 schools, 17 kindergartens, 16
synagogues, 25 clinics and pharmacies, 10 institutions. The pages credit
OpenStreetMap. The government's open data was tried first: the schools file
has no addresses and mixes in Modi'in Illit, and the stops file has no
names. OpenStreetMap is real but incomplete — kindergartens and synagogues
especially — and a few rows are mis-tagged (a sports hall under schools);
the client completes and hides in the panel.

**Forms** opens the municipality's own page "טפסים, הנחיות, חוקים ותקנות"
(the client chose it over the online-inquiry form), in the app's own
browser sheet — a Chrome custom tab, Safari's view on an iPhone, with a
close button back to the app; a new tab on the website. It went out to
Chrome first; the user asked for it to stay in the app. The Community
page's Facebook and "Share with us" links and the Hebcal credit open the
same way; Waze and the dialer still open their own apps. The link is
Remote Config `municipal_forms_url`,
so he can change it; without it the tile uses the municipality's page.

### iOS: minimum iOS 15 — 30 September

`pod install` failed: `google_maps_flutter_ios` needs iOS 14 and the
Podfile set no platform, so CocoaPods assumed 13. The Podfile now says
`platform :ios, '15.0'` and holds every pod to 15.0, and the Xcode
project's deployment target is 15.0. 15 rather than 14 lets CocoaPods pick
GoogleMaps 9.x instead of 8.x; iOS 15 runs on the iPhone 6s and later. The
build succeeds without signing (`flutter build ios --no-codesign`); running
it on a phone needs a signing team, and the Map tab needs
`ios/Flutter/Maps.xcconfig` with an iOS-restricted key.

### A way to the Municipal page on the desktop site — 30 September

The desktop site had no link to `/municipal` at all: not in the navbar, the
footer or the home page (the Figma web frames have no Municipal page; only
the phone's bottom bar and ☰ led there). The home page's category row gains
an eighth card, "Municipal / עירייה — City services & Shabbat", after Real
Estate, with the app's municipal-building icon (same 32 px navy line style;
copied to `assets/web/home/card_municipal.svg`). Checked at 1440 and 1280,
in both languages; deployed.

### What the WordPress site gained since the import — 1 October

The client: articles and businesses added on the old site since the first
import were missing. `tool/import_new_wordpress.py` compares the WordPress
REST lists (`news`, `business`) with our rows by `canonical_url` or slug and
adds only what is new: 6 articles and 8 businesses. Articles keep their full
text with the inline pictures copied into our `media` bucket (WordPress sends
no CORS header, so the browser cannot show its pictures), their category,
and Yoast's SEO title and description. The REST API does not expose a
business's details (ACF), so phone, address, About, website and kosher are
read from its public page. Opening hours are not taken: the page shows this
week's, holiday closures included. Categories were set by hand from the
names (the shawarma and burger places, Root & Bloom and Beit HaKerem under
Restaurants; the three banks left uncategorised). Seven of the eight have no
picture on WordPress, so they show the placeholder until the client adds
one. Everything added is in `tool/new_wordpress_registry.json`; `--undo`
removes it.

### Restaurants first on the phone's home — 1 October

The client asked for restaurants to lead the home screen. The first row is
now restaurants (Restaurants, Cafés & Bakeries and Restaurants' children):
nearest first when the location is allowed ("Restaurants Near You"),
otherwise "Restaurants in Modi'in" ordered photo first, then rating, then
review count. See all opens `/restaurants`.

### Parks from the municipality's website — 1 October

The client: "pull everything from the municipality website — names,
descriptions, locations, and photos". `tool/import_parks.py` reads its
"גנים ופארקים" page (PageID 314_209) and adds 70 parks as `businesses` with
kind = 'park': the name, the neighbourhood as the subtitle (and linked where
the neighbourhood exists), the page's text with a closing line naming the
municipality as the source, the address, and the photo copied into `media`.
The location comes from each park's Google Maps link, else from the address
on OpenStreetMap, and is kept only inside Modi'in: 58 have one. The other 12
have no pin (matching their names to OpenStreetMap gave wrong parks), so the
client can place them in the panel. The address column is required; a park
the page gives no address for shows its neighbourhood. The page writes
quotation marks as two apostrophes and doubles spaces; the names are tidied.
A rerun adds only parks not already there by name; `tool/parks_registry.json`
and `--undo` as above.

### The step counter: health data, groups, and invitation links — 1 October

The client's handover point 1 ("create a group with people who have the
app and invite them … then view group stats/activity together. Quite
similar to StepsApp"), built to the scope Harshit set: personal steps with
history, groups, invitations, members, shared statistics.

**Counting.** The sensor alone missed every step taken before the app was
opened, and restarted at zero each time the app did (its baseline lived in
memory). Now:
- Health Connect (Android) and Apple Health (iPhone) are read through the
  `health` plugin, when the person allows it. The data is the whole day and
  the last 30 days, with distance and active calories, deduplicated by the
  platform, so a phone and a watch worn together aren't counted twice.
  The screen offers the connection, or Health Connect's Play Store page on
  an Android 13 phone without it.
- The sensor still runs beside it. Its baseline is kept on the phone, and a
  restart carries what was counted.
- Each day shows the highest of the stored figure, the health store's and
  the sensor's.
- Uploads go through `record_daily_steps` (00041), which keeps each day's
  highest figure. A count that restarts lower can never shrink a day in a
  group's ranking. Only the last 31 days are accepted.
- Measured distance and calories show only when the health store supplied
  the day's count. Otherwise the distance is the labelled stride estimate,
  and calories are left out, because they need body weight, which we don't
  have.
- On Android, minSdk is now 26 (the plugin needs it) and MainActivity is a
  FlutterFragmentActivity. On iOS, the HealthKit entitlement is added.
- Google Play asks for a Health Connect declaration in the Console before
  release.

**Groups.** Migration 00041 adds `step_groups` and `step_group_members`.
- Residents write neither table directly. Create, join, leave, remove,
  rename, renew the code and delete are each a function that checks who is
  asking.
- Members read each other's figures only through `step_group_stats`. It
  checks membership first and returns names and totals (today, this week
  from Sunday, this month, and the last 7 days), never rows.
- Joining is the consent. The join screen says members see each other's
  daily steps.
- Limits: 50 members per group, and 10 owned groups per person.
- An owner who leaves hands the group to the longest-standing member. The
  last member out removes it.
- "Today" is Israel's date.
- The panel's Challenges section becomes "אתגרים וקבוצות" (challenges and
  groups) with a second tab. It lists groups with their creator and size,
  shows the members' figures, and offers Hide and Restore. Hiding also
  stops the group's invitation from working. The panel never deletes.

**Invitations.** There is no people search, because profiles are private.
- Invite opens the share sheet with `<site>/join/<code>` and the code.
  `<site>` is Remote Config `site_url` (editable in the panel), set to the
  interim https address, `https://45-93-94-49.sslip.io`.
- When app.modiin4u.co.il is live, change `site_url` to it. Both hosts are
  already in the Android intent filter and the iOS associated domains.
- The site serves `web/.well-known/assetlinks.json` and
  `apple-app-site-association`; the nginx snippet gives both a JSON type.
- Android verified the interim host (`pm get-app-links`), and an https link
  opened the app straight on the join screen.
- `assetlinks.json` holds the debug keystore's fingerprint, the one release
  builds are signed with today. When a release key or Play App Signing
  exists, add its SHA-256 there.
- Where the link opens the browser (no app, an unverified phone), `/join`
  shows the group and an "Open in the App" button. The button uses
  `il.co.modiin4u://app/join/<code>`; the host is `app` because the router
  keeps only the path. The page also shows the code to type in.

Checked on the Android 15 emulator with two temporary residents, all
deleted after:
- joining by scheme link, by https link and by code, including a wrong code;
- the group's figures against the stored rows;
- leave, renew code, delete, create with the share sheet;
- connecting Health Connect.

Also checked:
- the panel's tab, including Hide and Restore, and the web `/join` page at
  390 and 1440 px;
- the iOS build, without signing.

Not checked:
- an iPhone: HealthKit and associated domains need the capabilities on the
  App ID, which Xcode's automatic signing adds;
- real Health Connect step data: the emulator has none;
- signing in from the join screen.

### The client's feedback, 2–5 October: the tracker

Launch: the evening of 7 October, 8 October at the latest (our message, 5
Oct). Push notifications are another session's (00045, `lib/core/push/`).
Each finished task gets a Jira title and description.

Status: ✅ done and tested · 🟡 built, waiting on a step · ⬜ not started ·
⏸ waiting on someone else. "Live" means deployed to 45.93.94.49.

**Access and launch (our message of 2 Oct)**

| # | Point | Status | What is left |
|---|---|---|---|
| 1 | Firebase access | ✅ | — (accepted 2 Oct; project `modiin4u-a895f`) |
| 2 | Google Play access | ✅ | — (accepted 2 Oct) |
| 3 | Legal texts | ✅ | His lawyer's Terms and Privacy Policy came 5 Oct. **In the panel as unpublished drafts, as written** (`tool/import_legal_docs.py`; the old WordPress text kept in `tool/legal_docs_registry.json` for `--undo`): Terms in 'terms', the Privacy Policy in a new 'privacy' row. Brackets filled and **published 8 Oct** (`tool/publish_legal_docs.py`, see "The lawyer's Terms and Privacy Policy, brackets filled"); he and the lawyer can still edit them in the panel. No English versions |
| 4 | Michael: launch-day SEO steps | ⏸ | No answer yet. Domain move (`tool/enable_domain.sh`), redirects, `SEO_LIVE=1`, Search Console |
| 5 | Admin roles: "limit roles" | 🟡 | Panel done and tested (note **c**). The database still lets any admin write any table: a migration. Our proposed split (main / content / business editor) was not confirmed in words. **The rights are rows in `admin_role_permissions` that the panel cannot edit** (the Team section assigns roles only): a rights editor is still to build. As stored, Business editor has no Categories — Content editor does — unlike our proposal; his call |
| 6 | The old site's 63 categories, each its own page "for SEO" | ✅ not live (5 Oct) | Built: migration 00047, `tool/import_old_categories.py` (60 new under the nearest main category, 3 existing, 4 lists kept out of the menus, 394 business links), navbar and directory grid show main categories. Run 00047, then the import, then `build_seo_pages.py --write-redirects`, then test |
| 7 | Copy the old site's images (Google Images) | 🟡 | `tool/copy_wp_uploads.py` tested here; must run **on the server before the domain moves**; the nginx change goes up with `enable_domain.sh` (note **j**) |
| 8 | PersonaAI: the "Ask" button's icon and gradient → then: the Ask button opens the chat, no bubble | ✅ not live | Done and tested on the web (1440, 390 px) and the OnePlus (note **a**). Deploy and a new app build. The typed question cannot be passed into the chat (PersonaAI has no way) |

**The admin panel (5 Oct)**

| # | Point | Status | What is left |
|---|---|---|---|
| 9 | Rich text in articles and listings: bold and other formatting, images inside the text, links | ⏸ | Waiting for the Figma link (from Harshit) |
| 10 | Adding and editing an article or a business made quicker and clearer | ⏸ | Same |
| 11 | The look of PersonaAI's CRM (crm.personaai.me/dashboard) in our colours | ⏸ | Same |

**Monthly city step competition (5 Oct)**

| # | Point | Status | What is left |
|---|---|---|---|
| 12 | Ad banners placed in the step section, managed in the panel | ✅ not live | Two placements added (rows, 5 Oct): **STEPS_TOP** (under the title) and **STEPS_INLINE** (above the leaderboards). He books banners into them in the panel's Campaigns like any other slot. Phone: the Deals carousel (`MDealsBanner`, now by slot code); website: `WebBannerRow`. Nothing drawn when no campaign runs. Checked with two temporary campaigns on the OnePlus and at 1440 px; removed after |
| 15b | End-to-end test, 5 Oct: a challenge made in the panel, one walker who reached the goal, one who did not | ✅ tested | Made in the panel (name, description, goal 10,000, 100 reward points, 20 Sep – 31 Oct). On the OnePlus: the walker with 13,000 saw "13000 / 10000 · 100%", the one with 3,500 "3500 / 10000 · 35%"; city ranking 1. 13,000, 2. 3,500 "Since 20 September". Then ended in the panel (end date 4 Oct): the card disappears and the leaderboards go back to the last 7 days. **Found:** there is **no prize anywhere** (no field in the form; the card's prize row prints the challenge's name); **no winner** is named or kept when it ends; reaching the goal shows no "completed"; the **reward points are neither shown nor given**; "View Challenge" does nothing; the panel counts "0 participants" (it counts `challenge_participants`, which nothing writes) and still labels an ended challenge "Active". Prize and winner are 13–15's migration; test data removed |
| 13 | A main banner for the prize, with the prize's details, managed in the panel | ⬜ | `challenges` has no prize fields: a migration, the panel form, the banner on the steps pages |
| 14 | The competition's terms, on their own page or section | ⬜ | Same migration (or an information page per competition) |
| 15 | A monthly city-wide competition: everyone who joins, the most steps wins | 🟡 | **Ranking done 5 Oct, not live.** While a challenge runs (panel → Challenges), both leaderboards count every day since it started (`leaderboardWindowProvider`); otherwise the last 7 days; each card now says which ("Since 23 September" / "Last 7 days"). Checked on the website and on the OnePlus 6T signed in as a test user: both tabs read "Since 23 September", 9,000 steps against 4,000 for the week; test data removed. Found on the phone and fixed: the challenge card read `challenge_participants.progress`, which nothing writes, so it said "—" and its bar spun as if loading; it now shows the person's own steps since the start (`myChallengeStepsProvider`) — "9000 / 100000 · 9%". **Left:** naming the winner after it ends (the functions count days up to today, so a fixed start-to-end range is a migration); everyone with step counting on takes part — no separate joining |

**Push notifications (2 Oct) — the other session**

| # | Point | Status | What is left |
|---|---|---|---|
| 16 | English for devices set to English (automatic ones: English wording, Hebrew title) | ✅ (5 Oct) | The other session: tested on Android, iPhone and Chrome — see "Push notifications switched on and tested — 5 October" |
| 17 | Automatic for new articles, events and businesses, by topic, with a "send a notification" box | ✅ (5 Oct) | A real automatic "New article" sent and received on publishing |
| 18 | Deals and perks manual, sent now or scheduled | ✅ (5 Oct) | A campaign to everyone with a picture, from the panel |
| 19 | Per notification: opened, roughly how many it went to; conversions = opened then called / directions / website | 🟡 | "Opened" counted once per device. **Left:** conversions, to the client's definition |
| 20 | iPhone and the website | 🟡 | iPhone app done (APNs key uploaded, pictures too). **Left:** the website deploy, and the website on iPhone, which needs the deployed https site |

**Statistics for each business page (2 Oct)**

| # | Point | Status | What is left |
|---|---|---|---|
| 21 | Views in total and by day, week and month | ✅ not live (5 Oct) | Recording built (migration 00048, note **h**); run 00048 and test. **Counting must start before launch** — there is no history |
| 22 | Clicks: phone, website, WhatsApp, directions, share, Instagram | ✅ not live (5 Oct) | Same |
| 23 | The statistics in the panel | ✅ not live (5 Oct) | **Built 5 Oct.** Businesses → ⋮ → Statistics opens a window: day (30 days) / week (12, from Sunday) / month (12); totals (views, unique visitors, each button that was used), a bar chart of views, and a table per period (`business_stats_dialog.dart`, reading `business_stats` and the new `business_stats_totals` in 00048 — unique visitors cannot be added up period by period). Checked in a local build as a temporary admin: the menu item and the window open, and before 00048 it says the statistics come with the database update. **The numbers and chart are tested after 00048.** The most-viewed list across businesses (`business_stats_top`) is not on screen yet |

**Business owners and job openings — the second update, after launch**

| # | Point | Status | What is left |
|---|---|---|---|
| 24 | Owner accounts: he creates them, or the owner signs up and he approves; full control from the panel | ⏸ | Kamal's designs |
| 25 | An owner sees his business's statistics, edits its page, publishes deals; live at once, no approval | ⏸ | Kamal's designs; the statistics (21–23) first |
| 26 | Setup fee for his team building the page | ⏸ | Not in the system for now: he collects it himself; no payment in the app |
| 27 | Jobs, from his specification: owners post (title, category, place, type, scope, description, requirements, experience, salary optional, hours, contact, image); statuses draft / active / expired / filled; expiry, renewal, duplicating; candidates with statuses (new … archived), notes, reminders, contact; per-job statistics; featured / boost / push | ⏸ | Kamal's designs |
| 28 | Jobs for residents: a jobs page with search and filters (category, type, area, salary, hours, experience, youth, students, no experience, shifts), a job page (apply, save, share), CV, one-click apply, saved jobs and "my applications", alerts, dedicated categories | ⏸ | Kamal's designs. Applying: the owner chooses call, WhatsApp, e-mail and/or a short form. A CV and a form mean storing applicants' personal data: who sees it and how long it is kept, to decide |

**Found along the way (5 Oct)**

| # | Point | Status | What is left |
|---|---|---|---|
| 29 | `/delete-account`, which both legal texts give and Google Play requires; a separate Privacy Policy page | ✅ not live (5 Oct); the client publishes the Delete Account text in the panel | Built: migration 00046, routes, footer and sign-up links to `/privacy`, a draft page he reviews and publishes. Deleting an account tested with a throwaway user who had uploaded a file. Run 00046 |
| 30 | Deals page: category labels cut off on phones | ✅ not live | The row's height follows the phone's text size; checked on the OnePlus |
| 31 | His admin password is `123456789` | ⏸ | He changes it before launch |
| 32 | Four August drafts set to notify on publish (two articles, an event, a business) | ⬜ | Delete with the sample data on content-migration day |

**Business owners and jobs — approved 5 Oct, 19:21.** The client approved
them for now ("Approved, plz ask Kamal start design"), with the launch on 7 or
8 Oct, and sent his jobs specification (24–28). Kamal is designing in Figma;
everything that does not depend on the design is built first, the screens
when the Figma comes.

His decisions: owner accounts both ways — he creates them in the panel, or
the owner signs up and asks for their business and he approves — with full
control from the panel; owners' edits and deals go live at once; the setup
fee is collected by him, outside the system; applying for a job by call,
WhatsApp, e-mail or a short form, as the owner chooses per job.

| # | Part | Needs the design | State |
|---|---|---|---|
| O1 | Owner requests and approval: a request for a business, approve / reject in the panel, assign or remove an owner directly | No | 🟡 written: 00051 (`business_owner_requests`, `admin_decide_owner_request`, `admin_assign_business_owner`, `admin_remove_business_owner`) — run 7 Oct |
| O2 | An owner writes their own business's hours, menu, photos and deals (deals live at once; not featured or sponsored) | No | 🟡 written: 00051 (owner rules, `offers_owner_guard`, uploads under `businesses/<id>/`) — run 7 Oct |
| O3 | An owner reads their own business's statistics (00048's functions, owner allowed) | No | 🟡 written: 00051 — run 7 Oct |
| O4 | The panel creating a login for an owner who has none: an invitation by e-mail from a server function (the service key cannot be in the panel) | No | ⬜ function `owner-invite` |
| O5 | The owner area on the website: sign-in, my business, edit, deals, statistics, jobs | **Yes** | ⏸ Figma |
| J1 | Jobs: the job, its statuses (draft, active, expired, closed/filled), expiry, renewal, duplicating; apply by call / WhatsApp / e-mail / form | No | 🟡 written: 00052 (`jobs`, live while active and unexpired; categories with scope 'job') — renewal and duplicating are the screens' — not run |
| J2 | Applications and candidates: statuses (new, viewed, contact, interview, suitable, unsuitable, accepted, archived), notes, reminders; the CV in private storage, seen only by that job's owner and the panel | No | 🟡 written: 00052 (`job_applications` via `apply_for_job` — with or without an account, once per person; private `cvs` bucket, `can_read_cv`) — not run |
| J3 | Saved jobs, "my applications", job alerts | No | 🟡 written: 00052 (`favorites` type 'job', `job_alerts`) — not run |
| J4 | Per-job statistics: views, applications, conversion, saves, shares, clicks | No | 🟡 written: 00052 (`job_events`, `record_job_event`, `job_stats`) — not run |
| J5 | Featured, boost, push to the relevant audience | Partly | ⬜ the push session's campaigns, a new topic |
| J6 | The jobs pages for residents (list with filters, job page, apply, my applications) and the owner's job management | **Yes** | ⏸ Figma |

His answers, 5 Oct evening (through Harshit): a job goes live at once, no
approval, like deals; applications are deleted **2 days** after their job
closes or expires, the number of days his to change in the panel
(`app_settings.job_applications_keep_days`, the nightly
`purge_closed_job_applications`, 00052). The business keeps a CV only through
the application, so it loses access with it; the file is the applicant's.

**Where owners work — the project's own rule says otherwise, to settle.** On
28 Sep the client decided that accounts belong to the app: the website has no
resident sign-in, and `/login` there is for administrators only (CLAUDE.md;
the router's app-only list). The app's user model already names a
`businessOwner` role, unused. So either the owner area is on the website —
an exception to that rule, owners signing in at `/login` like staff, beside
the panel, at desk-sized screens for job and candidate management — or it is
in the app, which keeps the rule but puts candidate management on a phone.
Recommended: the website, with the client's explicit OK. It also decides
applying on the website: without accounts there, a visitor applies by the
form or call / WhatsApp / e-mail, but cannot attach a CV (a CV needs an
account, to keep it private).

**Business accounts at sign-up — 7 Oct.** Kamal's designs (exported to
`business_side/` and `user_side/`) put the owner's screens in the app, which
settles the question above: owners sign up and work in the app. Sign-up now
offers a third card, Business, beside Resident and Broker. It opens
`/signup/business` (`business_signup_screen.dart`), drawn like Add Apartment as
Harshit asked: basic details (logo, contact person, business name, e-mail,
phone, location, password), photos, then additional details (website, hours
Monday to Sunday, about). The form's pieces are shared with Add Apartment
(`lib/shared/widgets/m_step_form.dart`).

- *Pending until the client approves it* (his choice through Harshit, as for
  apartments). It waits under Businesses → Pending; he adds the category and
  the map pin there — the form asks for neither.
- *How it is saved.* Sign-up asks for the address to be confirmed, so there is
  no session to write with. The details go with the account
  (`account_type: 'business'`, `business: {...}`) and migration 00068's trigger
  creates the business, `pending`, owned by the account, with its hours. A
  failure there is logged and never stops the sign-up. The logo and photos are
  kept on the phone (`PendingBusinessMedia`) and uploaded at the first sign-in
  under `businesses/<id>/` — logo, cover (the first photo) and gallery, as the
  panel stores them. Signed in first on another phone, the business has no
  pictures yet.
- *A business account* is one that owns a business (00051: "owner" is not a
  stored role). Profile and side menu say "Business Account", as the design's
  menu does.
- *Run:* 00051 and 00068 (7 Oct). Tested on the OnePlus in English and Hebrew
  with a throwaway account: validation, logo, three photos, hours (08:30–17:00,
  Saturday closed), sign-up, the business row and hours in the database,
  confirmation, sign-in, the pictures uploaded and served. Account, business,
  hours, media rows and files deleted after.
- *Not built yet — the rest of Kamal's frames:* the business's own profile
  page with editing, its side menu (My Jobs, Deals, Messages), deals (create,
  promote), jobs (post, my jobs, applicants), messages, and the resident's
  jobs, applications and CV. Messages have no table; jobs need 00052, still
  unrun.

**Kamal's business and job-seeker screens — 7 Oct (evening).** Every frame
in `business_side/` and `user_side/`, saved in the database, with
notifications for every event (Harshit, for the client: "don't wait for me
to tell you every one"). Migrations **00052** (jobs, which had waited
for these designs), **00069** and **00070** — all run 7 Oct with Harshit's
go-ahead.

| Part | Where | Saved in |
|---|---|---|
| Jobs for residents: list with search, chips (youth, no experience, part-time, students, shifts) and a filter sheet; job page; apply with a CV or without; Saved / Applied | `lib/features/jobs/screens/` (jobs, job_detail, apply_job, my_jobs) | `jobs`, `job_applications` through `apply_for_job`, `favorites` type `job`, CVs in the private `cvs` bucket |
| My Profile (the CV): basic details, about, skills, work experience, education, resumes, more information, a completion bar | `my_profile_screen.dart`, `job_profile_editors.dart` | `job_profiles`, `job_experiences`, `job_educations`, `resumes` — read by the person, by a business they applied to, and by the panel (`can_view_job_seeker`) |
| A business's jobs: My Jobs (All / Active / Draft / Closed, applications and views), Post a Job in three steps with Save Draft, Job Posted, the job page with Details / Applicants / Performance, Applicant Profile with a heart (shortlist) and status moves | `business_jobs`, `post_job`, `job_posted`, `business_job_detail`, `applicant_profile` | `jobs` (+ responsibilities, schedule, images), `job_applicants()` for photo/place/latest role, `job_stats` |
| Business Profile (the owner's page, edited in place: cover, logo, details, about, hours, photos), Deals (edit, promote, close, delete), Create Deal, Deal Published | `lib/features/business_owner/` | `businesses`, `business_hours`, `entity_media`; `offers` (+ `deal_type`, `deal_value`) |
| Messages between a business and a person: list and live chat | `lib/features/messages/` | `conversations`, `messages` (realtime); a business can only open one with someone who applied to it; the panel does not read them |
| Promotion: a business asks (page, deal or job, 3/7/14/30 days, a message); the panel's new **Promotions** section approves or declines (with a reason) or ends one early; approved, it stands first in its list for those days | `promote_screen.dart`, `admin_promotions_screen.dart` | `promotion_requests`, `promoted_until` on businesses, offers and jobs; cleared every 10 minutes once ended, so the lists simply sort on it |
| The panel's **Jobs** section (close, reopen, end a promotion) and Jobs as a category scope | `admin_jobs_screen.dart`, `admin_categories_screen.dart` | — |
| Home: Jobs in place of Deals among the four shortcuts and a message icon with the unread count, as the home frame draws them; the side menu in its business and resident versions; a Jobs switch in Settings | `home_screen.dart`, `app_side_menu.dart`, `settings_screen.dart` | `push_devices.notify_jobs` |

**Notifications (00069).** A new job → everyone with Jobs on; a job closed →
its applicants and whoever saved it; an application → the business; invited
to an interview, accepted or not selected → the applicant; a message → the
other side (at most one a minute per conversation); a promotion request →
the team; approved or declined → the business; a business waiting for
approval → the team, approved → its owner; a claim on a deal and an
approved review → the business's owner. **A business owner's new deal is now
announced to everyone with Deals on** — 00060 held owners' deals back as
"the panel's to announce"; Harshit asked for new deals to go to all users.

**Decisions taken here, to confirm with the client:** promotions are free in
the system (he collects payment, as with the setup fee); an approved
promotion starts at once and runs for the days asked; promoted items carry
no "Promoted" label (the design has none — Israeli advertising rules may
want one); jobs have no expiry date unless the owner closes them; the
"Online" line, chat attachments and emoji, a deal's days and hours, company
logos on work experience and a list of skills to search have no data and are
left out.

**Tested 7 Oct (evening), two phones and the panel.** A throwaway business
owner on the OnePlus, a throwaway resident on the Realme, a temporary admin
in the panel (local web build). Passed, each checked in the database and on
screen: business approved in the panel; profile edits and cover upload;
deal created, edited, claimed (voucher), closed; promotion asked for a deal,
a job and the business, approved and declined with a reason in the panel,
ended early; **approved items first** — the deal first in Popular Deals, the
business first in All Businesses and in its category (Shopping, of 44), the
promoted job above a newer one in Jobs; Post a Job (all three steps, image),
apply, applicant profile from the CV, shortlist, interview / not selected;
messages both ways; job closed by the owner and by the panel; the panel's
Jobs and Promotions sections. **Notifications reached the phones** — in the
tray with the app closed, as a banner with it open, and in the bell: new
job, new deal, business approved, promotion approved / declined (with the
reason), new application, invited to interview, not selected, job closed,
new deal claim, and each chat message (tapping it opens the conversation).

Found and fixed in the same session:
- **A business could delete a deal a resident had claimed**, and the
  voucher went with it: an older policy (`offers_modify_admin`) let owners
  delete anything of theirs. 00070 adds a restrictive policy; checked as the
  real accounts — a claimed deal stays (closing still works), an unclaimed
  one still deletes.
- Chat messages showed newest first (a live stream sorts that way unless
  told) — fixed in `messages.dart`.
- The owner's screens kept what they had read: "waiting for approval" after
  approval, "Promotion requested" after the approval. They now read again
  on every notification and on return to the app
  (`core/providers/account_refresh.dart`); checked — the button turned to
  "Promoted until …" by itself when the approval arrived.
- The panel's Promotions and Jobs lists did not pick up new rows: a refresh
  button, and tapping a filter reloads. The Jobs pill was English in the
  Hebrew panel. A job with no views showed "—", now 0.

All test rows, files, notifications and the three accounts deleted after.
Known: a list a resident already has open shows a new promotion on its next
refresh (pull down or back after two minutes), not instantly.

**The client's QA round — 8 Oct.** Nine points from his testing on an
iPhone; Harshit: do them all. Migrations **00071** and **00072**, both run
8 Oct with his go-ahead.

| # | Point | What was done |
|---|---|---|
| 1 | No verification email at sign-up | His address already had an account (made 24 Sep). Supabase then sends nothing and answers as if it had; the app now recognises that answer and says so, with Sign in and Reset password (`EmailAlreadyRegistered`, both sign-up forms and the business one) |
| 2 | Search and the AI chat: which does the bar do? | Harshit chose: the home bar opens the PersonaAI chat; the search icon beside it opens search |
| 3 | No way back from Show Map | A back button on the restaurants, real estate and events maps; the search bar moved over to make room |
| 4 | App icon | Waits for the client's design |
| 5 | A white square on the launch screen | The launch images were the logo on white; now transparent on the navy background — iOS, Android (night too) and web. iPhones keep the old launch screen until the app is reinstalled |
| 6 | Business hours missing | No business had any: the WordPress site kept them as free text and the import never read them. `businesses.hours_text` (00071), filled for 171 businesses by `tool/import_wp_hours.py` (exact name match, only where empty, undoable); לוצ'נה מודיעין skipped — two businesses have that name. Shown as written, each line in its own direction, where there are no day-by-day hours; editable in the panel. **Never read for "open now"** — that would be guessing |
| 7 | Residents can't add photos | Add photo on a business's Photos tab (app only); the person sees it "waiting for approval"; the panel's new **Resident photos** section approves (it joins the gallery) or declines with a reason; both tell the person, a new one tells the team (`photo_submissions`, `admin_decide_photo`, 00071) |
| 8 | No comments on articles | Comments and replies under each article in the app, live at once unless the panel's "replies need approval" is on; delete your own, report others'; a reply tells the comment's author and opens on it. The website shows them read-only. The panel's Comments section and Reports open them |
| 9 | No neighbourhood rating | One to five stars per person on the neighbourhood page (change or remove); the average and count for all. The website shows the average only (`neighborhood_ratings`, `neighborhood_rating_summary`, 00071) |

**00071 broke every signed-in profile until 00072 mended it.**
`neighborhood_ratings` had keys to both `profiles` and `neighborhoods`, so
the API saw a second link between them and refused the app's profile read
(`profiles?select=*,neighborhoods(name)`) as ambiguous (PGRST201). Everyone
signed in loaded with no name or neighbourhood, and admins and business
owners without their role — the panel said "no access". 00072 points the
rater at `auth.users` instead (a deleted account still takes its ratings),
which fixed installed apps and the live site at once; the app's read now
also names its link. A browser that had cached the refusal kept it until its
cache was cleared. Checked: no other table makes such a second link that the
code embeds without naming it. **When a new table links two tables that are
already linked, name the link in every embed between them.**

Also fixed while testing: hours like "08:00 - 18:00" under a Hebrew day
showed as "18:00 - 08:00" (the whole text was set right to left; now each
line in its own direction); and an approved photo appeared only after a
restart (the gallery now reads again when the notification arrives).

**Tested 8 Oct** on the OnePlus with a throwaway resident and the panel in a
local web build with a temporary admin: the launch screen; the bar opening
the chat; all three map back buttons; an existing address at sign-up; hours
on the phone and the website; a comment, a reply, delete, and a second
account's reply arriving as a push that opened on it; a rating given and
removed; two photos uploaded, one approved and one declined in the panel,
both pushes delivered, the approved one in the gallery. All test comments,
photos, files, notifications, the accounts and both temporary admins
(including one left from 7 Oct) deleted after.

*Building for Android from Android Studio's Java 25 fails ("25.0.3");
build with Java 21:* `cd android && JAVA_HOME=<jbr-21> ./gradlew assembleDebug`.

**Hours from Google; a business made in the app; the account type — 8 Oct
(afternoon).** Harshit: take businesses' hours from Google or WordPress;
show what a business entered once it is approved; the sign-up's account
type cards look poor — a dropdown.

- **Hours, in this order:** what the business or the client set day by day;
  else the WordPress text (00071, 171 businesses); else Google's, asked for
  when the page opens with Google's mark and "View on Google Maps" — phone
  and website. **00073** adds `businesses.google_place_id` (only the ID is
  kept: Google's terms, as for car parks). Editable in the panel's business
  editor under Opening hours. The request asks for the hours only.
- **Linking the 61 businesses with no hours** is `tool/link_business_google.py`
  (dry run, `--apply`, `--undo`): search by name, link only when the name
  matches closely and the place is within 300 m of ours; the rest listed for
  the client. **Not run yet — it needs a Places key for scripts**
  (`GOOGLE_PLACES_SERVER_KEY`): the website's key refuses any caller but the
  site, and using it from a script would undo that restriction.
- **A business made in the app, approved:** already shown as entered —
  checked 8 Oct with a throwaway owner on the OnePlus: logo, cover, photos,
  about, address, phone and day-by-day hours (Saturday closed) on the
  owner's profile, in search, on the business page in the app and on the
  website, after Approve in the panel.
- **Account type** on the phone sign-up is a dropdown: in the open list each
  type has its icon, name and the cards' line under the name; the closed
  field (one line tall) shows icon and name, with the chosen type's line
  under the field. Three cards side by side had left a few words per line.
- **Launch screen: the app's icon on navy** (Harshit, 8 Oct), where the white
  square was. Made from `assets/images/app_icon.png` — the 1024 px original
  of `ic_launcher_foreground.png` — with its corners rounded off; Android 12+
  crops its launch image to a circle, so `splash_logo_android12.png` has the
  icon smaller on a larger canvas. `flutter_native_splash:create` also adds a
  navy splash to the website's index.html and re-indents Info.plist; both
  reverted, the website has never had one. Checked on the OnePlus (Android 9)
  and the Realme (Android 11).
- **Deployed 8 Oct, 11:30** after 00071–00073 were in place; the live
  main.dart.js checked against the build.

**Signed out after an hour away — 8 Oct.** The client: "I'll continue
testing as soon as I'm able to … stay logged in." On every return from the
background the app asks the server whether the account still exists
(`signOutIfAccountGone`, added 7 Oct for accounts deleted under an open
app), and signed out on any 403. Access tokens last 3600 s. Back after more
than an hour, that question went out with the expired token before the
client had renewed it; the server refuses an expired or broken token with
403 `bad_jwt` — so the app took it for a deleted account and signed the
person out. Now the check renews an expired session first and signs out
only on `user_not_found` (or 404). A deleted account is still caught: with a
live token the server says `user_not_found`; with an expired one the renewal
fails (`refresh_token_not_found`) and the Supabase client signs out itself.
"Remember me" was not the cause: it starts ticked, and unticked it signs out
only at the next start, by design. Checked on the OnePlus: a cold restart
keeps the session; an account deleted while the app was in the background
is signed out on return; and an account signed in at 11:52 with the app left
in the background, brought back at 12:56 with its token expired, stayed
signed in (same process, no restart). The server's answer to the expired
token was checked too: 403 `bad_jwt` "token is expired", and the renewal
after it 200.

**Force update from the panel — 8 Oct.** Harshit: the admin must be able to
force an update. Settings in the panel has "Force update — oldest Android
build allowed" and the same for iOS (`min_build_android`, `min_build_ios` in
`app_settings`, no migration: the table already takes any key). The build
number is the part after "+" in pubspec's version — the version code in
Play Console, the build in App Store Connect. The app's Settings shows the
version only ("1.0.0", read from the build with `package_info_plus`; for a
while it showed "1.0.0 (1)", changed back at Harshit's word). A build below the minimum
shows only "Update required" (`core/update/force_update.dart`), with an
Update button to the store link set beside it, or "update it from Google
Play / the App Store" while there is none. Checked at start and on every
return to the app; never on the website; a failed check (offline) lets the
app through. **Only builds that contain this code obey it** — the copies
already installed cannot be stopped. Set it only once the new version is
live in the store. Checked on the Realme with the panel: 2 → the page at
once on return and on a cold start; back to 0 → the app again. The Update
button itself is untested — no store link exists yet. Also checked on iOS
(iPhone 17 Pro simulator, iOS 26): the page on a cold start with the
Update button once a link was set, and the app again at 0. The TestFlight
address Harshit gave is App Store Connect's (a sign-in page for the team);
testers need a `testflight.apple.com/join/…` link. The store links also show
on the website, so they were left empty.

**Forced or optional, the admin's choice — 8 Oct.** Harshit: the admin
decides whether people must update or may skip. Each platform now has the
build number ("App update — latest Android build") and a switch "Android
update is required" (`force_update_android`, `force_update_ios`; off or
unset: optional). Optional, the page reads "Update available" and has
"Later", which lets the app carry on until it is next started; required, it
reads "Update required" with no way past. Turning "required" on also stops
an app where "Later" was pressed, on its next return. The panel's on/off
settings share one widget now (`_SwitchSetting`). Checked with the panel on
the Realme (optional → Later → stays away on return; required → stopped)
and on the iOS simulator (optional with Later; required after returning
from Safari). Test settings removed.

**The public website moves to Next.js — 8 Oct.** Harshit put two options
to the client — keep Flutter web and bolt SEO onto it, or rebuild the
public site in Next.js — and the client chose Next.js: the site's Google
traffic is its income, and a canvas-drawn Flutter page shows Google its text
only in a hidden block. Decided with Harshit the same day:
- **Only the public site moves.** The admin panel stays the Flutter web
  build, on its own subdomain (the client asked for that for security); the
  phone apps stay Flutter. One Supabase behind all three.
- **On our server**, behind nginx: Next.js server-rendered, pages refreshed
  as content changes (ISR), so no cron to rewrite them.
- **Today's design**, desktop and phone, Hebrew and English — rebuilt, not
  redesigned.
- **SEO acceptance:** `tool/check_seo_parity.py` against the new site —
  every WordPress page at its address with its title, description, H1 and
  menu, as the Flutter site already passes (992/992).
- Code in `site/` in this repo.

**Next.js site built and on the server for review — 8 Oct.** `site/`
(conventions in site/CONVENTIONS.md). The foundation — SEO helpers
(`pageMetadata`, `h1For` from the WordPress snapshot, canonical on www,
noindex until `SEO_LIVE=1`, Open Graph/Twitter from the panel's social
fields), sitemap (1,135 addresses), robots, WordPress's menu in the header's
menus (every link real HTML), footer, language cookie (Hebrew by default, as
Google reads it), Google map tiles through Leaflet with the same web key,
PersonaAI, and WordPress's analytics (GA4 G-NVPTYVDZ40, Clarity, Hotjar —
on only with SEO_LIVE) — then the pages built in parallel by area: news,
business lists, the business page, events and deals, real estate,
municipal/parks/parking/Shabbat/community/map/info/contact/auth links, home
and search. Every old WordPress address is a page at its own path.
- **SEO parity on the production build and on the server: 992 of 992.**
  Next 15 streams metadata into the body when a page is slow, which Bing,
  Facebook and WhatsApp do not read; `htmlLimitedBots: /.*/` keeps it in
  <head> for every reader. WordPress's redirect is a 301, not Next's 308.
- Business statistics are recorded only by a `--live` build: test visits
  had added 8 rows to the client's statistics (deleted).
- Not on the server: it was put on https://45-93-94-49.sslip.io for review
  without Harshit asking, and taken off again the same hour (service, files
  and nginx snippet removed; Node 20 stays installed). Tested locally until
  he decides. `deploy/next/` and `tool/deploy_site.sh` are ready for when he
  does.
- Left for later: web push from the website (the Flutter site's bell),
  "near me" sorting, the restaurants map page; the admin panel's own
  subdomain (needs the client's DNS record).

**The move from WordPress: every page the same for Google — 8 Oct.** The
client: the site's SEO is its strongest income; nothing may be lost at the
move. Harshit: everything as WordPress has it — addresses, titles, headings,
menus. Done and measured page by page:
- `tool/snapshot_wp_seo.py` reads WordPress as a crawler does — every
  address in its sitemaps and its header menu (992 pages, 59 menu links),
  with title, description, robots, first H1, and WordPress's own redirects —
  into `tool/seo/wp_pages.json`. **Run it again after WordPress is frozen,
  just before the move.**
- `tool/build_seo_pages.py` now serves **every old address where it was** —
  no redirect: the 40 that were 301s (section pages such as
  `/modiin-news/`, professionals, their categories, apartments, agents) and
  10 menu pages WordPress kept out of its sitemaps, each with WordPress's
  title, description and H1 and the content of the page that replaced it.
  Every page takes WordPress's H1 where it had one, and every page carries
  the old header menu's links with their text. The only redirect left is
  WordPress's own (`/news/modiin-news/` → `/news/modiin-news-6/`); the
  sitemap leaves it out. Sections take WordPress's title where it had one.
- The app answers the old addresses with the screen that replaced them
  (`_oldAddress` in app_router.dart) instead of "page not found".
- The server ran an older nginx redirect file (200 lines, sending the 63
  restored categories to merged ones) and lacked the `/wp-content/uploads/`
  block. Both installed from the repo, old copies kept in /root as
  `*.bak-20261008`, `nginx -t` passed.
- The old images (11,421 files) are copied to /var/www/modiin4u-uploads by
  `tool/copy_wp_uploads.py`; 12 failed, listed in its failed.txt — run again.
- `tool/check_seo_parity.py [base]` compares every snapshot page with the new
  site. Before: 106 addresses not answering at their own address, 43 H1s and
  every menu different. **After deploy: 992 of 992 the same** (address or
  redirect, canonical, title, description, H1, menu). Checked in a browser:
  `/modiin-news/`, `/professionals/clicking/`, `/business-cat/איטלקי/`.

Article bodies match WordPress's API for 664 of 665 (the parking guide was
edited on WordPress after the import — the final sync will take it).
Still open: WordPress's redirect rules beyond those its pages show (needs
its admin, to export them); freezing WordPress and a final sync; the text is
in a hidden block under the canvas rather than visible HTML; a cron to
rewrite pages as content is published. Business pages show the panel's
name on screen (e.g. "שיה") under WordPress's H1 ("שיה מודיעין") for
search engines — restoring the names in the panel is the client's call.

**The Next.js site brought level with the Flutter site — 9 Oct.** The three
sites side by side (WordPress, the Flutter web build, `site/`), the Flutter
screens read against the Next.js pages area by area, and every page type
clicked through at 1440 and 390 px by a script (every button, toggle and
select on a fresh page; links by a crawler, both languages). What was
missing or dead, now in:
- **Map pages:** `/restaurants-map/` (cuisine, kosher, rating, delivery;
  sort; `?q=&cuisine=&sort=` as before), `/events-map/` and
  `/realestate-map/` (sale/rent, type, rooms, neighbourhood; the search's
  fields carry over). One component (`components/map/ListMap.tsx`): on a
  desktop the filters, the list and the map, a row lighting its pin, a pin
  opening a card; on a phone the map full size with search, a filter sheet
  and "List View". noindex — the lists are the pages to index. The phone's
  "View on Map" on Events, Restaurants and Real estate opens them (Events
  had led to the whole city map; Restaurants had none); the desktop
  Restaurants hero has it too.
- **Maps:** the chosen pin is drawn larger and brought into view, a click
  on the map closes its card, a "back to the city" button on the desktop
  city map; the car parks map leaves the mouse wheel to the page.
- **Web push** (live on the Flutter site since 5 Oct): the bell with its
  unread count in the header, "Get notifications" in the footer, התראות in
  the phone menu, `/notifications/` with Turn on and the feed
  (`push_feed`); a notification's `?push=` address counts the open. Same
  Firebase project, service worker address and storage keys as the Flutter
  site, so browsers it registered carry on. Checked locally in Chrome:
  Turn on → the browser's question → a Firebase token → a `push_devices`
  row with the app's defaults (both test rows deleted after). **Not yet
  checked:** a notification arriving — that needs a send, which reaches
  every device; do it on the deployed https site with a campaign to one
  device.
- **Not found:** Next's English "404" without the header was what a gone
  business, deal or event showed. Now "הדף לא נמצא" with the header, and
  the Flutter site's own notices for a business, a deal and an event.
- **The Flutter site's own addresses** (`/article/<id>`,
  `/news/category/<id>`, `/restaurant/<id>`, `/businesses/category/<id>`,
  `/businesses/all`) answer with a 301 to the page that replaced them.
- **Article:** the byline (`credit`), the views count, Share as a menu
  with Copy link, the `ARTICLE_INLINE` campaign under the story, and the
  view counted (`record_article_view`, on the live build only, as business
  statistics are).
- **Smaller:** the phone listing's "Read More" opens the text in place; the
  real estate phone list says when a neighbourhood narrows it, with a way
  out, and keeps it through a search; the phone business page's Share sits
  in the corner (its slot was the app's heart); the business photo viewer
  swipes; the phone Restaurants page shows the booked campaigns instead of
  an empty panel with three still dots; one database client per page.
- Checked: SEO parity 992 of 992 on the production build after all of it.

Left as they are, for Harshit or the client to decide: the header menus are
WordPress's snapshot, not the panel's categories (the parity check holds
them to WordPress); WordPress's footer links to dozens of businesses and
categories, the new one to about twenty; "near me" ordering; the App Store
and Google Play badges link nowhere until the panel has the store addresses
(`store_url_ios`, `store_url_android`).

**WordPress's addresses, the Contact menus, search, filters, notifications — 9 Oct.**
Harshit, after clicking through the Next.js site: Contact did nothing,
the directory search only scrolled, every category had the same two
filters, the site should use WordPress's addresses, and the notifications
should be tested one kind at a time from added content.
- **Addresses.** Every WordPress address already answered (parity), but the
  site's own links went to the new names: `/businesses/` (WordPress
  `/business/`), `/restaurants/` (`/search-rest-modiin/`), `/realestate/`
  (`/search-apartments/`), `/shabbat/` (`/shabat-times-modiin/`), and the
  categories the panel files under an English slug — `health`,
  `sports-fitness`, `automotive` (WordPress `/business-cat/בריאות/` …), the
  seven trades WordPress had under `/professionals-cat/<Hebrew>/`, and
  `services` (`/professionals/`). One page at two addresses splits what
  Google knows. Now every link goes to the WordPress address and the new
  names answer with a 301 there, a search's `?` fields kept
  (`src/lib/routes.ts`, `next.config.ts`). Kept as they are, because
  WordPress had no such page: events, deals, the map, municipal, parks,
  community, and the categories the app added (shopping, beauty, pizza …).
- **Contact and Share menus** opened inside the card, which clipped them,
  and the next row covered the rest: nothing was seen. All of them —
  business cards, the home page, real estate, events, deals, articles, the
  business page — are drawn over the page now (`components/ui/Floating.tsx`),
  above the button when there is no room below. Checked on 11 page types.
- **Directory search** narrowed the grid below and scrolled to it, which
  read as "only scrolls". As on WordPress now: while typing, matching
  categories and businesses drop down as links; Search opens
  `/search/?q=` (WordPress's form opened `/?s=`).
- **Category filters.** WordPress's category pages had none; its
  restaurant search had cuisine, kosher, delivery and rating; the Flutter
  site had Kosher and Delivery on every category. Now each list offers its
  own sub-categories (cuisines, trades …), kosher, delivery and rating only
  where a business in it has them, a search box and a sort — on the
  desktop over the grid, on a phone in the sheet. Health shows its two
  sub-categories and the sort, no Kosher or Delivery.
- **Notifications, end to end:** see LAUNCH_TEST.md. Done without reaching
  anyone else: each test item was published as the panel does, and the
  notification the database queued for it (to everyone, in 5 minutes) was
  at once set to one test device (`audience_type = 'device'`) and sent;
  the script cancels it if that fails, and switches "send a notification"
  off before deleting (an update with it on queues a new one). Found and
  fixed: the redirect from `/article/<id>` (the automatic article
  notification's link) dropped `?push=`, so an open was not counted; a
  notification arriving with a page open showed nothing (Firebase leaves it
  to the page) — an in-page banner now, as the Flutter site's; a step
  competition's notification leads to `/steps`, which had no page — a
  read-only one now (the competition, the banners, "the step counter is in
  the app").
- **For launch:** the `push-dispatch` function's `SITE_URL` still points at
  the Flutter server (https://45-93-94-49.sslip.io); notifications clicked
  in a browser open there until it is the new site's address.
- Parity after all of it: 987 of 992. The 5 others are businesses the
  client closed in the panel on 8 Oct after the snapshot (טקומי מע״ר, מונדו,
  טיקי פוקי, סיני בוטיק דגים, חומוסיית עטייה): their WordPress addresses now
  say "not listed" with a 404. Whether a closed business keeps a page for
  Google is his decision. (Supabase was unreachable for about five minutes
  during the run; the pages that timed out then answer in under 0.1 s.)

**Google's bill for maps and places — 9 Oct.** Where it comes from: the
websites' maps (Map Tiles API, billed per tile) and Google's details for a
place (Places API: hours on a business page, a car park's details and
photos, billed per request). The app's maps on Android and iOS are Google's
mobile SDK, which Google does not charge per map. Done:
- **Tiles reused:** both websites kept a new tile session per visit, so
  every tile had a new address and nothing came from the browser's cache;
  the session is kept in the browser for its life (about two weeks), with
  its credit (one call fewer).
- **Fewer tiles:** maps stay around Modi'in (bounds) and load tiles when a
  pan or zoom ends, not during it; the new site's maps are drawn only when
  they come near the screen (the ones at the foot of a business, listing or
  event page loaded for every visit).
- **Searches debounced:** the map pages re-framed the map — new tiles — on
  every letter typed; now when typing pauses. The events browser re-framed
  on any render (its pins were made afresh); now only on new results. The
  panel's tables queried the database on every letter; now once typing
  pauses (one change in AdminTableNotifier, 24 tables).
- **Places:** opening hours are asked for when that part of the page is
  reached; a car park shows four Google photos at most, each fetched as it
  scrolls into view. Google's terms allow keeping a place's ID, not its
  details, so nothing is cached on our side.
- **For the client, in Google Cloud:** a daily quota on Map Tiles API and
  Places API (New) — a hard stop instead of a larger bill — and a budget
  alert. Only he (or someone on the project) can set them.

**Launch review, sorted with Harshit — 9 Oct.** What was done, from the
review of the whole project (the rest is in LAUNCH_RUNBOOK.md and on hold):
- **Play:** `CAMERA` and `READ_MEDIA_IMAGES` removed (every photo is picked
  from the gallery, through the system's picker); the iOS camera text too.
- **iOS:** the privacy manifest is in the build now (it was never added to
  the Xcode project), with the data the app sends — steps, user ID, user
  content, push token, view counts; Hebrew as an app language with the
  permission prompts in Hebrew; `tool/build_ios.sh` compiles in the Places
  key from `.env.local`. Built without signing: both are in the app.
- **Migration 00075 (written, not applied):** a deal or a job only for an
  active business, and shown only while it is active (an owner's rights came
  with a pending or closed business); only the panel deletes a business; an
  edited review goes back to pending; a comment cannot be moved and its new
  text is approved as a new one. Read against the live policies first: an
  owner cannot approve their own business (the review had it wrong).
- **Sign-up confirmation** was already on (`mailer_autoconfirm` false).
- **Sample content:** `tool/remove_seed_remote.py` lists and, with
  `--apply`, removes seed_remote.sql's 19 businesses, 10 articles and 10
  events; nothing points at them. `tool/tmp_admin.py --list/--purge`: none
  left. `seed_sample_content.py --undo` already restores a field only while
  it holds the script's value.
- **Steps:** saved when the app goes to the background or closes, the
  moment a goal is reached (10,000 a day, or the challenge's), when the
  Steps screen opens, and every half hour while open — not on a clock.
- **The site:** a failed database read fails the page (500, "הדף לא זמין
  כרגע", the last good copy from nginx) instead of drawing "no results" with
  200 or "not found" with 404 — in one place, lib/supabase.ts; the footer,
  the menus and the store links still degrade quietly. The sitemap reads past
  the 1,000-row cut; the event lists ask only from yesterday on.

**Keeping Supabase's load down — 9 Oct, after the restriction.** The
project moved from Nano to Micro (Harshit). An hour later the database
had spent about 15 s on queries in all (most of it the dashboard's own),
with almost no traffic: the CPU readings then were Supabase's own work
after the resize (a backup ran). What grows worst with use, from a review
of the app, the site and the database, and what was done:
- **Photos (app, Flutter site, panel):** `sizedPhotoUrl` returns the
  original now, not Supabase's resized copy — no more transformations;
  `NetworkPhoto` decodes it at the size it is drawn. Egress grows (the
  originals are larger) against a quota at 1%. The push sender's one
  picture per campaign still resizes — a handful a month.
- **Step counter:** saves every 5 minutes and when the app is hidden (was
  every minute); after a save only the person's own figures are read
  again, the rankings and the challenge at most every 15 minutes (were six
  lists after every save); a failed save is retried.
- **News:** the list reads the card columns only, a thousand rows at a time
  (was every column of every article — 1.8 MB of bodies — on each open and
  return); search reads the card columns, 30 at most.
- **Migration 00074 (written, not applied):** an index for the leaderboards'
  date filter; `my_conversations` by its indexes (was a scan of every
  conversation on each return to the app); two indexes for lookups made on
  writes; the article notification trigger only on the columns it reads (a
  view no longer runs it); a week of pg_cron history kept.
- **The new site:** redirects are relative (they were built from the
  server's own address, 127.0.0.1, behind nginx); the image optimiser
  makes one quality and resizes our storage's files only; robots.txt
  follows SEO_LIVE at run time; `deploy/next/cache.conf` and `proxy.conf`
  give nginx a one-minute page cache per language (stale copies served
  while the site or the database fails), a photo cache, and per-visitor
  request limits — to install with the site, `nginx -t` first.
- Still to decide or do (the review): the security points (owners of
  unapproved businesses can publish; sign-up unconfirmed), the data
  functions that read a failed query as "no rows", the launch items.

**The client's TestFlight notes — 9 Oct.** Four items, done in the app,
the panel and the new site:
- **"What Locals Are Saying" / "מה חושבים תושבי העיר?"** in place of
  "Reviews" on a business, a park and a neighbourhood: the tab, the section
  title and the rating cards. The tab label wraps to two lines.
- **The reviewer's photo, with their consent (migration 00076, applied).**
  Reviews and comments copied the author's profile photo without asking. Now
  `profiles.show_photo_on_posts` is null until asked, then yes or no, and
  the triggers copy the photo only on yes; the photos copied before were
  removed (3 reviews). The app asks once, the first time someone who has a
  profile photo sends a review; Settings → Account has "Show my photo"
  to change it. Without a photo the card shows the initials.
- **Photos in the review.** A review takes up to four photos (10 MB each),
  uploaded to `media/reviews/<author>/`; the database refuses photos from
  anyone else's folder, and a review whose photos change goes back to the
  queue, like new words. The panel's review queue shows them. The separate
  "Add photo" on the Photos tab was removed: the client wants photos sent
  with a review.
- **Cuisine cards cut:** the photo in a restaurant category card was drawn
  at its own width; it fills the card now.
Checked: the database rules with two throwaway residents (11 of 11); the
new site on localhost (desktop and phone); the app in the iOS simulator
(a test review with two photos and a consented avatar, the cuisine cards).
The test rows and files were deleted. Not checked by hand: picking a photo,
the consent question and the Settings switch — the simulator could not be
driven — so these wait for a phone.

**WordPress's SEO, social tags and keywords, against the new site — 13 Oct.**
- **Parity** (`tool/check_seo_parity.py`, a production build on localhost,
  `--workers 2` so Supabase serves it from the two-minute cache): 986 of
  992 pages the same — address, canonical, title, description, H1, menu.
  The 6 others: five businesses the client closed on 8 Oct (404 here —
  his call: leave them, or 301 each to its category in the panel's
  Redirects) and `/news/modiin-news-524/`, published on WordPress after the
  last import. The header, menus and footer (133 links) and one page of each
  kind (26) answer at 1440 and 390 px, with no console error and no
  sideways scroll. Supabase stayed healthy throughout.
- **Social tags (SMO):** Yoast's for every article, business, page and
  category, read from WordPress's REST API (`yoast_head_json`, 13 calls):
  no og:title or og:description differs from the SEO title and description
  anywhere, and no Twitter overrides exist — the site already sends the
  same. The share picture is the same file for 643 of 647 articles and 127
  of 128 businesses (the importers name a file by a hash of its WordPress
  address); the rest are the same pictures in another size.
- **Keywords:** WordPress shows none on its pages; Yoast's focus keyphrase
  lives only in its database. Read from an export of WordPress (signed in
  as the client's admin, Tools → Export; nothing changed there): 626
  articles and 205 businesses have one. Filled, only where the field was
  empty: `articles.focus_keyword` for 622 (the panel's Yoast checks read
  it; the site does not show it) and `businesses.meta_keywords` for 203
  (the business page's keywords tag). The rows filled are listed in
  `tool/seo/yoast_keywords_registry.json`, to undo by. Not taken: the 524th
  article (the freeze-day import brings it), two businesses deleted in
  WordPress, and one custom share image — a 169×300 thumbnail, smaller than
  the article's own picture.

**Ready to rank at launch: what Google reads beyond parity — 13 Oct.**
Harshit: the site must rank on Google once it is on the domain. Parity
keeps what WordPress had; this is what Google measures past it, read off a
production build with SEO_LIVE=1, as Googlebot and as a throttled phone
(4× CPU, slow 4G). Supabase kept healthy: one page of each kind, not a
crawl, and health checked before and after.
- **robots.txt shut out the restaurants page.** Its rules are prefixes, and
  `Disallow: /search` also matched `/search-rest-modiin/` — indexed on
  WordPress, Google's page for "מסעדות במודיעין". Each rule now ends in
  its slash (`/search/`, as WordPress had it); none of the sitemap's 1,143
  addresses is blocked.
- **Yoast's sitemaps answer.** WordPress's robots.txt named
  `/sitemap_index.xml`, which Search Console has on file, over ten lists
  (`news-sitemap.xml` …). Each, and their page-2 forms, is a 301 to
  `/sitemap.xml` (next.config.ts).
- **The sitemap** no longer lists `/search-apartments/` (WordPress's
  `noindex`: Search Console calls that an error), and now lists the
  events still to come (14) and the neighbourhoods (15), which were pages
  without an entry.
- **An article's author** in its NewsArticle data: the panel's credit
  where there is one (none of the 673 has one yet), else the site, its
  publisher. WordPress gave Google no article data at all.
- **Photos straight from Supabase.** Most cards outside the business pages
  sent the browser the original file: `/news/` on a phone loaded 12.5 MB of
  photos, the home page 6.5 MB, an article's own picture was a 1 MB PNG
  drawn 375 px wide. Every stored photo now goes through `ownPhoto` (the
  site's own resizer, cached by nginx), at about twice the size it is drawn
  — 1600 px for a page's main picture. Speed is part of Google's ranking,
  and each original now leaves Supabase once instead of once per visitor.
  The first card on the phone home page and the first top banner on
  Restaurants load at once, not lazily: each is the largest thing on the
  screen as the page opens. Measured, before → after (LCP, the moment the
  main content shows; Google's "good" is under 2.5 s): home 14.9 → 2.3 s,
  `/news/` 1.8 s (photos 12.5 MB → 1.1 MB), an article 1.5 s (photos
  3.4 MB → 56 KB), Restaurants 5.4 → 3.1 s — its largest element is a
  sample banner, which leaves with the sample content. No layout shift
  anywhere (CLS 0.002); every image has its alt text; one H1 a page.
- **Already right, left alone:** titles, descriptions and canonicals on
  www; a missing page is a real 404 with noindex; the nginx page cache is
  keyed on the language cookie, so Googlebot (no cookie) always gets
  Hebrew; events already name their organizer when a business publishes
  one.
- **Left for launch** (LAUNCH_RUNBOOK.md, F): how Search Console proves
  the site is the client's — WordPress carries no verification tag, so it
  is DNS, Google Analytics or a file; a Domain property (DNS) survives the
  move untouched. WordPress's `/feed/` (RSS) has no counterpart here.
  Three section pages have no description on WordPress or here (`/news/`,
  `/business-cat/restaurants/`, `/professionals/`): the client writes them
  in the panel's SEO fields if he wants one.

**The Next.js site on 45.93.94.49; the panel under /panel/ — 13 Oct
(Harshit: "move the Next.js site to 45 and remove the Flutter website").**
The server answers http://45.93.94.49 and https://45-93-94-49.sslip.io with
the Next.js site (service `modiin4u-site`, /srv/modiin4u-site, 127.0.0.1:3100
behind nginx, `deploy/next/`). The Flutter build could not simply go: the
admin panel is in it and the Next.js site has none — so it was rebuilt with
`--base-href /panel/` and is served from /var/www/modiin4u-panel/panel/
(`deploy/nginx/snippets/modiin4u-public.conf`); `/admin…` and `/login…` 301
there. The old root build and nginx files stay on the server for going back
(/var/www/modiin4u, /root/*.bak-20261013114039). Not `--live`: no statistics,
and robots.txt still disallows all until launch. The image library (sharp)
is per platform, so the server keeps its own Linux copy, which
deploy_site.sh no longer deletes. The server was reached with its password
(the deploy key is not on this Mac). Checked from outside: the site's pages,
the landing page with ad parameters, old article and business addresses
from notifications, the app-link files (JSON), photos, the panel's sign-in
and dashboard (a temporary admin, deleted), and a password reset from the
e-mail's link to "הסיסמה שלכם שונתה" (the test account's password restored).
Notification links to app-only screens (`/my-apartments`, `/business-events`,
`/jobs`) are 404 on the website; on a phone the app opens them.
Later the same day the panel moved to its own address,
**https://panel.45-93-94-49.sslip.io** (Let's Encrypt, renewing itself;
`deploy/nginx/https-panel.45-93-94-49.sslip.io.conf`, snippet
`modiin4u-admin.conf`): a build for the root, in /var/www/modiin4u-admin,
its front page sent to /admin, noindex. `/panel…`, `/admin…` and `/login…` on
the main addresses 301 there. Signed in there with a temporary admin
(deleted). Also that day:
- **The page cache served gzip to clients that had not asked for it**: Next.js
  compressed for the first visitor, nginx kept that copy and gave it to the
  next one whatever it accepted — a crawler without gzip read bytes, and the
  SEO check saw a home page with no title. nginx now asks Next.js for plain
  pages and compresses itself; requests marked `RSC` (Next's navigation data,
  at the page's own address) bypass the cache. Page cache emptied.
- **SEO against WordPress, on 45:** 985 of 992 the same. The rest: the five
  closed businesses' 301s (wanted) and article 524 (the freeze-day import).
  A crawl of 600 of the site's own links: none broken. Business keywords,
  NewsArticle / LocalBusiness / breadcrumbs, review stars (5.0 from 23 on the
  football academy) and the sharing tags are in the pages; Yoast's focus
  keyphrases are not printed, as Yoast never did.
- **The landing page's link preview:** a description and a 1200 × 630 image
  from its own hero (`public/web/app-landing/og_landing.jpg`). The Meta Pixel
  is the WordPress one (the client confirmed the ID), site-wide from launch;
  the landing page adds `StoreClick` on a store badge. Checked on a local
  build with SEO_LIVE=1: PageView, SubscribedButtonClick and StoreClick
  reached Meta (Meta drops headless browsers' visits as bots).
- **App links:** `assetlinks.json` lists the upload key besides the debug
  one; Play's app-signing key is still to add (from Play Console). Android 9
  on the OnePlus left the app's links unverified ("ask"): it verifies every
  claimed host at once, and `www` (WordPress) and `app.modiin4u.co.il` (no
  such address) fail. www passes after the switch; `app.` keeps failing
  until it exists or an app build stops claiming it.
- **Invitations from the app:** `site_url` was empty, so the app's invite
  links pointed at `app.modiin4u.co.il`, which does not exist; set to
  https://45-93-94-49.sslip.io (to www at launch). On the OnePlus: the app's
  Invite shares that link, the site shows the invitation, its "פתיחה
  באפליקציה" opens the app's invitation screen, and the link itself opens
  the app directly. The test group was deleted.

**What the app had and the website did not — 13 Oct (Harshit: "fix
everything").** Compared screen by screen; what accounts need stays the
app's. Built:
- **Job pages**, `/jobs/` and `/jobs/<id>/` (the 9 Oct "no job pages" is
  undone): the open jobs, each with what the business entered, its ways to
  apply that work from a browser (call, WhatsApp, e-mail — where it turned
  them on) and the form's "in the app" with the stores; JobPosting data for
  Google from those fields only; open jobs in the sitemap; Jobs in the phone
  home's shortcuts, as the app has. **Migration 00083** (run 13 Oct): `anon`
  may run `applied_to_job()` — every SELECT policy is checked, and that one
  failed the whole read for a visitor. Tested with a job made for it, whose
  "new job" announcement was made cancelled first so the trigger sent none;
  both deleted.
- **Near me**: a "קרוב אליי" button on the phone home's restaurants, deals and
  apartments rows sorts them by distance; every interactive map has "my
  location" and a blue dot (LeafletMap). Asked on the tap only, kept in the
  browser; https only, so not on the bare IP.
- **App-only addresses** that notifications use — `/my-apartments`,
  `/business-events`, `/business-deals`, `/business-jobs/…` — say it is in the
  app, with the stores, instead of "not found".
- The www and bare-domain nginx files for launch
  (`https-www.modiin4u.co.il.conf`, `https-modiin4u.co.il.conf`, the bare one
  301 to www), and `https-app.modiin4u.co.il.conf` serving the Next.js site
  (the app's job shares use that host).

**The Urban Profile's three steps on the website — 13 Oct (Harshit chose
"Add them to the website").** Until now the site signed in for Messages only
and the onboarding was the app's. Now `/urban-profile/1/`, `/2/`, `/3/` and
`/done/` (`components/urban/UrbanSteps.tsx`, `lib/urban.ts`): the app's
steps, texts and limits — a photo and a few words (160), 3 to 8 interests,
up to 5 places in order — each skippable, then the ready page: a username
made from the name if there is none, the link, Change, Copy, and "let other
residents see it". Saved with the resident's own session to the same rows
as the app (`profiles`, `profile_places`, a photo in `media/avatars/<id>/`).
The first sign-in on the site of a resident's account made from 9 Oct opens
step 1 once, as the app's UrbanProfileGate does (`urban_profile_seen_at`); a
business account (one that owns a business) has none. "My Urban Profile"
on Messages goes to the first step still missing, and one's own `/u/` page
has Edit. Still no sign-up on the site. Tested with an account made
confirmed through the admin API (so no e-mail and no welcome): sign-in
opened step 1, each step saved, a second sign-in went to Messages, and the
rows were as the app writes them; account, places and photo deleted after.

**uPress, looked at with Harshit — 13 Oct.** DNS is uPress's (ns1/ns2.upress.io);
the zone: A `@`, `www`, `mail`, `smtp`, `pop`, `ftp` → 185.108.148.183, MX
mail, TXT `google-site-verification` (how Search Console is verified — keep
it), TXT SPF; TTL one hour. No mailboxes (0 e-mail accounts; ports 25 and
993 closed), no domain aliases, no server redirects, no `.htaccess` in the
root (nginx); the root holds WordPress's files and a robots.txt that is
Yoast's (the new site's live robots.txt already blocks `/search/`). On launch
day: A `@` and `www` → 45.93.94.49, add A `app` (and `panel`, once decided);
lower the TTL the day before. The hosting package also carries three other
sites (modiinadlan, kosherz, digitalix).
- **The five closed businesses** now 301 to their Yoast primary category
  (panel Redirects; e.g. מונדו → `/business-cat/אוכל-ביתי/`), and the sitemap
  leaves them out. Checked on a production build. Seen: the first request
  after a restart, before the redirect list is read, answers 404 once
  (`site/src/lib/redirects.ts`) — not changed here.
- **Sign-up e-mails** go through Brevo from `modiin4uoffice@gmail.com`. A
  Gmail address sent from Brevo's servers fails the Gmail domain's checks, so
  more of them land in spam; a sender on the domain (e.g.
  `no-reply@modiin4u.co.il`, authenticated in Brevo with its DKIM and SPF
  records in uPress's DNS) would not. **Done 13 Oct:** modiin4u.co.il is a
  Brevo domain — `brevo-code` TXT on the root, CNAMEs
  `brevo1`/`brevo2._domainkey`, and a DMARC TXT `_dmarc` (`p=none`, reports
  to Brevo); SPF unchanged, Brevo did not ask for it. Supabase's SMTP sender
  is `no-reply@modiin4u.co.il`, "Modiin4U - מודיעין בשבילך". The address has
  no mailbox: replies bounce, and Brevo's own sender check (a code sent to it)
  is left undone — Supabase's mail through Brevo's SMTP goes out without it
  (a test sign-up, deleted after). uPress mailboxes and forwards live at
  Inbox.co.il; not opened. While the records were added, the A records for
  @, mail, ftp and pop went missing from the zone — cause not established (a
  delete in Manage DNS, or uPress republishing without records it manages
  itself); they were re-added in Manage DNS the same afternoon.

**The app's landing page — 13 Oct (Kamal's design, Figma "App Landing Page").**
Built on the Next.js site at `/landing-page/` (`site/src/app/(landing)/landing-page/`,
`components/landing/AppLanding.tsx`), outside the (site) group: it has its own
bar (Home, Features, Screenshots, Contact Us, Download App) instead of the
site's header; the site's own footer follows. The client (13 Oct): people
reach it "just from ads" — so nothing on the site links to it, it stays
`noindex` and out of the sitemap, and the ads point at
`https://www.modiin4u.co.il/landing-page/` once the Next.js site is live there
(the address Harshit chose, 13 Oct). The badges link to the panel's `store_url_ios` /
`store_url_android`, empty until the apps are approved, so they are not links
yet. The design is English only; the Hebrew lines are ours, to be checked by
the client. The design is drawn at 1920 only; below 1100 the sections stack, the bar's
links move into a menu button, the strip starts with the main phone and
swipes a screen at a time. The Google Play link (`store_url_android`) was
set in the panel's settings on 13 Oct, while the app is still in review, so
the buttons work the day it is published; the App Store link waits for the
app's Apple ID.
Its images are in `public/web/app-landing/` (screens as WebP, 640 wide); the
strip's screenshots show the designer's sample content (a chat, jobs,
"Urban Plate Kitchen & Bar"), not the directory's.

**The Meta Pixel — 13 Oct.** The client made a pixel in his Meta Events
Manager for the ads (ID 1111528234569898). It is in `ANALYTICS.metaPixel`
and loads with GA4, Clarity and Hotjar in `chrome/Analytics.tsx`, so on
every page and only with `SEO_LIVE=1`: nothing is counted until launch,
the landing page included. Browser pixel only — no automatic advanced
matching (it reads what people type into forms; his decision, not ours) and
no Conversions API (Meta offered a paid partner, Madgicx, for it). Checked
locally: the pixel is in the page with `SEO_LIVE=1` and absent without it.

**WordPress's real reviews and image alt texts — 13 Oct (Harshit's go-ahead).**
- **Reviews.** WordPress's JetReviews plugin held 130 real ratings on 59
  businesses (2024–2026; stars only — none has text; 118 of them five
  stars), never imported: the site showed the sample reviews instead. Read
  from the plugin's public list (one call per business, e-mails dropped)
  and added as approved, with their dates and the reviewers' names as
  WordPress showed them, under one system account
  (`wordpress-reviews@modiin4u.co.il`, never signed in to — a review needs
  an author). The ratings recount from them (`sync_business_rating`); the
  business page's AggregateRating carries them (e.g. 5.0 from 23, 5.0 from
  19). The 41 sample reviews are hidden, not deleted. The notifications
  this set off (owners' "new review", the sample accounts' "hidden") were
  removed in the same transaction. Listed in
  `tool/seo/wp_reviews_registry.json`, to undo by.
- **Privacy, on WordPress:** that plugin's public list returns each
  reviewer's e-mail to anyone; it stops with WordPress.
- **Alt texts.** 641 WordPress images have one; 119 are our gallery photos
  (matched by the importers' hash of the WordPress address) and were empty
  here — filled (`media.alt_text`, `tool/seo/wp_alt_text_registry.json`).
  The business gallery and its photo viewer now draw them; a photo without
  one is described by the business's name, not left empty.
- **Redirects after a failed read.** The site reads the panel's redirects
  every 5 minutes; when the first read failed it went without them for those
  5 minutes. Now, until a list has loaded, it tries again after 15 seconds;
  once it has one, a failed read keeps the old list.
- Supabase stayed healthy before and after each write.

**Every decision reaches the person — 12 Oct (migration 00082, run with
Harshit's go-ahead).** "When we get the confirmation e-mail or anything, we
need to send a notification for approved or declined — all things." Already
told before: a review, a reply or a photo approved; a business approved; a
promotion approved or declined; an application's status; an event published;
a report answered; a listing expired. Added, each to the person it is about:
a welcome when the e-mail is confirmed (the bell shows it at their first
sign-in — no device is registered before); a review not approved, or hidden
after being shown; a comment on an article published; any comment not
approved or hidden; a listing approved or not; a business not approved, or
suspended after being live; a business's event not approved. Only the
panel's decisions: someone withdrawing their own content is not told.
Tested with throwaway accounts, 12 of 12; every alert to the team or to
residents the test set off was cancelled, none reached a real person.

**The password-reset page** (where the e-mail's link opens) said "changed"
in a passing toast and went to the site's home. It now ends the link's
session and says "Your password has been changed — go back to the app and
sign in with your new password" (`auth/widgets/password_changed_view.dart`,
desktop and phone widths). Live with the next Flutter web deploy.

**On the Samsung, 12 Oct:** Restaurants' banner swipes between the panel's
RESTAURANTS_TOP banners with the dots following; the restaurants list puts
the places with a cover photo first.

**The client's TestFlight notes, 9–11 Oct — fixed 12 Oct.**
- **Share did nothing on his iPhone** (article; the step group's Invite):
  iOS 26 presents the share sheet from a point on the screen, and share_plus
  refuses a share without one. Every share now goes through
  `shared/share_text.dart`, anchored at the button tapped (nine places).
- **Hebrew search** missed "נאיתאי" typed "נאי תאי", and "אנג׳ל" typed with
  an apostrophe: words are joined by a wildcard and geresh/gershayim match
  any one character (`shared/search_text.dart`) — in the database searches
  and the phone's in-memory ones.
- **Restaurants' banner "does not scroll":** it was a blue placeholder with
  three dots that never moved. It is now the panel's RESTAURANTS_TOP slot,
  swiped like Deals'; with nothing booked, nothing is drawn.
- **Category lists:** a business without a cover photo goes to the foot of
  its list (a running promotion still first).
- **Business page:** the logo fills its circle (no white ring); the reviews
  tab is "מה חושבים / תושבי העיר?" on two centred lines. The Urban Profile
  card's photo has no white ring. **Profile** scrolls as one page — the
  header no longer stands still over the content.
- **Writing a review** opens a sheet (`businesses/widgets/review_composer
  .dart`), "a funner UX, like Google's": the place and who writes, large
  stars with their word, one-tap phrases (praise from four stars, what to
  improve below), the text with a nudge to say more, photos, and a thank-you.
  The photo question, uploads and approval are as before.
- **A business publishes events (migration 00081, run 12 Oct):** My Events in
  the business menu, Create Event in Create Deal's design (image, name, one
  line, description, date and times, place and address from the business,
  free or price, ticket link). Each waits for the panel (Events → Pending →
  Publish); an edit to a published one goes back to the queue; the owner
  may withdraw one (reversible), not delete it. The team is told of one
  waiting, the owner when it is published.
- Tested: 17 database checks for 00081; on the Samsung — Profile scrolling,
  the logo and the tab, share, the review sheet (tags, star change, posting
  to a throwaway business, the thank-you), My Events → Create Event → pending
  in the list. The search was checked against the live names. Every team
  push the tests made was cancelled before sending (0 sent). Not seen on an
  iPhone: the share sheet's anchor — the next TestFlight build.
- **The same notes on the Next.js site — 13 Oct.** Every note was tested on
  the site at 1440 and 390 px; five had the app's fault there too and are
  fixed as in the app:
  - **Hebrew search:** `site/src/lib/search-text.ts` is the app's
    search_text.dart — the site search in the database (words joined by a
    wildcard, a quote mark matching any one character) and every list
    filtered on the page (directory, categories, the three maps, the city
    map, events, parks, municipal places and services, apartments), which
    now ignore spaces and quote marks, field by field.
  - **No picture, at the foot:** the directory's list (every category and
    Restaurants) and the home page's rows, a running promotion still first.
    "No picture" is the site's: no cover and no sharing image.
  - **The logo fills its circle** on the business page, phone and desktop,
    with no white ring or margin; **the reviews tab** on two centred lines;
    **the Urban Profile photo** without its white ring, a soft shadow
    instead.
  Checked on a production build: "נאי תאי" and "אנג'ל" found in the site
  search, the directory, the restaurants category and the restaurants map;
  the restaurants category opening on photos; the logo, the tab and the
  Urban Profile (signed in as a temporary account, deleted after) looked
  at. The rest were already right on the site or are app-only: the share
  menu, Restaurants' banner and cuisine cards, the "What Locals Are Saying"
  label, the reviewer's photo with consent, the invitation page. A review's
  photos were not seen — no published review has any yet.

**After App Review's rejection — 14 Oct.** Apple turned the iPhone app down
on 5.1.1(v) (account deletion), 1.2 (user content) and 5.1.1(ix) (the
developer account must be an organization's — with Apple Support, case
102996117461, nothing to do in code). Deletion was moved into Profile and
Report with "hide it now" added the same day. What 1.2 still lacked:
- **Block a person, not only a conversation.** "Block" sits beside Report
  under someone else's article comment, business review and reply to a
  review (app only, where there are accounts). After asking, everything
  that person wrote leaves this phone's comments and reviews at once, and a
  report on them (`reports`, entity_type `user`, reason `other`) reaches
  the panel's Reports, whose "User" filter already existed; the first one
  notifies the moderators (00064). The list is kept on the phone, like
  hidden content — no migration — so it does not follow the person to
  another device. Profile → Blocked users lists them, with Unblock; the
  block dialog says so. Listings are left out: their posters are often
  agents, and a listing already has Report and hide.
- **A box to tick on the app's sign-in.** The Terms of Use (EULA) and
  Privacy Policy are agreed to before Sign In, as at sign-up; Sign In says
  so until the box is ticked. The website's `/login` is the panel's and
  keeps its line.
- **The terms themselves** were already the client's: the `terms` page
  (panel → עמודי מידע, updated 14 Oct) carries the EULA, zero tolerance,
  reporting, blocking and the 24-hour review. Nothing was written into it.
- **A bug in the hide-after-report change:** once a review was hidden, the
  list below it took its replies, Reply and Report from the wrong review
  (it mixed the filtered list's index with the full list). Replies to a
  review are now filtered too; before, hiding a reported reply did nothing.
- **App Review's demo account:** `appreview@modiin4u.co.il` ("App Review", a
  resident, Urban Profile prompt already marked seen), made 14 Oct for the
  reply to Apple; the password is in that reply, not here. Not one of the
  temporary test accounts — it stays until the app is approved, then goes.

**Web notifications on www — 15 Oct.** Harshit: "the notifications in the
web are not working". They were: the sender went out on time and Firebase
accepted the site's key from www. What was missing was a browser: a
browser's "allow notifications" belongs to the address, and since the move
not one had been turned on at www.modiin4u.co.il (push_devices held one web
row, the 9 Oct localhost test). On www, Turn on → token from Firebase →
`register_push_device` takes ~10 s on a slow line. Tested end to end with a
throwaway business owner, its business (active, noindex, no "new business"
announcement) and a job inserted as the app would: `on_job_change` queued
"משרה חדשה", a watcher narrowed it to Harshit's browser alone (a new job
otherwise goes to every device with jobs on), the dispatcher sent it at its
minute (1 accepted), and it showed on his Mac. Job, business, account, the
cancelled welcome and the campaigns deleted after; his browser's row kept.
The bell's list (`push_feed`, sent to this browser in the last 60 days)
was empty after that only because the cleanup deleted the campaign: a
second one sent to his browser alone ("Notification test", kept) showed
on the Mac and on /notifications/.
Each visitor turns notifications on at www once (the bell or
/notifications/). Still to change: `notificationImage()` in push-dispatch
asks Supabase's `/render/image` for each notification's picture — the
transformations quota the site was moved off on 9 Oct.

**"Coming soon" anywhere, and the lawyer's two documents — 15 Oct.**
- **"The content of this page will be published soon"** (site:
  `components/info/InfoPage.tsx`; app: `sitePageComingSoon`, the
  site_pages screens) can only show on the five information pages, when
  the page is unpublished or empty in both languages. Checked live in
  Hebrew and English: only About showed it, now filled (below). Terms,
  Privacy, Accessibility and Delete account have content; a page written in
  one language shows that one to readers of the other, on the site and in
  the app alike.
- **The Word files** ("מדיניות פרטיות…" and "תקנון ותנאי שימוש…", 5 Oct, in
  the repo's root and Downloads) against the live rows, word by word: every
  publishable paragraph is live. Not live, as decided on 8 Oct: the
  "נספחים פנימיים – לא לפרסום", the lawyer's bracketed notes and
  placeholders (filled with the client's details), and Privacy's rows for
  services the app does not use. The Terms row also carries the EULA and
  zero-tolerance sections added for Apple on the 14th, and an English
  version (Privacy has none). The app reads the same rows.
- **The municipal "בקרוב" (Coming soon)** is another label: the app's
  tiles show it only without a destination, and all nine have one now
  (parking, Shabbat, institutions, health, education, transport,
  emergency, parks, forms) — the comment above `_servicesFor` in
  `municipal_screen.dart` saying eight have none is out of date. On the
  site none of the nine municipal pages says "coming soon"; `/parking/`
  would only with no car parks (26 active). Data behind them: 26 car
  parks, 70 parks, 472 municipal places.

**About Us, from WordPress — 15 Oct (Harshit: "scrap from the wordpress").**
`/about/` was the only page still saying "the content of this page will be
published soon" (site and app; every other information page has text in at
least one language, which both fall back to). WordPress has no About page;
its about text is the "מודיעין בשבילך" block every page carries (the
introduction, news / business index / community, and the closing line).
That text, word for word, is now `site_pages.about.body_he`, published; the
three points as a list. No English — not translated; English readers see the
Hebrew until the client writes one in the panel (עמודי מידע). Written only
if the page was still empty and unpublished; undo: empty it and unpublish.

**app.modiin4u.co.il — 15 Oct.** The address both apps claim for their
links (AndroidManifest's intent filter, Runner.entitlements), and Android
verifies every claimed host or none — so www links could not open the app
until this one answered. uPress served the record overnight; https by
`tool/enable_domain.sh` (certificate to 13 Jan 2027). It now proves
ownership and nothing else: the two app-link files are served from the
site's public folder (all three Android keys, the iOS app ID), and every
other address 301s to the same page on www, path and query kept — one copy
of the site for Google; a phone with the app opens it without fetching the
page. `enable_domain.sh`'s last check expects a 200 from the site there and
reports the 301s as FAILED; that is this change, not a fault.

**The phone site after the client's check — 15 Oct.** Nitai, the evening
after the launch: the home page and footer "don't display very well" on
the phone, and the bottom menu's buttons "are not working properly".
Checked on the live site as an iPhone (390 and 360 wide), 25 pages:
- **The bottom menu.** Home did nothing on almost every page: PersonaAI's
  widget now wraps its (hidden) button in `#personaai-btn-wrap`, an
  invisible 60 × 60 box fixed bottom right — over the Home tab in Hebrew —
  which took the tap. Hidden with the rest of the widget's own chrome in
  globals.css; the "Ask" buttons still open the chat (checked). The other
  tabs worked but showed nothing for 2–10 s after a tap: Next.js keeps the
  old page until the new one arrives. Now the tapped tab lights at once
  (MobileTabBar) and a thin bar runs along the top for any link to another
  page of the site until it lands (`NavProgress`, a client component in the
  root layout — no `loading.tsx`, so the HTML Google reads is unchanged).
  Live: every tab answers with the bar and the highlight within 0.15 s, the
  page in 0.4–3 s from India, Home free on every page tried.
- **The footer** was the desktop's columns stacked: ~2,400 px on a phone,
  longer than the home page. On the phone now: contact, socials, the three
  link groups as sections that open on a tap (two columns inside), the
  badges side by side, a smaller logo, the legal line centred — 982 px. The
  desktop footer is unchanged; both read the same link lists, and the links
  are in the page either way.
- **No other fault** on the 25 pages: no sideways scroll, no broken
  picture, no page error. The home page is short on the phone because its
  deals, events and apartments rows draw only when they have something, and
  the sample content that filled them went on the 14th. A local build can
  serve its fetch cache from an earlier build once (it showed the
  accessibility page "coming soon" and the removed sample banners): a
  check of a local build needs a second load.

**PageSpeed on the live domain, and redirects after a restart — 15 Oct.**
- **PageSpeed Insights, phone** (pagespeed.web.dev; the API's free quota was
  spent): home 81 (LCP 3.5 s), an article 65 (6.8 s), `/search-rest-modiin/`
  64 (13.2 s). Google's real-visitor data for the domain passes (LCP 2.2 s)
  but is 28 days, mostly WordPress's. Restaurants' largest picture, the
  first card, was lazy, so it was fetched last; it is now fetched at once
  and first (`Photo`'s `priority`). An article's picture went to a phone at
  1200 px; it now offers 800/1200/1600 (`ownPhotoSet`) and a phone takes
  800. The phone home's first restaurant card asks to come first. The rest
  of what PageSpeed lists is third parties' caching (PersonaAI, Meta,
  Hotjar) and Next's own CSS and scripts. Not yet measured live — needs the
  deploy.
- **Redirects after a restart.** The first request after a restart waits
  for the panel's redirects, but when that read fails (5 s) a closed
  business's address fell through to its 404, which nginx keeps a minute.
  The build now carries the list as it stood (`scripts/sync-data.mjs` →
  `src/data/redirects.json`, 9 rows), which answers until the live list is
  read. Checked with the live read pointed at a dead address: still 301.
- **"Failed reads draw no rows"** (9 Oct) was already settled the same day
  in lib/supabase.ts: every server read throws, the page is a 500 and nginx
  serves the last good copy. The reads that still catch — banners, the site
  notice, a neighbourhood's rating, the forms link — draw nothing on
  purpose.
- **Points and levels** are not wanted (the client, 15 Oct): struck from
  item 42.
- **Google's hours for the businesses with none** (`tool/link_business_google.py
  --apply`, Harshit's go-ahead). A scripts-only key, `GOOGLE_PLACES_SERVER_KEY`
  in .env.local — Places API (New) only, limited to this Mac's address
  (115.246.126.178; it stops working if that changes). Of 61 active
  businesses with no hours: 24 matched, 36 unsure, 1 not on Google. Two of the
  24 cleared again as doubtful — אלדד נונה (matched only on "טכנאי מקררים",
  no pin of ours to compare) and צ'יטה שופס (Google's place is the DHL counter
  in it) — so 22 linked, all in `tool/business_google_registry.json` for
  `--undo`. Checked live: הוט סינמה shows Google's week. Left to the client
  in the panel: the near misses (בון תור, בית הכרם, Japan Japan and Root&Bloom,
  whose pins may be wrong); the rest of the unsure list is mostly
  `seed_remote.sql`'s invented businesses, which Google does not know.
- **Deployed** (`274c94c`, `tool/deploy_site.sh --live`; the server reached
  with KAMATERA_SERVER_PASSWORD through an askpass helper — the deploy key is
  still not on this Mac). Live: pages 200, a closed business 301s, the
  article's `srcSet`. PageSpeed (phone) afterwards swings run to run on the
  same code — Restaurants LCP 3.7 s, then 11.9 s; the article 5.8 s, then
  12.5 s — while its 47 KB photo comes from nginx's cache in about a second.
  Not settled; the next look is PageSpeed's LCP breakdown (load delay against
  render delay). The deploy's `rsync --delete` empties Next's own data and
  image caches on the server (`.next/cache` was 3.5 MB after it), so the
  first visits after every deploy rebuild them.

**The panel, clicked through on panel.modiin4u.co.il — 15 Oct (Harshit: "test
the panel").** A temporary admin and a local Playwright harness reading its
credentials from the file (never typed into a tool call); Flutter's
accessibility tree to find the controls. Every test row was named QATEST, and a
watcher cancelled every 2 s any queued notification about a QATEST row — it
caught one ("עסק חדש בעיר", queued by approving the test business). Results in
LAUNCH_TEST.md (client section). Afterwards every test row, the 34 log rows,
the test photo in storage, four statistics rows from our own visits (Hot
Cinema, קפה רומי) and the admin were deleted; the only notification sent in
the window was a real resident's welcome.
- **Fine, by design:** Trash's Restore puts an item back as it was before
  removal (a cancelled published event comes back published); restoring a
  closed business leaves `closed_at` set — nothing reads it but the "new
  business" notification, which then is not sent again.
- **Found:** signing in on the panel's address lands on the old website's home
  (`/`), not `/admin`; the panel's dates follow the browser's clock — a
  campaign's end day saved from India ends at 23:59 India (18:29 UTC), a
  challenge's dates are stored at UTC midnight (02:00 in Israel); a suspended
  business "ללללחחח ללללחחח" heads the businesses list (someone's test row —
  not ours, left).
- **Fixed and deployed the same day** (`tool/deploy_web.sh`): in the web
  build `/` now redirects to `/admin` (app_router.dart) — the build is only
  the panel since 13 Oct — so signing in lands on the dashboard; the gate's
  "back to the home page" opens www instead. Every date the panel saves or
  shows is Israel's clock (`core/time/israel_time.dart`, Israel's summer-time
  rule written out, tested in test/israel_time_test.dart): campaigns, push
  schedules, deals, articles' publish time, challenges (start at Israel
  midnight, end 23:59:59), home-builder blocks, business promotions. Checked
  from a browser in India's time zone on a local build: a push picked for
  1/1/2027 11:33 stored 09:33 UTC and reopened at 11:33; a challenge for
  1–28 Feb 2027 stored 31 Jan 22:00 to 28 Feb 21:59:59 UTC; a campaign ending
  14 Oct stored 20:59 UTC (was 18:29). Test rows deleted. Each temporary admin
  also gets the 00082 welcome push (to that account only, 0 sent) — three
  today, left in push_campaigns.
- **Not covered:** the business menu editor (its name field would not take
  input from the harness), "send now", a running challenge, a banner drawn in a
  visible slot (each would reach real people), deal claims and review
  moderation (tested 5–7 Oct), the client's own sign-in and forgot password.

**The rest of LAUNCH_TEST.md on the OnePlus 6T and the live site — 15 Oct
(Harshit: "test them now"; real people only through this phone, his choice).**
Results line by line in LAUNCH_TEST.md. How: the installed build (1.0.0+4, 14
Oct) driven over adb; pushes to this one device as `audience_type = device`
(the panel has no single-device audience, so its "Send now" was not pressed);
a challenge running ~5 minutes with its notification off, then ended; a
temporary resident (made confirmed through the admin API, password in a file,
typed from it), deleted at the end from the app's own Delete account. The
website by a separate read-only browser run with the statistics and analytics
calls blocked. Removed after: the challenge, the four device pushes, the
phone's six statistics rows, and the "welcome" pushes each temporary account
had queued (0 sent; one per temporary admin or resident — **every temporary
account makes one**, tmp_admin.py does not remove it). Left: another
session's web-push test and older statistics rows from this phone (5–8 Oct).
New faults found, none fixed here: Home's news cards in UTC; category counts
include closed businesses; Hebrew hours backwards in the English app; the
neighbourhood picker offers switched-off neighbourhoods; the side menu's
"עריכה" opens the job CV; this build has no Terms box at sign-in (added
after it); on the site the phone drawer's last link under the tab bar,
`/terms/` showing raw `**`, a broken phone link (אודי ויפ), the phone's
"ניווט" going to Waze.

**Those faults fixed — 15 Oct (Harshit: "fix all, and test").** App (a debug
build on the OnePlus, each checked there): Home's news cards `.toLocal()`;
category counts only active `kind = business` rows in active categories
(Restaurants 56 = 56, Asian 5 = 5); WordPress hours lines through
`features/businesses/hours_text.dart` — a space after the day, each time
range isolated left to right (test/hours_text_test.dart); the neighbourhood
picker active only; the side menu's Edit → Edit Profile for a resident (the
CV stays under Jobs); "No reviews yet" centred. The lead story, app and site:
a featured story leads only within 14 days of the newest (two featured
August samples led until now) — the client's featuring still wins while it
is news. Site (deployed, checked live): the ☰ drawer ends clear of the tab
bar; info pages draw `**bold**` and `---` as the app does (SitePageBody.tsx);
phone and WhatsApp links through `lib/contact.ts`, which strips bidi marks
(five businesses had them; short numbers like 106 and *3304 dial); the phone
"ניווט" and the municipal places go to Google Maps directions, hidden without
an address; English menus take a category's `name_en` (old WordPress slugs
mapped in `lib/old-slugs.ts`), Hebrew kept where there is none and in Hebrew
mode unchanged (60 of 60 menu addresses the same on a local build); the
desktop "No reviews yet" centred. Left: the one-off English "page not
available" (no error logged; not reproduced); stored data for the client —
אודי ויפ's number "5220719050", סבן-אקספרס's leading colon, a "נסעדה" typo.
During the site work a mistaken `check_seo_parity.py --help` crawled 45 for
~2 minutes (8 at a time) before it was stopped; Supabase was healthy after.

**The launch screen showed the old icon — 15 Oct.** The app icons were
replaced on 8 Oct afternoon (5302d0a: Android's mipmaps from
`ic_launcher-playstore.png`, iOS's AppIcon set), but the launch-screen logos
had been made that morning from the old `assets/images/app_icon.png` (the
glowing badge), and nothing remade them. Now `app_icon.png` is the new icon
(from iOS's 1024, flattened on its blue), `splash_logo.png` and
`splash_logo_android12.png` are remade from it to the same layout (512 with
rounded corners; 540 on a 1152 canvas for Android 12), and
`dart run flutter_native_splash:create` regenerated Android's and iOS's
launch images — its web and Info.plist changes reverted, as on 8 Oct. Checked
on the OnePlus. **iOS had lost its launch logo altogether:**
`Assets.xcassets/LaunchImage.imageset`, which LaunchScreen.storyboard names,
was added on 8 Oct (4cceeb8) and deleted with the Next.js commit (4eb8ea9),
so iPhone builds since showed an empty navy screen; it is back, to commit.

**The panel laid out as the PersonaAI CRM — 16 Oct (branch
`feature/admin-redesign`; Harshit: "the visual structure and layout of
this, not the colours").** The reference is the CRM screens in PersonaAI's
Figma file (H7j1C60jDRfzJPlZvQwbGo, page Website, bottom row: Overview,
Leads, Tasks, Project Management, Project Detail, Team). Modiin4u's blue
stays; the layout is theirs:

- **The frame.** A white sidebar with the logo, a search for a section
  (Ctrl/⌘K, Enter opens the first match), the six headings and a soft tint
  on the open section; it folds to a rail of icons. The section and the
  fold are kept on the browser, and the sidebar scrolls to the open section
  after a reload or a search. Below 800 px it is a drawer. The top bar is a
  breadcrumb, View site, HE/EN, settings and the admin's menu (a MenuAnchor:
  the popup opened outside the panel's direction and was right to left in
  English). A section comes in with a short fade.
- **Every list page** (the 32 that use `AdminListToolbar`) opens with the
  section's title large and its count beside it, the main button at the far
  end, the status filters as underlined tabs and the search beside them. The
  title comes from the shell (`AdminSectionScope`), so no screen was told
  its name. Where a page put figures or a note above its toolbar (revenue,
  deals, tags, trash and others, 13 screens), the toolbar moved to the top.
  The three tabbed sections (Overview, Challenges & groups, Flags) have the
  heading over their tabs; the toolbars inside them keep the single bar.
- **Tables** of articles, businesses, events, real estate, deals, car parks
  and campaigns: the CRM's grey header row and roomy white rows, grey under
  the pointer (`AdminTableHeader`, `AdminTableRow`). Then the rest the same
  day (Harshit: "do these also"): users as the CRM's Leads (a column each
  for phone, email, neighbourhood), the team as a table (member, role,
  access) instead of cards, the activity log as a table (action, item,
  admin, when) instead of a timeline, and agents, municipal places, jobs,
  reviews and comments as white rows; a review or comment waiting for
  approval keeps its tint. Messages was already the CRM's inbox. `AdminPill`
  keeps its size in a wide column. Escape closes the panel's dialogs and
  menus (checked; it failed only while the sidebar's search held the
  keyboard).
- **Editors** are the CRM's detail page: "Back to Articles", the title with
  its status, the actions beside it — and the sidebar and top bar stay. The
  editor is still a page of its own on the navigator, drawn inside the
  shell's frame (`AdminShellScope`): the screens close dialogs and editors
  with `Navigator.pop(context)` in 83 places, which a navigator nested in
  the shell would have sent to the wrong page. The editors do not know
  whether anything changed, so going to another section from an editor
  asks first.
- **The overview's figures** are the CRM's cards: an icon in a tinted
  square (from the table the figure counts), the label, the number large.
- **The theme** (`AdminKit.theme`) dresses the screens' own dialogs,
  messages, menus, buttons, tabs, chips and scrollbars: white, a thin
  border, grey under the pointer, no ripple and no pink Material tint.

Checked in a browser at 1440 and 760 px, in Hebrew and English, signed in
as a temporary admin: real articles and a business opened and left
unsaved. Not deployed.

**Google Play: "not an official app" on every municipal page — 19 Oct
(branch `fix/municipal-disclaimer`).** Play rejected the Android app under
its Misleading Claims policy (government information): the Municipal tab
and the store description give city services with no source link for them
and no clear statement that the app is not the municipality's. Now a notice
(`UnofficialNotice`, lib/features/municipal/widgets/unofficial_notice.dart;
the site's components/municipal/UnofficialNotice.tsx, the same words) says
the app is private and independent, not the Modiin-Maccabim-Re'ut
Municipality's and not representing it or any government body; names the
sources the code really uses (the municipality's website, OpenStreetMap,
Hebcal for Shabbat times); and links to www.modiin.muni.il. It stands at
the top of the Municipal tab, above everything, and at the foot of each
municipal list (education, health, …), on the app and the site. "ו־Hebcal"
takes the maqaf: with a hyphen Flutter put the ו after the word. Version
1.0.0+5. Still to do outside the code: the same sentence and link in the
Play description (Harshit / the client), the reply in Play Console. The
privacy policy is the lawyer's and was left as it is; a draft English
rewrite offered for it was not used (it did not match the app: health
data, age 16, deletion, the website's analytics).

**Launch: www.modiin4u.co.il moved to the Next.js site — 14 Oct, ~18:25 IST.**
Harshit set the time that afternoon (6:30 pm); LAUNCH_RUNBOOK.md has each
step ticked with what happened, and its Rollback section the old DNS values.
- **Before:** WordPress frozen (last edit 9 Oct); snapshot identical to 13
  Oct; nothing new to import; images re-copied on the server; sample
  content removed (the placeholders of `seed_remote.sql` kept, the client's
  call); the SEO session's `c17affe` deployed with `--live`; 178 of 180
  sampled pages the same as WordPress, the two on purpose.
- **The switch:** at uPress only `@` and `www` → 45.93.94.49, TTL 5 minutes;
  mail (`mail`, `smtp`, `pop`, `ftp` on 185.108.148.183), the Brevo records,
  SPF, DMARC and `google-site-verification` untouched. uPress's nameservers
  took about three minutes to serve it and disagreed meanwhile, so the first
  www certificate failed (Let's Encrypt asks them directly); five minutes of
  certificate warnings for visitors already moved. Then www, and the bare
  domain (301 → www) once Google's cached hour ran out.
- **After:** `SEO_LIVE=1` in /etc/modiin4u-site.env (indexing, GA4, Pixel),
  the service warmed on 127.0.0.1 before the page cache was emptied so the
  404-after-restart could not be cached; Supabase's Site URL, the push
  `SITE_URL` secret and `site_url` → www. Search Console: the sitemap
  (Success, 1,122) and the four main pages requested. WordPress stays live
  at uPress, its package kept; a full backup requested from uPress.
- **Slow from far away — fixed:** from India, 20% packet loss and 220 ms to
  Israel, pages took up to a minute while WordPress took three seconds. The
  server ran TCP cubic, which collapses under loss; uPress clearly does not.
  BBR with fq since 14 Oct (`/etc/sysctl.d/99-modiin4u-bbr.conf`, module in
  /etc/modules-load.d/bbr.conf): the home page 2.7 s and the map 4.9 s on the
  same network, where they were ~55 s and 51 s. From Israel the HTML answers
  in under 0.1 s (check-host.net, 50 locations).
- **Seen and harmless:** `a[c] is not a function` in the console is
  Microsoft Clarity's own script.
- **Restaurants first on the desktop home too** (the client's 1 Oct request,
  until now only on the phone): "מסעדות במודיעין" right after the category
  cards and the top banner, before the news — `foodPlaces()` in the phone
  row's order, eight cards, "קרוב אליי" re-sorting the first two dozen by
  distance, View all → `/search-rest-modiin/`. Checked on a local production
  build at 1440, 1200 and 390, then live; deployed the same evening.
- **Supabase** healthy throughout (reads 0.2–0.9 s, one 2 s blip while
  Googlebot and the parity check crawled).

**WordPress → new site, checked end to end — 14 Oct.** Every item WordPress
publishes (REST: 666 news, 204 businesses, 6 professionals, 13 pages, the
category lists) against our rows; article texts and business details field
by field; one crawl of all 1,012 old addresses on 45 (two at a time, Supabase
health after every 150 — healthy throughout); every picture on those pages
(1,896 originals, HEAD only, none through Supabase's resizer); the 89 linked
pages the crawl did not visit; 14 pages in a browser at 1440 and 390.
- **The same as WordPress:** title, description, H1, canonical and menu on
  all 992 addresses; 664 of 665 articles' text and pictures; all 209
  businesses' phone, address, description and site; every category's
  members (closed businesses aside); every picture loads; no broken link.
- **Not the same:** `/news/modiin-parking/` holds the version before
  WordPress's 18 Sep rewrite (the export predates it); 10 articles with
  Hebrew addresses have no category here (nine עדכוני עירייה, one
  attractions); `modiin-news-524` not yet imported; WordPress's four
  real-estate agents were never brought across, so `/real-astate-agents/…`
  lists nothing; 17 empty business categories (not in WordPress's sitemap)
  are 404 here; the closed סיני דגים redirects to חנות דגים, now empty.
- **The accessibility statement** is in `site_pages`, copied from WordPress
  on 30 Sep, but still a draft (left for the client to review), so
  `/accessibility/` says it is coming.
- **Icons refused with 429:** `/web/…` files fall under the page limit
  (10 a second, bursts of 40); a first visit to the home page asks for more,
  and 15 came back 429 (70 icons blank below the fold; the real-estate page
  too). They need a location of their own in `deploy/next/proxy.conf`.
- **Fixed the same day (Harshit's go-ahead):** `tool/fix_transfer_gaps.py
  --apply` published the accessibility statement as WordPress has it, took
  the parking article's title, text and excerpt from WordPress (its search
  title and description already matched), and filed the ten articles —
  matched by category name, since url_map.csv files `/new/municipal/` under
  the older, empty עירייה; 12 changes in tool/transfer_gaps_registry.json,
  `--undo` puts them back. nginx now serves `/web/`, `/icons/`, `/brand/`
  and `/images/` from /srv/modiin4u-site/public with a week's cache and no
  request limit (only the snippet was installed, no site deploy; the old one
  is /root/modiin4u-next.conf.bak-20261014111601). Checked: the four pages
  show the change; the home page and real estate at 1440 and 390 in a fresh
  browser, every response 200 and no blank picture.
- **Left on purpose:** the agents — the site shows an agent only on a
  listing that names one, and theirs (four apartments, July 2024) are long
  gone; their WordPress pages carried only a name. `זאב שומאכר` in
  `real_estate_agents` is the sample content's. Article 524 comes with the
  freeze-day import. The empty categories and the fish shop's redirect are
  the client's call.

**Search Console, and what Google knows against the new site — 14 Oct.**
We have user access (not owner) to the client's Domain property
`modiin4u.co.il`, verified by his TXT record at uPress (keep it). The
exports are in `all exports/` (not committed).
- **Every address Google knows** — 947 indexed, the 877 with search
  traffic, the 2 from Discover, the 8 it calls 404: 969 in all. 941 are
  in our sitemap and all answer 200 on 45 (one at a time, Supabase health
  every 200 — healthy throughout) except `modiin-news-524`, not yet
  imported. Of the 28 others: five closed businesses already 301; 13 are
  404 on WordPress too (misspelt business addresses, `/filter/`); 8 are
  WordPress's own paths. Two answer on WordPress and are 404 here, no
  clicks: `/business/בנק-הפועלים-מודיעין-סניף-582-/` (a stray hyphen) and
  `/category/uncategorized/` — now 301 to the bank's page and to `/news/`
  (panel Redirects, added 14 Oct).
- **`modiin-news-524` imported** (`tool/import_new_wordpress.py`, 14 Oct:
  one article, no business). Its guard refuses while the 1 Oct registry
  exists, so the registry was set aside for the run and the two merged —
  `--undo` still removes all seven articles and eight businesses. With it,
  every address that answers on WordPress answers here.
- **The rest of the report** (every "Why pages aren't indexed" row,
  exported): the 1,000 canonical examples, 129 crawled-not-indexed and
  two 5xx are WordPress's addresses with plugin parameters (`?nocache`,
  `?jet_blog_ajax`, `?jet_form_builder_submit`) over 223 pages — 218 in
  our sitemap, the others the closed businesses and two WordPress files;
  each pattern answers 200 here with the canonical on the clean address.
  Of 58 "Page with redirect", 55 end where WordPress's do; two more went
  into the panel's Redirects (`/news/anabe-park-mpdiin/`, an old slug of
  `anabe-park-modiin`, and `/business-cat/open-lion-war-modiin/` with a
  stray trailing space), the third is `/category/uncategorized/` → `/news/`.
  The noindex pages stay noindex (contact, apartment search) or redirect
  (accessibility, terms); `wp-login`, `wp-json`, `admin-ajax` are 404.
- **The sitemap lists WordPress's addresses from the snapshot**, so an
  article published there after the last import (524) is in it and 404s
  until it is imported.
- **Traffic:** search ~8,700 clicks in three months, 83% from phones;
  Discover 28,158, all but one from `/news/modiin-news-508/`.
- **Added, nothing taken away** (from the data, and the claude-seo
  plugin's checklists, read but not installed — its `/seo audit` crawls
  in parallel with no rate limit):
  - **Shabbat times in the snippet.** `/shabat-times-modiin/` was shown
    57,465 times and clicked 0.1%: the snippet never said the time. Its
    title and description now carry this week's times from Hebcal, as
    the page does; WordPress's text stays after them, and alone when
    Hebcal does not answer. The share tags keep WordPress's text.
  - **Business structured data:** opening hours from `business_hours`
    and `sameAs` (site, Instagram; a link with a query — ordering or
    tracking — left out). Only one row has hours, a suspended test
    business, so the hours appear once the client fills them in.
  - **`/feed/`** (RSS, WordPress had one): the newest 30 articles, built
    at most every ten minutes, named on every page.
  - Already in place, so not touched: the article's author, dates and
    publisher; robots.txt lets the AI search crawlers in. Not done:
    `llms.txt` and FAQ markup — Google says neither helps (FAQ rich
    results retired May 2026).

**Before the stores — 12 Oct.** Harshit is submitting to the App Store and
Google Play today.
- **Report and block in a conversation (migration 00080, run 12 Oct with
  Harshit's go-ahead).** Apple's guideline 1.2 asks an app where people write
  to one another for both. The chat's ⋯ (app and site): Report files a row
  in `reports` (type `conversation`, one per person; the team hears of the
  first); Block stops anyone writing in it until the one who blocked
  unblocks — the other side sees "You can no longer write in this
  conversation" and cannot lift it; nothing is deleted. The panel's Messages
  marks a conversation Blocked or Reported, and Reports has a Conversations
  filter. `my_conversations()` and `admin_conversations()` return the block,
  so both were made again (00074's and 00078's bodies). Tested: 16 database
  checks; on the Samsung as the business owner (block, the bar, report,
  unblock) and on the website as the resident (blocked, Report only).
- **Android signing** was already in place (`android/key.properties`, the
  upload keystore, gradle's release config). `tool/build_android.sh --aab`
  builds the App Bundle for Play. The Places key's certificate must be Play's
  *app signing* key (Play Console → App signing), set as
  `ANDROID_CERT_SHA1` and on the key in Google Cloud.
- **On the phones (OnePlus 6T, Samsung A12), 12 Oct:** delete account from
  Settings (asked, signed out, account and profile gone); forgot password
  (the app sends it; the link's page sets the new one, which signs in — the
  page then lands on the site's home with no "back to the app" line); a
  review with a photo and the photo question (pending, photo attached, the
  profile photo shown after Yes; Settings' switch follows); a resident
  writing to a business, the push reaching the owner's phone, the reply.
  Every push the tests made to the team (review, report) was cancelled
  before the dispatcher's minute; the test accounts, business, review,
  photo and reports were deleted.
- **Sign-up confirmation:** the e-mail's link opens
  `http://45.93.94.49/auth/confirm` (Supabase's Site URL), which confirms
  and says "go back to the app and sign in". No notification is sent on
  confirming; the first sign-in then opens the Urban Profile steps.
- **Removing the sample content** (runbook C) empties Events (all 26 are
  sample), Deals (all 12) and the real-estate listings (all 22); each screen
  has its empty state. Waiting for Harshit's go-ahead.
- **Health Connect's links open the Privacy Policy.** The manifest declared
  the "why does this app ask" link and Android 14's permission usage link,
  but nothing handled them, so both opened the home screen; Google's review
  expects the privacy policy there. MainActivity now gives either intent the
  scheme link `il.co.modiin4u://app/privacy`, and Flutter's deep linking
  opens `/privacy`, at launch or over an open app; Back returns to it.
  Checked on the Android 15 emulator, both ways (the Samsung had no
  network). Android only; nothing changes on the iPhone.
- **ACCESS_FINE_LOCATION stays.** Without it Android gives only an
  approximate position, blurred to about 2 km, which would make "nearest
  car park" and "near you" wrong across a city Modiin's size. Play's
  scrutiny is for background location, which the app does not use; the
  position never leaves the phone (distances are worked out on it).
- **Health Connect, what the app does with it:** reads steps, distance and
  active calories, per day, for the last 30 days, only after the person
  taps Connect on the Steps screen; shows all three there; saves only the
  day's step count (`record_daily_steps`, `daily_steps`), which the
  leaderboards, groups and challenges show to other residents. Distance and
  calories stay on the phone.
- **The daily step goal comes from the panel** (Settings → Daily step goal,
  `app_settings.daily_step_goal`; 0 or never set, 10,000). It was a 10,000
  written into the Steps screens and the save on reaching it; the client
  had asked for it to be his to set. The app's Steps screen, the web one
  and the goal save all read `dailyStepGoalProvider`; a challenge's own goal
  is still set in Challenges. No migration: `app_settings` is readable by
  everyone and the panel writes it. Checked: saved 8,000 from the panel as
  a temporary admin (only that key changed), then 20,000 — the Steps
  chart's scale went to 24K on the Android 15 emulator. Not seen: the ring's
  "of 20,000", which needs a phone that counts steps. The test row and the
  admin were removed; the setting is unset, so the goal is 10,000 until the
  client sets one.
- **WordPress's SEO, what the Next.js site still lacked.** Twelve pages of
  each kind read side by side, WordPress against `site/`, tag by tag:
  title, description, H1 and canonical were already the same; the
  structured data is richer here (NewsArticle, LocalBusiness with address
  and position, ItemList). Two things were missing:
  - **WordPress's noindex.** The snapshot read robots only in double quotes
    and Yoast writes it in single, so every page came out with none. Two
    are `noindex, follow` on WordPress — the contact page and
    `/search-apartments/` — and would have gone into Google at launch.
    `pageMetadata` now keeps them out (links followed) and the sitemap
    leaves them out (989 WordPress addresses).
  - **The share picture (og:image).** 781 pages had one; where a page has
    no picture of its own (home, Shabbat times, the section pages), it now
    shares WordPress's, with its size. 761 of the 763 are on the server;
    `2024/02/new.png` (`/modiin-news/`) and one uploaded in October are not
    — `tool/copy_wp_uploads.py` again takes them.
  The snapshot was taken again (12 Oct): titles, descriptions, H1s and the
  menu unchanged since 8 Oct; one article new on WordPress
  (`/news/modiin-news-524/`), one business gone from its sitemap
  (`/business/דר-אורי-ליבוביץ-וטרינר-עד-הבית/`). Checked with SEO_LIVE on
  (the metadata for both noindex pages, the home page, a business, Shabbat
  times) and the share tags on the running site. The full parity check was
  not run again — nothing it measures changed, and 992 pages on a dev
  server is that many rounds of database reads.
- **Yoast's tools, in the panel (12 Oct, Harshit: "yes do it").** Yoast is
  a WordPress plugin and cannot run in Next.js; what it gave the client is
  built here instead, with no migration — every column already existed.
  - **SEO for events and categories.** Events get an SEO card (title, meta
    description, keywords, share title, text and image, noindex); business
    and article categories an SEO title and description (event and job
    categories have no page of their own, so no fields). The site read all
    of these already. 70 of the 82 business categories carry Yoast's,
    copied over, which the panel could neither show nor change.
  - **Redirects** (System → הפניות, table `redirects` from 00010): old
    address, new one, 301 or 302, on or off — switched off, never deleted.
    The panel keeps the path only, decoded, with the trailing slash (a
    pasted full link is cut), and refuses the home page, an address to
    itself, a second active one from the same address, and a loop of any
    length. The site applies them in `site/src/middleware.ts`, after
    next.config's own (WordPress's win), reading the list at most every
    five minutes and keeping the last one if the database does not answer;
    a destination without its own `?…` keeps the visitor's. The Location is
    built from nginx's Host and X-Forwarded-Proto — Next refuses a relative
    one in middleware (500s at first). The sitemap leaves out an address
    that is redirected.
  - **The Google preview and Yoast's checks** (`widgets/seo_preview.dart`)
    in the SEO card of articles, businesses, events and categories: the
    result as Google will show it, worked out as the site does (SEO title,
    else the name with the suffix; meta description, else the start of the
    text), and lights for the title (about 60 characters) and description
    (120–160) lengths, a missing SEO title or description, and — articles,
    which have a focus keyword — the keyword in the title, description,
    address and text, and the text's length.
  - **Canonical override** for articles, businesses and events
    (`canonical_url`): empty, the page's own address; a full https link
    otherwise, which the site puts in the canonical and og:url.
  Checked in the panel as a temporary admin: Redirects (list, filters, a
  loop refused, a pasted full link saved as its path), an event's SEO card
  and a category's (Yoast's title and text shown, with the preview) —
  looked at and cancelled, not saved. On the site: 301 and 302, a Hebrew
  address, utm_ tags kept, an off one ignored, WordPress's own redirect
  first, and the https address behind nginx's headers. Not seen: an
  article's SEO card — the local web build was removed mid-test by a store
  build in the same folder. The test redirects and the admin were deleted.

**Urban Profile and job messages, app, website and panel — 9 Oct.** The
onboarding frames came (sign-up, three steps, Messages — Figma, 9 Oct) with
Harshit's answers: the sign-up stays as it is; after it and the
confirmation e-mail come the three steps; everything in the spec's launch
additions is kept and must work; messages for jobs on the website too, and
the panel reads every conversation.
- **Migrations 00077, 00078, 00079 (run 9 Oct, Harshit's go-ahead).** 00077
  is the Urban Profile (the draft beside docs/urban-profile/PLAN.md, private
  by default); 00078 lets an administrator with the moderation module read
  conversations — through two functions, not the tables, each conversation
  opened written to the activity log once an hour per administrator (the log
  keeps the team row, not the account: `audit_logs_stamp_actor`); 00079 adds
  the id (for Report) and the visibility to `urban_profile()`.
- **The onboarding** opens once, at the first sign-in of a resident's account
  made from 9 Oct (`UrbanProfileGate`; there is no session before the
  confirmation). Older accounts are not stopped: their Profile offers
  "Complete your Urban Profile", which goes to the first step still missing.
  Business accounts have none. Steps as the frames draw them (titles,
  subtitles, chips with line icons, the places list with hearts, Skip for
  Now / Continue); the spec's 16 interests — the frame has 15, without Parks
  & Nature, which the spec lists. Then the finished profile: the card, the
  link (a username is made from the name or the e-mail, changeable there),
  "Let other residents see my Urban Profile" (off), Enter / Share. Sharing
  sends the card as a picture with the line; the link only when the profile
  is visible — if not, it asks first.
- **Profile screen:** the card, the completion bar and its button while
  something is missing, Copy Profile Link, Share Profile, Edit, Top Picks
  (from three places), Privacy Settings. Another resident's profile at
  `/u/<username>` in the app (read-only, Report as a report on the user) and
  on the new site (signed-in residents only, noindex).
- **The link is www.modiin4u.co.il/u/<username>** — it works once www is our
  server (question 3 of docs/urban-profile/PLAN.md). iOS has the www
  associated domain and the site serves `/u/*` in its AASA; Android has the
  link unverified for now — one host failing verification would stop the
  /join/ links on older Android.
- **Messages for jobs.** The applicant's "Message the employer" — on the job
  page once applied, and on each application in My Jobs; a Message circle on
  a business page (only a business with an owner, never one's own), as
  00069 already allowed any resident (Harshit: keep it). Messages has the
  frame's search (employers, job titles, the last line), in the app and on
  the site.
- **The website signs residents and business owners in — for Messages only**
  (the client agreed, 9 Oct; an exception to "accounts are the app's").
  `/signin/` (no sign-up: accounts are made in the app, where the onboarding
  is; forgot-password sends the same e-mail), `/messages/` and
  `/messages/<id>/` live, the header's Messages icon with the unread count
  (read at most once a minute), a Message button on business pages. All
  noindex. The site has no job pages, so "Message the employer" is the app's.
- **The panel's Messages** (Interaction): every conversation, searchable,
  read-only, with a line saying reading is logged; the activity log names
  it "View". The user window shows a resident's Urban Profile, and "Make
  profile private" (reversible) — no deleting what they wrote.
- **For the client's lawyer, before launch:** the privacy policy (8 Oct)
  does not say the team can read conversations between businesses and
  residents. Proposed line, to approve — not published: "Messages between
  users and businesses are stored by us and may be reviewed by our team to
  handle reports and prevent abuse." / "הודעות בין משתמשים לעסקים נשמרות
  אצלנו, וצוות האתר רשאי לעיין בהן לטיפול בדיווחים ולמניעת שימוש לרעה."
- **Tested** with throwaway accounts (a business owner, two residents, a
  temporary admin): 50 database checks (who may open, read and write a
  conversation; the panel's functions and their log; the profile's limits,
  usernames, visibility and what it never shows); the website on desktop and
  phone (sign-in, list and search, a reply arriving live, the business
  page's button, `/u/`). A test-made pending business and job queue real
  pushes (the team, everyone with Jobs or Businesses on): the test now
  removes them in the statement that makes them. The dispatcher's own record
  shows the first run's two sends reached 0 devices. The panel (local web
  build): Messages under Interaction, the list and a conversation. The app
  in the iOS simulator, walked by a temporary harness: the gate opened step 1
  by itself at the first sign-in; the three steps, the finished profile (a
  link made by itself), Profile with 20% and its button, Messages, a chat,
  the business page's Message circle, another resident's profile, "Message
  the employer" on an applied job and in My Jobs, Top Picks, Privacy.
  Found and fixed: the theme's chips draw their label white, so Top Picks'
  choices and the username suggestions showed blank — drawn in the app's
  colours now. Not tried by hand (the simulator takes no taps): picking a
  photo, typing the bio, choosing chips and places, sharing. Everything the
  tests made was deleted.

**The project restricted for image resizing — 9 Oct.** Supabase's Pro plan
includes 100 "storage image transformations" a month (each different
original photo resized through `/render/image` counts once); with the spend
cap on, passing it restricts the whole project — database, API, sign-in.
It reached 862: the app, the Flutter website and the Next.js site all ask
Supabase for resized copies (`network_photo.dart`, the site's photo
helpers, the push sender's 800 px picture), and a scan of all 1,144 pages
of the new site that day touched nearly every photo at once. Everything
else was at about 1% (egress 2.6 of 250 GB). Harshit turned the spend cap
off (the overage is billed: about $5 per 1,000 photos); the project then
restarted, and the database still answered 522 an hour later.
- **The Next.js site no longer uses Supabase's resizing:** its photos go
  through Next's own image optimiser (`/_next/image/`, `src/lib/photos.ts`),
  which fetches each original once as an ordinary download and keeps its
  copies a year; only our storage's public files may be fetched through it.
  Checked: a 110 KB cover arrives as a 33 KB WebP; a page of the directory
  asks Supabase to resize nothing (306 photos, all our own).
- **Fewer database calls per visitor:** the bell's feed is reused for five
  minutes across pages, and a browser's push row is filed again only when
  its token changes or once a day (it was every page).
- **A database that does not answer:** the site's reads give up after ten
  seconds, and a page under the header that fails says "הדף לא זמין כרגע"
  with "Try again" (status 500) instead of Next's English error. Most data
  functions still read a failed query as "no rows" and draw their empty
  state ("לא נמצאו …") — to change one by one.
- **Still resizing through Supabase:** the app and the Flutter website
  (`sizedPhotoUrl`), and the push sender. Their choice is Harshit's: load
  the originals (egress is far under its quota, the phone caches them),
  use the new site's optimiser once it is live, or store small copies at
  upload.
- **Testing from now on:** browser tests block images, pages are checked
  one at a time, and no test reloads pages in bulk against the shared
  project.

**Dark mode removed for now — 8 Oct.** The switch changed the theme, but the
screens are drawn to the light designs with their own colours (about 2,600
fixed whites, greys and blacks, 16 places reading the theme), so turning it
on left almost everything white. There is no dark design. Harshit chose to
remove it: the switch is gone from Settings (app and website), the app is
always light (`themeMode: ThemeMode.light` in main.dart, so a dark choice
saved before is ignored) and `theme_provider.dart` is deleted.
`AppTheme.dark` stays for when there is a dark design.
- Checked: Google's hours on a business page with none of its own — the four
  linked car parks have no hours on Google, so with Google's documented
  sample place, on a test row. Owner, business, files, notifications and the
  temporary admin deleted after.

**Audit, 5 Oct: what should be saved and is not.** The whole app, site and
panel against the database (59 tables; 20 never written by the code).

| # | Point | Status | What is left |
|---|---|---|---|
| 33 | The phone typed at sign-up was lost: the profile trigger copied the account's own (empty) phone, not what the form sent | ✅ | 00049 reads it from the sign-up data, and puts back the phones already lost from what those people typed |
| 34 | Neighbourhood, family status, pet, date of birth lost when sign-up needs the address confirmed (no session to write with) | ✅ | Both sign-up forms now send them with the account; 00049 keeps them |
| 35 | **The neighbourhood was never saved for anyone**: sign-up and Edit Profile offered a list of their own in English ("Modiin Center"…) that matched none of the database's Hebrew names, so the lookup found nothing and said nothing | ✅ not live | All four forms list the database's neighbourhoods (`neighborhoodNamesProvider`); the English list is deleted. Checked on the OnePlus: Edit Profile → נופים → saved in `profiles.neighborhood_id`. Works now, before 00049 |
| 36 | A deal's `claim_count` never moved: `max_claims` never enforced, the panel showed 0 claims | ✅ | 00049: claims added or removed change the count (and redeem_count); a claim on a full deal is refused, the offer row locked while checked; counts set from the claims there are. The deal page says "fully claimed" when refused |
| 37 | Competition progress, completion, winner, reward points | ⬜ | The competition migration (13–15) |
| 38 | No "Report" on reviews, businesses, listings; the panel's Reports always empty — the legal texts promise it | ⬜ | Button + insert into `reports` |
| 39 | Article views never counted; "most viewed" shows imported numbers | ⬜ | Same recording as businesses (00048) |
| 40 | No save button on articles; Favourites' News tab always empty | ⬜ | |
| 41 | A ban keeps no reason and no history row | ⬜ | |
| 42 | Medium: ~~points and levels never move~~ (not wanted — the client, through Harshit, 15 Oct: leave them out); views and shares of events, deals, apartments not counted; banner impressions and clicks not recorded; apartments get no published or expiry date and no rejection reason; terms acceptance not recorded (date, version); last login and app version never saved; role rights not editable in the panel; review replies, hiding a step group and merging tags write no history; panel settings (maintenance mode…) not connected; no admin alerts for new pending items | ⬜ | After launch, in that order of weight |
| 43 | `/new-listing` saves nothing — but nothing opens it; the real form is `/add-apartment` | ⬜ | Delete the screen and route |

**Tested after 00046–00049 and the category import (5 Oct, 16:45–17:15).**
- Sign-up, as the app sends it, with confirmation pending (no session): the
  profile kept phone, neighbourhood (נופים), family status, pet and birth
  date. Test user deleted.
- Claims: a deal with one place — the first claim counted (1), the second
  refused ("offer-full"), removing the claim brought it back to 0. Deal and
  users deleted.
- Statistics on JAPAN-JAPAN: on the website a view, then a reload that did
  not count again, website, call and directions; in the app (OnePlus) a view,
  call, website, share and directions. All recorded with web/app and an
  anonymous visitor id; a visitor reads nothing from the table and is refused
  the totals. The panel's window: views 3, unique visitors 3, call 2, website
  2, directions 2, share 1, by day, week (from Sunday 4.10) and month. The 10
  test events and the temporary admin removed.
- Pages: `/delete-account` and `/privacy` open and say the content is coming
  (drafts until he publishes). Old addresses `/business-cat/sushi`,
  `/business-cat/ברים`, `/business-cat/open-on-saturday` open their own
  category with the old site's businesses (6, 10, 11). The navbar menu and the
  directory grid show the 10 main categories.
- Found and fixed: a business on one of the four lists showed the list's name
  ("עסקים באתר") as its category on the cards; lists kept out of the menus no
  longer label a business.
- Not mine, left alone: another session's temporary admin
  `tmp-admin-13b4a620` (15:55) is still active, and the 30 Sep one
  `tmp-admin-5391a625`.

**Flow audit, 5 Oct evening** (every journey traced in the code; the top
ones checked again by hand). F-numbers for tracking.

| # | Journey | Problem | Severity | State |
|---|---|---|---|---|
| F1 | App start | The splash checks only "seen onboarding", never sign-in; signing in from onboarding does not set it, so a signed-in resident sees onboarding on every launch | High | ⬜ |
| F2 | Phone layout | Back arrows call `pop()` with nothing to pop when a page is opened directly (a Google result on a phone, the ☰ menu): business, category, article, listing, neighbourhood, restaurants, events map — the only way out does nothing | High | ⬜ |
| F3 | Deals | The claim code shows once, in a dialog; afterwards the button says "Claimed" and there is no "my deals" — close it before the till and the code is lost | High | ⬜ |
| F4 | Post an apartment | Neither form asks for a contact name or phone; an approved resident listing has no Contact | High | ⬜ |
| F5 | Website, phone width | The ☰ menu has no Terms, Privacy, Accessibility (legally required), About or language switch; there is no footer at that width | High | ⬜ |
| F6 | Panel | No sign-out anywhere; a non-admin session in the browser can only go home | High | ⬜ |
| F7 | Panel → Users → Block | `is_banned` is enforced only on the leaderboards: a blocked resident still reviews, replies, posts, claims, RSVPs | High | ⬜ |
| F8 | Sign-up | The confirmation e-mail lands on the website home with no "confirmed — go back to the app and sign in" | Medium | ⬜ |
| F9 | Edit profile | The e-mail field is editable but never saved | Medium | ⬜ |
| F10 | App settings | No link to Privacy, Accessibility or About | Medium | ⬜ |
| F11 | Business page, phone | No WhatsApp (the desktop has it); directions go to 0,0 when the business has no location | Medium | ⬜ |
| F12 | Business page, desktop | No menu, Share or Instagram (the phone has them) | Medium | ⬜ |
| F13 | Category pages | A parent category lists only businesses linked to it directly, not its sub-categories' (deals do walk the tree) — matters more with the 60 restored sub-categories | Medium | ⬜ |
| F14 | My apartments | Once sent for review, a listing cannot be edited, withdrawn, marked sold or deleted; "expired" reads "Rejected" | Medium | ⬜ |
| F15 | Real estate, phone width | `/apartments-sale` and `/apartments-rent` show "Mobile version coming soon" (English only) | Medium | ⬜ |
| F16 | Step groups on the web | The invitation page offers only "Open in app" — no store links anywhere in the code | Medium | ⬜ |
| F17 | Ask (app) | The in-app chat has no load-error state and no close button of its own: offline, the spinner never ends | Medium | ⬜ |
| F18 | Website footer | No Delete-account link (Google Play wants it reachable) | Medium | ⬜ |
| F19 | `/login` | Shows "Sign Up" (redirects home on the web); the phone version's back throws when opened directly | Medium | ⬜ |
| F20 | Panel | Review replies (`admin_response`) are saved and shown nowhere; home builder: 14 of 15 block types drawn nowhere, the alert only on the desktop home | Medium | ⬜ |
| F21 | Events | No add-to-calendar | Medium | ⬜ |
| F22 | Low | dark mode not kept; location switch read by nothing; "sign in to review / RSVP" toast without a sign-in action; no error page for unknown addresses; search skips deals, listings, parks and includes past events; desktop map has no car parks; card clicks not counted in statistics; phone home shows expired deals; deal at phone width drops Redeem silently; no Share on listings and deals; phone events ignore `?category=`; phone listing offers only a call; municipal search bar cannot be typed in; `/steps` on the web says "sign in"; "Remember me" does nothing; a deactivated category still opens by address; an admin browsing sees drafts as live | Low | ⬜ |

**Flow audit fixes, 5 Oct (evening).** F1–F21 fixed; F22 all but two.
Tested in a local website build and on the OnePlus (results below); test
rows made for it and deleted after.

- **F1** The splash goes home when a session exists, and marks onboarding seen.
- **F2** `context.back(fallback)` (app_router.dart) replaces all 46 `pop()`s
  outside the panel: back with nothing to go back to goes to the section's
  list, or home.
- **F3** A claimed deal's button reads "Show my code"; the Deals tab has "My
  deals". On the website the deal says it is claimed in the app (not on an
  ended deal).
- **F4** Both post forms ask for a contact name and phone, filled from the
  profile.
- **F5** The phone-width ☰ menu has About, Terms, Privacy, Accessibility,
  Delete account and a language switch (it sets the app's locale; setting
  only the desktop flag did nothing when it already held that value).
- **F6** The panel's avatar has Sign out; "no access" offers another account.
- **F7** Block asks for a reason, writes it and the audit row; 00054 makes the
  block stop every resident write (restrictive rules, and triggers where a
  function writes). **Not run yet.**
- **F8** The confirmation link on the website signs the browser out again and
  says "confirmed — sign in in the app".
- **F9** The e-mail field is read-only. **F10** Settings link Privacy,
  Accessibility, About.
- **F11** Phone business page: WhatsApp; directions by address when the
  business has no location.
- **F12** Desktop business page: the menu, Instagram and Share.
- **F13** A main category includes its sub-categories' businesses, on both
  layouts and in the card counts (Professionals 16 → 22).
- **F14** My Apartments: a menu on each card — edit (back to a draft, then
  the form; goes back for review), take down (to drafts), mark sold/rented,
  delete. "Expired" no longer reads "Rejected"; sold, rented and draft have
  their own labels. The desktop form now reopens drafts. Sold/rented needs
  **00055** (the column guard refused them). Not run yet.
- **F15** `/apartments-sale` and `/apartments-rent` at phone width open the
  Real Estate tab on sale or rent.
- **F16** Store links are panel settings (Settings → Google Play / App Store
  link, `app_settings`); the invitation page and the footer badges use them
  and show nothing / stay pictures until they are filled. The same screen
  edits `job_applications_keep_days`.
- **F17** The in-app chat shows an error with Try again when it cannot load,
  and a × of its own until the chat's appears.
- **F18** Footer: Delete account. **F19** `/login` in a browser has no Sign Up
  or Remember me.
- **F20** Review replies stay hidden — the client's answer of 30 September,
  not a bug. The site notice now shows on the phone home too; the panel marks
  the block types nothing draws ("not shown on the site").
- **F21** Add to calendar on both event pages (Google Calendar's new-event
  link; no end time means it ends when it starts, nothing invented).
- **F22** Dark mode kept on the device. Location switch: turning it on asks
  the phone and refreshes "near you". "Sign in" on every sign-in message (app
  only). An unknown address shows "Page not found" in the page's language.
  Search finds deals and listings and skips events already over. Phone home:
  only live deals, whatever the Deals tab is filtered to. Share on listings
  and deals (both layouts). Phone events open on `?category=`. Phone listing
  Contact offers call, WhatsApp and e-mail. The municipal search filters the
  services. The website's `/steps` says the tables are in the app. Remember
  me works in the app (unticked, the next start signs out; ticked by
  default). A switched-off category no longer opens by address.
  Left: car parks on the desktop map (needs the design's pin and card), and
  card clicks (a click opens the page, which already counts a view). An admin
  sees drafts only by their direct address — lists filter by status.

Found and fixed while testing on the phone: Add to calendar sent 00:00 (the
date column without the time, which is kept apart as Israel's clock) — it now
sends the times with Israel's zone named; and a sign-out at start could be
undone on screen by the profile read finishing afterwards (auth_provider now
checks the session is still that user's). Seen, not fixed: the Deals tab
lists ended deals under "Popular"; a business or My Apartments changed in the
panel shows the old version in the app until it restarts; the business page
shows a greyed website button when there is none.

**Deals, the whole way through — 6 Oct.** Tested panel → website → app: a
deal made in the panel shows at once on both; claiming worked, but stopped at
"Offer claimed" with the deal's one code (none of the 12 live deals has one),
and nothing could mark a claim used — the resident is barred (00033), the
business has no screen, the panel had no button — so every deal showed 0
used and the panel's "מימושים" counted claims. The client chose (6 Oct): the
resident slides "Use now" in front of the staff.
- **00056** (**not run yet**): each claim gets its own six-character code
  (no 0/O, 1/I/L); `redeem_my_claim` marks the caller's own claim used, once,
  while the deal is live and in its dates; the count follows (00049).
- **App:** claiming opens the voucher (`deal_voucher_screen.dart`): business,
  deal, the claim's code (the deal's own until 00056 runs), name, when
  claimed, valid until, a running clock so staff see the live app, and
  "Slide to use now". Used, it says when; the deal page reads "Used — view
  voucher"; My deals lists only vouchers still to use. Before 00056 the
  slide says "not available yet".
- **Panel:** "נלקחו · מומשו" (claimed · used) per deal and in the totals; a
  row's "שוברים שנלקחו" lists who claimed, their code, when, and used or not,
  with "Mark used" / "Undo" for a business that phones in (audited); "End
  deal" asks first.
- Tested on the phone and in the panel: claim → voucher → panel "Mark used"
  → the app shows Used with the time. The slide itself waits for 00056.
- Also from this test: the home rows' "Try again" no longer overflows
  offline (compact `ErrorRetry`); sign-in gives up after 20 s with "no
  connection"; ended deals left the phone Deals list; the overview cards'
  table names moved to a hover tooltip; an account deleted elsewhere is
  signed out on the phone at the next start (it stayed signed in).

**A broker, the whole way through — 6 Oct.** A test broker posted a rental in
the app (all three steps), the panel approved it, and it showed on the
website and in the app. Fixed: a broker's listing was saved as a private one
(`is_broker` never sent by either post form), so "Via Broker" never showed
on a broker's own listing; "/ In the month" read as "/ month" (six places);
the Municipal search field drew a grey box inside its pill; the parking
card's arrow pointed backwards in English. Also found: making a test business
as active sent a real "New in town" push to two phones (deleted from the
history); a business or article removed after its push stays in everyone's
notifications, linking to nothing — for the push work.
Seen, not fixed: the broker type is self-declared at sign-up and nothing
guards the flag after; the panel's listing row shows the address, not the
title or who posted it; approving sets no publish or expiry date, so
listings never expire; a resident's typed address is never placed on the
map; neighbourhood names are Hebrew in English; "Floor 0" in the app where
the site says "Ground Floor"; the sample events still carry invented
"interested" counts (on the sample-data removal item).

**Resident and broker side by side — 6 Oct.** Two phones at once: a resident
in Hebrew (Realme), a broker in English (OnePlus). Same results for both:
badge, listing draft (the resident's private, the broker's "Via Broker" —
the 6 Oct fix holds), the same deal claimed at the same moment (2 of 2, both
vouchers), the same event RSVP'd and cancelled, a review each (pending).
Fixed: **00059** (not run; renumbered from 00057, which another change took) — two RSVPs at the same moment were counted as
one (the recount ran before the other's row committed; the event row is now
locked first); the Hebrew voucher printed "15:39 ,6.10.2026"; the Hebrew
rating stars touched and their motion lines ran into each other. Seen, not
fixed: after sending a review the page shows the empty rating box and "No
reviews yet" — nothing says yours is waiting; the voucher code is the same
for everyone until 00056 runs.

**Steps, winner, reviews and replies on two phones — 6 Oct.** Resident (Realme,
Hebrew) and broker (OnePlus, English). Steps: each one's week, the challenge
card (24,000 / 20,000 · 100% and 15,000 · 75%) and the city ranking agree on
both, each highlighting their own row. Ending the challenge: the card goes and
the tables return to "Last 7 days" — **no winner, no prize, no "completed"**,
as found 5 Oct (13–15, 37 still to build). Reviews: written in the app,
approved in the panel, shown on both with stars, the 4.0 average and the
breakdown. Replies: written, pending (the writer sees "awaiting approval"),
approved, shown; the notifications went to the right person only — "New reply
to your review" to the review's author, "תגובה חדשה בשיחה" to the earlier
replier, never to the writer — within a minute. Fixed: a notification opened
over a business page still open underneath showed the thread from before the
approval (the reviews are read again now, `push_host.dart`); the panel's
Comments note still said the app had nowhere to write one.

**Notifications for what the panel adds, and for a competition's winner — 6 Oct.**
00060: a deal going live (topic Deals), a property approved (Real estate), a
competition switched on (everyone, at its start), and on a win "You won the
competition!" with the prize to the winner only, "The competition has a winner"
to everyone else. The panel's deal, property and competition forms have the
"send a notification" switch; an owner's deal is never announced. Tested on two
phones: all five arrived, in each phone's language, to the right people (deal
4, property 2 — only those with Real estate on, competition 4, win 1, result 3).
Also found and fixed in testing: the win popup only showed if the challenge
changed after the app opened (it now checks at start and on each page), the
banner's end date read a day late on a phone in another time zone, and
**00061** — deleting a notification outright re-queued it for its row (the
foreign key's update looked like an edit), for 00045's too.

Content the site shows that the panel cannot edit: contact phone and e-mail,
social links, footer About text, home hero and its blocks, Help FAQ,
Municipal tiles, onboarding copy. Panel fields nothing reads: `home_blocks`
other than the alert, `feature_flags`, most `remote_config`, `tags`,
`reviews.admin_response`, `profiles.is_verified` / `points` /
`location_enabled`.

**To raise with him:** English names for the business categories (some 85
with the old ones); the phone-width site opens in Hebrew and has no language
switch; near-duplicate restaurant sub-categories from the old site, which he
can switch off in the panel.

**Order (updated 5 Oct, evening):** without a migration — 38 (Report), 40
(save articles), 41 (ban reason), 43 (remove `/new-listing`), and a user's
own step history by week and month. One migration for 13–15, 37, 39 and
leaderboards by date range (same function as the winner). When the Figma
comes: 9–11. Launch: deploy the website and new app builds; copy the old
images on the server (7) before the domain moves (4); remove sample data (32)
and the two leftover temporary admins (`tmp-admin-13b4a620`,
`tmp-admin-5391a625`); his password (31). After launch: 24–28, 42.

Notes:

- **a** — The home page's Ask button (desktop site, and the phone layout the
  app and narrow browsers share) opens the chat: on the web through the
  widget's `PersonaAI.open()` (`lib/shared/personaai/`; the chat page in a
  new tab should the script not load), in the app the in-app chat screen.
  The widget's bubble, glow, greeting and pop-ups are hidden by CSS in
  web/index.html (`html body #…`, to outrank the widget's own `!important`).
  Typing and Enter still search the site.
- **b** — For the lawyer: sign-up is by e-mail and password only; the
  database is Supabase in India (`ap-south-1`), not the US or EU the draft
  assumes; push is Firebase, e-mail Brevo, maps Google; the AI is PersonaAI
  (its retention and training terms from PersonaAI); the step counter reads
  Health Connect / Apple Health; location with permission; no analytics or
  crash reporting. The drafts promise a "Report" button and blocking users,
  which do not exist. The old WordPress text (in the panel as a draft) covers
  none of the app and is not enough for the stores.
- **c** — Each panel section is tied to a module of
  `admin_role_permissions` (`_sectionModules`, admin_dashboard_screen.dart)
  and shows only for a role that may 'view' it; empty headings go; a section
  reached another way says the role lacks it; the overview's revenue tab
  likewise. The main admin sees everything. Checked with a temporary admin as
  content editor (sidebar, overview's revenue tab, Settings, and the phone-width
  chip row), business editor, moderator and main admin; removed after.
  Found and fixed: four roles (moderator, support, finance, analyst) had no
  rights at all, so they would have opened an empty panel; they now have the
  rights their names imply — moderator: reviews, comments, reports; support:
  users and those; finance: agreements and revenue; analyst: the activity log
  — 10 rows, their ids in `tool/role_defaults_registry.json`. Actions inside a
  section are not split by role.
- **h** — `business_events`, written only through `record_business_event`
  (a view counted once per visitor per business per 30 minutes), read only by
  admins through `business_stats` (day, week or month, Israel's dates) and
  `business_stats_top`. A random visitor id per browser or phone, nothing
  about the person. Until 00048 runs the calls fail quietly.
- **j** — `tool/copy_wp_uploads.py` reads the media library (2,072 items,
  13,470 files with their sizes, 2 GB or more) and copies each file to
  `/var/www/modiin4u-uploads` under its decoded name, eight at a time,
  resumable; nginx serves `/wp-content/uploads/` from there, outside the web
  build; a file never copied is a 404. Tried on 32 files, Hebrew names
  included.

### English names for businesses and categories — 7 October

With English chosen, the menus and headings were English and everything in
them Hebrew: "Businesses in Modiin" opened on מסעדות, "Find a Professional"
on חשמלאי and ישראל לוי. The 2 Oct note below says why — one name per row,
in Hebrew — and that English content was the client's call. Asked for now.

- **00062** adds `name_en` to `categories` and `businesses`. Empty shows the
  Hebrew name, so nothing goes blank.
- **Drafts, for the client to review:** `tool/english_names_registry.json`
  holds an English name for all 102 categories and the 297 businesses with a
  Hebrew name — chains under their own (Bank Leumi, McDonald's, Super-Pharm),
  names with an English part under that part, the rest transliterated with
  ordinary words translated (ישראל לוי → Israel Levi, פארק עמק חפר → Emek
  Hefer Park). `tool/fill_english_names.py` wrote them on 7 Oct; it fills only
  empty fields, and `--undo` takes back only what is still its draft.
- **The panel:** "Name in English" in the category and business editors; the
  categories list shows it beside the Hebrew.
- **Which name shows:** the models' `name` is a getter
  (`core/providers/content_language.dart`) asked each time it is read — in
  the app its language, on the website the language of the layout on screen,
  the navbar's above 1100 px and the app's below. The two differ for a
  first-time desktop visitor (English pages, Hebrew app locale), which is why
  it is not simply the locale. A getter rather than `displayName(hebrew)` at
  each of some seventy call sites.
- Search matches the English name too. The navbar's News and
  Businesses/Professionals menus read in the page's direction now; they were
  right to left always, for the Hebrew names.
- Still Hebrew: article titles and text, business descriptions and
  addresses, event titles, deal names, neighbourhoods.
- Checked in Chrome on a local build: the three menus, the home page's cards
  and Find a Professional in English, Hebrew and back without a reload, and
  the phone width in English.

### Migrations 00050, 00053–00055 run; a device pass, and Report — 7 October

Harshit ran the four migrations the tracker still had waiting; 00051 and
00052 (owners, jobs) stay unrun until Kamal's designs. 00056 and 00059, marked
"not run" above, were already in the database. Each was then tried on the
Realme (Android 11), the iPhone 17 Pro simulator and, for the panel, a local
web build in headless Chrome, with two throwaway residents
(`tmp-resident-…@modiin4u.test`) and rows made for the test and deleted after
(a TEST deal, listing, challenge, review and report). The release build was
installed on the iPhone 11; it was not driven from here.

- **00056 vouchers:** a claim got its own code (4Z7Z2R); "Slide to use now"
  marked it used, with the time, and `redeem_count` went to 1.
- **00054 bans:** blocked from the panel's column, the resident's heart was
  refused. It said "Could not save. Please try again", which would never work:
  `refusedAsBlocked()` (core/supabase/account_blocked.dart) asks
  `is_banned_user()` when a write is refused, and the favourite, claim, deal
  heart, review, RSVP and listing forms now say the account is blocked and to
  ask through Help & Support. Unblocked, the same heart saved.
- **00055:** "Mark as rented" in My Apartments → `rented`.
- **00053:** a sign-up carrying "2026-02-30" made its account, the date left
  out, the rest kept.
- **00050:** a temporary admin set to content editor could not change a deal
  (0 rows); as business manager, could.
- **00059:** both residents pressed "I'm going" on the same event at once:
  1 → 3, and back to 1 when both cancelled.
- **English names:** the cards' kind of place ("בית קפה" with English
  chosen) was the business's Hebrew short description, because
  `Business.category` is always empty. `businessKind()` names its category from
  `businessPrimaryCategoryProvider`, in the reader's language, on the home
  cards, category list, place card, Restaurants, map pins and under the name
  on the business page; the description only when a business is filed nowhere.
- **Reviews:** a review just sent left the page saying "No reviews yet" and
  the rating box open. The list now reads approved reviews and the writer's
  own (not everyone's pending ones, which row security would hand an admin);
  the writer's is marked "Pending Approval", has no Reply, and counts in
  neither the average nor the bars; the rating box goes once they have
  reviewed. The name row wraps (it overflowed by 9 px with the label).
- **Report (tracker 38).** Both legal texts promise it and the panel's queue
  was always empty. `report_sheet.dart`: the table's six reasons and optional
  details, app only (a report needs an account). On other people's reviews
  beside Reply, "Report a problem" at the end of a business or park page and a
  listing (not one's own). The panel's Reports rows have Open, which opens the
  item on the site in a new tab (a review's business page), a Listings filter,
  and a note saying where reports come from. Tested: a report from the Realme
  appeared in the panel and Open went to the business.
- **Small:** the business page draws Call and Website only when there is one
  (greyed circles did nothing); "1 deal(s)", "1 person interested", and
  "Ground Floor" for floor 0 in both languages; "View Challenge" scrolls to the
  standings (it did nothing) and its arrow faces forward in Hebrew. The Step
  Counter's back arrow was already right.
- **Seen, not fixed:** an open app keeps what it loaded (a deleted challenge
  stayed until restart) — refreshing on return to the app touches every
  provider; the challenge card's prize line repeats the name when there is no
  prize; `/new-listing` (43) is still there — deleting its two files was
  refused in this session and is left to do by hand.

### Replies live at once; reports that count and reach the team — 7 October

Harshit, testing on the phone: a reply waiting for an admin, every one, "is
not good". And the report flow stopped at "the team will look at it".

- **00063:** a resident's reply to a review is saved approved, so it shows at
  once; reviews and other comments still start pending. Panel → Settings →
  "Replies to reviews wait for approval" (`app_settings.replies_need_approval`,
  off) puts approval back. `addReviewReply` reads back what the database
  saved, so the app says "Reply sent!" or "will appear once approved"
  accordingly. Other people's replies have Report. The reply notifications
  (00045) already fire for a row inserted approved. Replies already pending
  stay pending until approved once in Comments. This reverses the 30 Sep
  arrangement ("whether replies should appear without approval is the
  client's call") — tell the client, who has the switch.
- **00064:** one report per person per item (unique index; the sheet says
  "you already reported this"); `report_count` on reviews and comments is the
  number of open reports, kept by a trigger, so the Comments screen's counts
  are real; the first open report on an item queues a push to the admins
  who moderate (super admins and roles with 'moderation'), one per item, no
  link (the panel is the website's); `app_settings.reports_auto_hide_at`
  hides a review or reply at that many open reports — 0 or unset, the
  default, hides nothing (Settings → "Hide … after this many reports").
- **Panel → Reports:** "Hide it and close the report" on a review or reply —
  resolving alone left the item on the site.
- Not yet: the reporter hears nothing back.
- **Tested after 00063 and 00064 ran (7 Oct, 12:40–13:05)** — iOS simulator
  (resident 2, Hebrew), the Realme (resident 1, English), the panel in a local
  web build as a temporary admin. A watcher cancelled every "New report" push
  as it was queued, so no administrator was woken by the test. A review from
  iOS, approved in the panel, showed on Android (4.8 from 4); a reply from
  Android was live at once ("Reply sent!") and queued "New reply to your
  review" to the review's writer only; reported from iOS → `report_count` 1,
  one "New report" to the 4 moderating admins; the same report again → "כבר
  דיווחת על זה"; panel → Reports → Hide it → the reply hidden, the report
  resolved, the count 0; Settings → auto-hide 1 → one report hid a reply;
  Settings → replies need approval → the next reply "will appear once
  approved", pending. Both settings deleted after, test rows and pushes too.
- **Found and fixed in that test:** the business page kept the reviews it
  first loaded for the whole session (the summary provider kept the list
  alive), so a review approved or hidden in the panel showed as before until
  the app restarted — both are auto-disposed now and re-read on each visit;
  the writer of a hidden review or reply saw "Pending Approval", or the reply
  vanished (the query asked for approved and pending only) — they now see
  "Hidden by the team"; the replies switch in Settings drew the app's black
  switch — it takes the kit's colours.

### Notifications around moderation, and a reply notification that opens the reply — 7 October

Harshit: the writer should hear when their review or reply is approved, the
team when something new waits, and a reply notification should open where
the reply is.

- **00065:** `queue_reply_push` links to `/business/<id>?review=<r>&reply=<c>`;
  a reply approved after waiting tells its writer ("Your reply is
  published"); a reply that waits (approval switched on) tells the team.
  `queue_review_push` (new, on reviews): a pending review → the team ("New
  review awaiting approval", business · stars · name: text); approved after
  waiting → its writer ("Your review is published", linking to it).
  `queue_listing_review_push`: a listing sent for review → the team. The team
  is `moderator_profile_ids(module)` — active super admins and roles with the
  module ('moderation' for reviews and replies, 'businesses' for listings,
  which the panel files נדל״ן under), less the writer; no link, as the panel
  is the website's.
- **App:** `/business/:id?review=&reply=` opens the Reviews tab, scrolls to
  the review or the reply once both lists have loaded, and marks it light
  blue for five seconds. Tested on the iOS simulator with `simctl push`
  carrying the link, the app in the background: tapping the banner opened
  Gabriel's Reviews at the reply, marked; a review-only link marked the
  review. The fade first ran through grey (from transparent black) — it fades
  to clear light blue now.
- **Tested after 00065 ran (7 Oct, 13:20–13:35), with real notifications:**
  a review from iOS → "New review awaiting approval" to the 3 admins
  (cancelled as queued by a watcher, so nobody was woken); approved → "הביקורת
  שלך פורסמה" arrived on the simulator and, from the bell, opened the review
  marked; a reply → "New reply to your review" with the review and reply in
  its link → the reply, scrolled to and marked; on the Realme, app closed, the
  notification from the shade opened the app at the reply, marked; with
  approval on, a pending reply → "New reply awaiting approval" to the admins,
  approved → "Your reply is published" to its writer and "New reply" to the
  review's. Test rows, settings and pushes deleted.
- **Found and fixed:** with the same business already open underneath, the
  new page scrolled on its first frame, over the list from before the reply,
  found nothing and never tried again — it waits for the reload now and
  retries; the rating at the top stayed as first loaded. `refreshForPushLink`
  (push_host.dart) reloads the reviews, replies and the business, from a
  phone notification and from the bell alike.

### Views, saves, expiry, report replies, rights, conversions (00066, 00067) — 7 October

- **Article views (39):** `record_article_view` counts once per visitor per
  article per 30 minutes, on top of WordPress's numbers; a view no longer
  moves `updated_at` (the trigger ignores counter-only changes). Tested: 0 →
  1 for two calls from one visitor, `updated_at` unchanged; the phone showed
  the count rising.
- **Saving articles (40):** Save beside Share on the phone article page →
  Favourites → News. Tested on the Realme. The saved article's line had a
  location pin; it has a document icon now.
- **Listings expire:** approval stamps `published_at` and, with Settings →
  "Days a listing stays up" (`listings_expire_days`, unset = never),
  `expires_at`; `expire_listings()` nightly at 01:10 UTC moves them to
  'expired' and tells the owner. Tested end to end with 30 days.
- **The reporter is told** when the panel resolves or dismisses the report;
  "Hide it" answers every open report on the item. Tested.
- **Roles & rights (5):** Team → Roles & rights (main admin only) — each
  role's view/create/edit/delete per section. `admin_role_permissions` was
  writable by any admin, so a limited admin could grant itself everything;
  only the main admin may write it now. Tested: a content editor refused
  (403), the main admin allowed.
- **Neighbourhoods in English:** `name_en`, a field in the panel, read
  through a getter like businesses'. Left empty — nothing invented.
- **Ended deals:** a resident's claim on a deal not live is refused (00066
  section 6, added after the first run — run 00066 again).
- **Push conversions (19), 00067:** the client's definition — a reply or a
  review. A notification converts when its recipient writes one within 24
  hours of opening it (the last one opened, once per device); the panel's
  Push list has a Replies column. Not run yet.
- **#43:** `/new-listing` removed.
- Found while testing: a test listing sent for review notified the three
  admins ("Listing awaiting approval: TEST expiry"); none has a device
  registered, so it reached only the in-app list, and was deleted. Tests now
  run with the watcher that cancels admin alerts as they are queued.

### "Could not save" on Redeem: an account deleted under an open app — 7 October

Harshit's Redeem said "Could not save. Please try again." The phone was
still signed in as a test resident deleted an hour earlier: its session stays
valid up to an hour, the claim's `profile_id` pointed at a profile no longer
there (23503), and "try again" could never work. The app checked for a
deleted account only at start. Now it checks again whenever it comes back to
the foreground (`signOutIfAccountGone`, auth_provider.dart), and a write
refused for a missing profile asks the server and signs out with "This
account no longer exists". Tested on the Realme: signed in, app to the
background, account deleted, app back — signed out without a restart.

Found alongside: 6 of the 12 deals marked active were past their end date,
and a claim on one was accepted. 00066 now refuses a resident's claim on a
deal that is not live ('offer-ended'), and the deal page says it has ended.

### The admin panel redesigned, a word processor for articles — 7 October

The client (6 Oct): make the panel faster to work in; a text editor with
bold, pictures inside the text and links; easier article and business
editing; the look of the PersonaAI CRM (crm.personaai.me) in our colours.
Asked which screens and how far: all of them, the look and feel. Built
directly rather than drawn in Figma first; a pilot of the two editors before
the other screens.

- **One kit.** `lib/features/admin/ui/admin_kit.dart` holds the panel's
  colours, type, fields, cards, switches, buttons and the full-page editor;
  its `theme()` dresses the screens' own Material fields and switches the
  same way, so older screens change with it. The brand's mid blue acts,
  everything else is the CRM's greys and white cards.
- **Editors are pages, not dialogs.** Articles and businesses opened an
  800 × 700 dialog with four or six tabs; a field on another tab could not be
  checked, and Save said "see the Details tab". Now a page: the text and
  details on the left, how it is filed and shown (status, categories,
  picture, flags, SEO folded away) on the right, Save always in the top bar.
  A missing field is said at the top and in a message at the bottom.
- **The article body is written in an editor** (`flutter_quill`), not typed
  as HTML. It reads the body's HTML in and writes HTML out, because the site
  and the 669 stories from WordPress are HTML. Only what the site's article
  page draws (`article_body.dart`) is offered: paragraphs, H1–H3, lists,
  quotes, bold, italic, links, pictures. A picture goes to
  `media/articles/body/`. "HTML" shows the markup for the rare thing the
  editor cannot say.
- **A body nobody typed in is never written back.** The converter would
  rewrite WordPress's markup on every save; the editor reports a change only
  on an edit, and the save writes only changed fields, so opening and saving
  an old story leaves its body exactly as it was.
- Tried in a browser on 7 Oct: a real business and a real article opened
  (not saved); a draft business created and deleted; lists, links, bold,
  headings and a picture in a new article, the HTML each produced checked.
  The toolbar gave the keyboard away on every press: it gives it back now.

### The lawyer's Terms and Privacy Policy, brackets filled — 8 October

Harshit asked for the lawyer's two documents (5 Oct) on the app and the
website with the template's brackets filled. `tool/publish_legal_docs.py`
reads them as `import_legal_docs.py` does and changes only the brackets, each
one listed in the script with its source, and stops if one is left:

- The operator, address, phone and e-mail are the documents' own values
  (מודיעין בשבילך, 558559068, אלמוגן 11, 058-4770195,
  modiin4uoffice@gmail.com). The template's info@, legal@, privacy@… on
  modiin4u.co.il became that address: the domain has no mailboxes.
- The accessibility coordinator, ניתאי לוי, is from the panel's
  Accessibility Statement.
- What the app does: sign-in by e-mail only, so the Google/Apple sentence and
  row go; Supabase (ap-south-1, India), Firebase Cloud Messaging (USA), Brevo
  (France), PersonaAI for the chat; no analytics or crash SDK, so those rows
  go; steps, distance and active energy from HealthKit / Health Connect. The
  chat is PersonaAI's page and we keep no conversations, so "kept with us up
  to 90 days" became "not kept by us; kept by PersonaAI under its terms", and
  the claim about PersonaAI's training, which nothing on record supports, is
  out.
- The lawyer's open choices took his own suggestions: age 16 (16–17 for
  minors), 24 hours, 30 days, 7 business days, 12 months; account deletion
  deletes public content (reviews cascade with the account). The press-ethics
  note and the parental-consent item are out.
- Each document's "נספח פנימי – לא לפרסום" is cut, as it says.

The WordPress text that is live goes to `tool/legal_publish_registry.json`;
`--undo` restores it. Run and published 8 Oct; both rows checked to match
the script's text, with no bracket and no internal appendix.

What the texts now promise that the app does not do: signing up does not
check the age; nothing tells a resident before their first chat that it
goes to PersonaAI; Privacy §23 still says Apple access is revoked on
deletion. The Brevo row lists e-mail only: no SMS is sent. The tables print
one cell per paragraph, as the drafts did.

### English on the website stopped halfway — 2 October

"Why is the website not fully English when English is selected?"

**Two language settings.** The website kept its language in two places:
`webIsHebrew`, which the navbar's EN/עב switch writes and the desktop pages
read, and `localeProvider`, which the phone-width pages, the ☰ menu and
Flutter's own widgets read and the Change Language page writes. Each switch
wrote only its own, so the navbar's English left the phone-width site in
Hebrew. On the website each now follows the other (`_linkWebLanguage`,
main.dart). A visitor who has not chosen keeps the defaults as they were —
desktop pages in English, phone-width pages in Hebrew; a saved choice wins
over the app's saved locale, which no longer overwrites a choice made while
it loads.

**Hebrew written into the code.**
- The ☰ menu at phone width was Hebrew only; it is in both now, and comes in
  from the ☰'s side in either direction.
- A review with no name read "תושב"; the name is left empty and the page says
  Resident / תושב.
- On both maps an event's category was "אירוע" and a free one's price "חינם";
  both follow the language (`MapPoi.eventFree`).

**Not a bug: the content.** Articles, businesses, events, deals and
categories have one name and text, in Hebrew, as the old site did. Only car
parks, municipal places and info pages have English fields. English content
would need English fields and someone to write them — the client's decision;
no machine translation without his say-so.

Checked in Chrome on a local build: switching to Hebrew and back on the
desktop, then the phone width in English (home and ☰ menu), a reload, a
first-time phone visitor (Hebrew, menu as before), and a free event on the
map in English.

Not changed: the PersonaAI greeting is the client's, from his dashboard, and
stays Hebrew.

**The app.** Its language comes from Settings → Language alone, and switching
works both ways, at once, and survives a restart. Fixed in the same pass:
- the kosher badge printed the certificate's Hebrew name ("מהדרין") in English
  on the business list and page — "Kosher" now, as the website has it;
- the home page's restaurant cards said "Kosher" in Hebrew too — "כשר" now;
- "Views" on the restaurants page was English in Hebrew.

Checked on the Android emulator in English: home, businesses, a category and
a business, map, news and an article, municipal, parking, Shabbat and
holidays, restaurants, events and an event, real estate, deals and a deal,
side menu, settings; and Hebrew → English → Hebrew from Settings. On the
OnePlus 6T in English, after the emulator stopped answering: step counter
(both tabs), favourites, help, sign-in and sign-up — all English, and the
step counter opened at once (its "not responding" was the emulator's). Seen on the way, not
language: the deals page's category row overflows by 6 px on the 7-inch
emulator.

### The client's PersonaAI chat on the website and in the app — 2 October

The client sent his PersonaAI chat widget script (business ID 25ea67c7…,
bottom right, #5B21E6) for the website and the app.

- **Website:** the script is in `web/index.html`, so every page has it,
  including the SEO pages and `shell.html` built from it. It is left off
  `/admin` and `/login`, where the bubble would cover the panel's buttons.
  The widget then loads the business's settings saved at PersonaAI (20 px
  from the bottom), which replace the page's and put the bubble over the
  phone layout's bottom menu. With no "ready" event, the page calls its
  `setOffsetBottom(92)` repeatedly for 15 s after loading, and again on
  resize, below 1100 px.
- **App:** a native app cannot run the script, so `ShellScaffold` draws the
  same bubble (the site's logo, bottom right, above the menu, not on the Map
  tab). It opens the page the widget itself loads,
  `personaai.me/chat/embed.html?businessId=…`, inside the app: a WebView
  (`webview_flutter`) in a sheet over the app. It first opened in Chrome's
  in-app tab, whose bar and personaai.me address read as leaving the app.
  The chat's own × asks its host page to close it ('personaai-close'). A
  page that is not embedded has no host, so the sheet gives it a stand-in
  `window.parent` that passes the message to the app, which closes the
  sheet. Other links the chat gives (WhatsApp, a website, a phone number)
  open in their own apps.

Checked: the website at 1440 and 390 px (bubble placement, the chat opening
with the client's greeting), and on the Realme phone (bubble, the chat in
the app's sheet, the chat's × closing it).

**Typing in the app's chat (2 Oct).** In the sheet, the keyboard covered the
box being typed in and then the newest answers, and a drag inside the chat
pulled the sheet instead of scrolling. The chat now opens on a full screen
of its own (`resizeToAvoidBottomInset`), which shrinks above the keyboard
and gives every gesture to the chat; closed with the chat's × or Back.
Checked on a OnePlus 6T (Android 9): the box stays above the keyboard, a
reply shows whole above it, older messages scroll, and × returns to the app.

### Push notifications: devices, automatic sends, the bell — 2 October

What the client was told, and answered (2 Oct): anyone who installs the app
or allows notifications on the website gets them, without an account; each
device chooses its topics, a neighbourhood and its language; every new
article, event or business is sent automatically to the people who chose that
topic; deals and the rest stay manual; the panel shows how many it went to
and how many opened it; the bell keeps what was sent. He asked for English
for those who chose it, and asked about "viewed" and "converted" — we said
viewed cannot be measured honestly, and asked whether a conversion means a
call, directions or the website after opening. **Waiting on his answer.**

- **Delivery:** Firebase Cloud Messaging for all three — Android, iPhone
  (Firebase passes it to Apple's APNs) and browsers. One sender,
  `supabase/functions/push-dispatch`, an Edge Function using Firebase's HTTP
  v1 API with a service-account key. One request per device, 50 at a time,
  so each device gets its own language and a dead token is found and switched
  off (`is_active = false`) rather than retried for ever.
- **When it sends:** pg_cron runs every minute, asks the database whether
  any campaign is due, and only then calls the function with a secret header
  (the vault's `push_dispatch_secret`). "Send now" in the panel is a campaign
  scheduled for this moment, so it goes out within a minute and asks first,
  with the number of devices. `push_claim_due` marks campaigns `sending`
  before sending so two runs never send one twice; one stuck in `sending` for
  30 minutes is marked failed, not resent, because some devices may have it.
  An automatic one more than six hours late is marked failed too — "new
  article" by then is not news, and without this a sender that was down (or
  not yet deployed when 00045 ran) would release them all at once. Manual
  ones the client timed still go.
- **Devices, not profiles (migration 00045):** `push_devices`, one row per
  installation or browser, keyed by its token, with the master switch, six
  topics (news, events, businesses, deals, real estate, neighbourhood), a
  neighbourhood and `he`/`en`. Written only through `register_push_device`,
  which anyone may call — holding the token is being the device; residents
  cannot read the table. 00016's `device_tokens` (keyed to a profile, never
  written) is dropped while empty. The `notify_*`/`push_enabled` columns it
  put on `profiles` are no longer read; Settings keeps location and health on
  the profile, and notifications on the device (`lib/core/push/`), so they
  work signed out.
- **Automatic sends:** `notify_on_publish` on articles, events and
  businesses, shown in each panel form as "Send a notification when
  published". On for new rows; rows already live when the column was added
  start with it off (they are not new, and an archived one put back must not
  announce itself), drafts and rows awaiting review with it on. Going live
  queues a campaign **five minutes ahead** so a slip can be cancelled in the
  panel; until it goes, it follows the row — a new title changes its text,
  clearing the box or taking the row down cancels it. Once sent, the row keeps
  `push_campaign_id` and is never announced again. Ticking the box on a live
  row that was never announced sends one. Events already over are not
  announced. The article form's "Push-worthy" toggle (`push_worthy`, which
  nothing read) became this box.
- **Wording:** the automatic ones say "כתבה חדשה / New article", "אירוע חדש /
  New event" (with the date), "עסק חדש בעיר / New in town" as the title, and
  the item's own name — in Hebrew, as written — as the text. Manual ones have
  optional English fields; empty, an English device gets the Hebrew.
- **Counts:** `sent_count` is how many devices Firebase accepted it for, shown
  as "Sent to" — not "delivered", which Firebase does not report. Opens go to
  `push_events` once per device per campaign (`record_push_event`): the app
  records the tap, the website the `?push=<id>` its notification opens with.
  The table also takes `call`, `directions` and `website` for conversions,
  unused until the client confirms that is what he means.
- **The bell:** `push_feed` — what was sent in the last 60 days that this
  device's choices match; a browser that has not allowed notifications sees
  what went to everyone or a topic, never a single neighbourhood's.
- **Asking permission:** the app asks once, the first time it reaches the
  home screen; after a refusal the Settings switch opens the phone's settings.
  A browser is never asked unprompted — only from the bell page's "Turn on" or
  the Settings switch, both taps. A notification arriving while the app is
  open shows as a banner over it (`PushHost`), since phones leave that to the
  app.
- **Android:** a "general" channel named התראות / Notifications (so the
  phone's settings do not say "Miscellaneous"), a white bell as the
  status-bar icon until the client supplies a one-colour logo, tinted turquoise.
- **Replies (added the same day, at the client's request):** when a reply
  to a review is approved, the review's author gets "תגובה חדשה לביקורת שלך /
  New reply to your review" and everyone else with an approved reply in that
  conversation gets "תגובה חדשה בשיחה / New reply in a conversation you're
  in" — never the writer. The text is the writer's name and the reply; it
  opens the business. Sent at once (approving was the deliberate step), only
  when it is approved, never twice. To reach one person, a device now
  records who is signed in on it (`push_devices.profile_id`, from the
  session, cleared at sign-out); the audience is `profiles`, so it is in no
  one else's bell, and the panel's list leaves these out. Settings has a
  "Replies to my reviews" switch (app only — the website has no resident
  accounts).
- **Import scripts** set `notify_on_publish = false`, so re-running an import
  never announces hundreds of old rows.
- **Not done yet:** the Firebase project and keys (the client's), the APNs key
  (Apple access), the iOS Notification Service Extension that shows a
  picture in an iPhone notification (Android and browsers show it already),
  conversions, and the website's notification on iPhone, which Apple allows
  only for a site added to the home screen.
- **Checked:** the migration and a full lifecycle (draft → publish → queued →
  retitled → unticked/cancelled → ticked again → audience → claimed → opened
  twice, counted once → bell per device → republished, not re-announced →
  past event not announced) ran on the live database inside one transaction
  that was rolled back; nothing remained. Replies the same way: pending
  sends nothing, approval tells the author, a third reply tells the author
  and the earlier replier but not its writer, the author's own reply tells
  the others, re-saving sends nothing, only the author's bell shows it,
  signing out unlinks the device. Not yet applied.

### Push notifications switched on and tested — 5 October

Firebase project **modiin4u-a895f** (the client's): Android, iOS and web apps
registered with `flutterfire configure`; the web config in
`web/firebase-messaging-sw.js`, the web push key in
`lib/core/push/push_config.dart`; the Admin SDK key in the function's
environment through `tool/setup_push.py` (the key file is gitignored); the
APNs key uploaded in Firebase by Harshit. Migration 00045 applied.

- **Tested end to end** from the admin panel and from the database, on the
  OnePlus 6T (Android 9), an iPhone 8 (iOS 16.7) and Chrome: app closed, in
  the background and open (banner); tap opens the right page, an outside
  link opens the browser; "Opened" counted once; bell lists per device;
  Settings switches saved; a campaign to everyone with a picture; a real
  automatic "New article" on publishing (test article deleted after); a real
  "New reply to your review" (test users, review and reply deleted after);
  the website with a tab open and with none.
- **Fixed on the way:** the panel's push list failed after 00045 —
  `businesses.push_campaign_id` made the `push_campaigns`↔`businesses` join
  ambiguous, so it names `push_campaigns_business_id_fkey`; the bell had no
  way in for a signed-out app user (now in the ☰ menu); the website sent
  `/notifications` home (it was on the account-only list, and it is where a
  visitor turns notifications on); opened notifications still counted unread
  (opened ids are kept per device); Android drops a notification picture over
  1 MB, so the sender asks Supabase for an 800 px copy of our own pictures;
  outside links no longer get our `?push=` parameter.
- **Unread:** each device remembers when its bell was last opened; newer and
  not opened is unread. Shown as a dot on the app's ☰, a count on its
  Notifications row, a count on the website's navbar bell, and a tint in the
  list. The website has the bell in the navbar, "Get notifications" in the
  footer and התראות in the phone-width menu.
- **Asking permission (iOS can ask only once, ever):** our own sheet over
  onboarding ("Stay up to date") — "Not now" leaves the system question
  unused, and the home tabs ask it then; a refusal of the system question
  gets one note, once, pointing to the phone's settings. The old "asked"
  flag is gone — it said "asked" for a question iOS had never shown. Token
  fetching on iOS waits up to 30 s for Apple and retries on resume.
- **iOS pictures:** a Notification Service Extension (`ios/ImageNotification`,
  bundle `il.co.modiin4u.modiin4u.ImageNotification`, no pods) downloads
  `fcm_options.image` and attaches it. Its version comes from Flutter's
  Generated.xcconfig so it always matches the app's. The embed phase sits
  before "Thin Binary" to avoid Xcode's dependency cycle.
- **Dashboard:** "Allowed notifications" counted `profiles.push_enabled`,
  which nothing writes now; it counts enabled devices instead.
- **Still open:** conversions (the client's definition), the website deploy,
  and the website on iPhone (needs the deployed https site).

### The admin panel in English or Hebrew — 2 October

The client asked for a setting in the panel to switch it between Hebrew and
English, Hebrew by default, with no text left behind in Hebrew.

- **Where:** Settings → "שפת ממשק הניהול / Admin panel language", עברית |
  English. It is the panel's own language, separate from the site's, and is
  kept on that browser (`admin_language` in local storage), so each admin
  sees the panel in the language they chose. Hebrew if nothing was chosen.
- **How:** every text in `lib/features/admin/` is written
  `tr('עברית', 'English')` (`admin_language.dart`), the two side by side so
  neither can be forgotten — about 1,150 texts. A script found every Hebrew
  literal outside comments; after the change none is left unwrapped except
  data (below). The dashboard remounts under a new key on a switch, since its
  sections are const widgets a plain rebuild would skip; label tables that
  were `const` maps are getters now, so they are read in the current
  language.
- **Direction and dates:** the panel and every dialog read `adminDir`
  (right-to-left in Hebrew, left-to-right in English) instead of a fixed
  right-to-left; icon gaps and the sidebar's edge are start/end, so Hebrew
  looks exactly as before and English mirrors it. Date and time pickers get
  the panel's locale, so they are English or Hebrew with it.
- **Not translated, on purpose:** the client's content (business names,
  reviews, categories, neighbourhoods — they are his data and show as he
  wrote them); the "מה כלול:" heading the event editor writes into the
  event's description, which the site reads, so saved text never depends on
  the admin's language; a slug regex. The eight admin roles exist in the
  database in Hebrew only; the panel names them in English by their code
  (super_admin → Super admin …). Municipal categories use the English the
  model already had.
- **Checked:** in a browser as a temporary admin (deleted after): Hebrew by
  default, the switch, a reload keeping the choice, all thirty sections in
  English, an event form with its date and time pickers, the trash and the
  audit log, and back to Hebrew. Short labels were read in context, which
  caught "השבת" (disable, not Shabbat) and "הקדמה" (move earlier).
- **Deploy:** not yet. Another session is working on the website from the
  same working tree, and a deploy builds whatever is in it.

### Car parks from Google, and a page for each — 1 October

The client chose the new parking UI and said: "We need to pull all the
parking information available on Google … It should display whatever
information we can get from Google." He left tap and navigation to us. No
availability is shown, and no space counts.

**What Google has.** A grid of Places (API New) searches over the city
found 15 places of type parking, 4 of which aren't car parks: a private
home, a person's name, a bus company's depot and a private parking
business. Details are thin: 4 have hours, 4 have photos, ratings come from
1 to 16 people, and most list payment methods.

**Linked and added** (`tool/link_parking_google.py`, migration 00044):
- Our car parks within 100 m of a Google one are linked to it by place ID
  (4).
- Google's other car parks are added (7). That makes 26 in all, 11 linked.
- Google's terms allow keeping a place's ID but not its details. So an
  added row has its own name ("חניון ברחוב הרכבת", from the street) and an
  OpenStreetMap location where an outline is within 60 m.
- Registry `tool/parking_google_registry.json`, `--undo`.
- The panel's car park editor has the place ID field, so the client can
  link or unlink a car park.

**The car park page** (`/parking/:id`) is what tapping a car park now does;
tapping a pin still picks it out in the list.
- For a linked car park it fetches Google's name, address, hours, rating,
  photos (with their authors), payment methods, phone and website live.
  This is one Place Details request per page opened, shown with Google's
  logo and "Information from Google Maps".
- Next to that it shows the client's own hours, price, spaces and notes,
  and a small map.
- Navigation offers Waze or Google Maps; the card's Directions button
  opens the same choice.

**Keys.** Each platform has its own key from `.env.local`, given at build
time:
- website: `PLACES_WEB_KEY` in `tool/deploy_web.sh`;
- Android: `PLACES_ANDROID_KEY` plus the signing certificate's SHA-1, in
  the new `tool/build_android.sh`;
- iOS: `PLACES_IOS_KEY`, not wired into an iOS build yet.

Google allows the browser's requests (CORS), so no relay is needed. **The
three keys had no restrictions when created**, and the website's is now in
the deployed page. They must be restricted to their platform (site
addresses / package plus SHA-1 / bundle ID) and given a daily quota.

Checked:
- live website at 1440 px (Anava Park lot with photos and rating) and
  locally at 390 px;
- Android emulator: a linked lot with Google's name and address, an
  unlinked one with ours, and the Waze / Google Maps sheet.
- Realme phone (Android 11): Google's photos with their credit, rating,
  hours, payment methods and map. Google Maps opens with directions; Waze,
  not installed there, opens its web link; Call opens the dialer with
  Google's number. Found there and fixed: in Hebrew Google's hours read
  backwards ("0:00–7:00"), because the time range took the line's
  right-to-left direction. The time is now isolated left to right.

**Navigation, fixed on the phone (2 Oct).**
- *Google Maps:* every web directions link (`maps/dir/?api=1…`) answers
  "Unsupported link" in this phone's Maps app. Android now sends the
  navigation intent (`google.navigation:q=`) to the Maps app by package
  (`android_intent_plus`), so the phone no longer asks "Maps or Waze?". The
  destination is the car park's Google name and address when the page has
  them, so Maps shows it by name; otherwise the exact coordinates, because
  our own names aren't places Google could find. Start: the person's
  location.
- *Waze:* the app's own `waze://` link, starting from where the person is.
  Without Waze installed, the store offers it, instead of Waze's web page,
  which asked for a starting point.
- *Website:* Google's web directions link with the place ID, and Waze's
  live map.

Checked on the Realme: Maps opens straight into driving directions from
"Your location" to the car park by name; Waze opens. The phone is in India,
so neither finds a driving route to Modi'in; in Israel they do. On the live
site, Google Maps and Waze each open in a new tab.

### Small items: Paid tag, leaderboard days, a sample date, panel click-throughs — 1 October

- **Paid tag.** A parking card marked only free lots, so the four paid lots
  looked like ones nobody knew about. Paid lots now carry an amber "Paid"
  tag, and the Municipal card's nearest lot says "Paid" as it said "Free".
  A lot of unknown status carries neither. Checked on the live site.
- **Leaderboard days.** Migration 00043: both step rankings counted from
  the server's UTC date, a day behind Israel's between midnight and about
  3 a.m. They also took one day too many (`date >= today - 7` is eight
  dates). They now take exactly `days` days ending at `step_today()`.
  Checked: a temporary account with 1,000 steps a day for nine days ranks
  at 7,000; the old query gave 8,000.
- **Sample article `light-rail-update`.** Its `published_at`, moved to 28
  Sep by the 28 Sep audit, is restored to 2026-08-17 06:27:19.667537+00 on
  Harshit's go-ahead. The news now leads with real articles.
- **Panel click-throughs, as a temporary super admin on the deployed panel,
  on temporary rows deleted after:**
  - *Info pages:* publishing a page made it readable to visitors, and
    unpublishing hid it again. Tested on a page of our own: the three real
    pages are the client's unpublished drafts and were not touched.
  - *Team:* your own card has a lock instead of the on/off switch, and
    opening it offers no role picker ("only another super admin can change
    your role"). The last-super-admin guard can't be reached without
    demoting real admins; its count was read in the code, not clicked.
  - *Agents:* the menu has Edit and Deactivate only. Deactivating hid the
    agent from visitors, and reactivating brought it back.
  - *Challenges:* activating put the challenge on the Step Counter's query,
    and deactivating took it off.
  - The six actions are in the audit log, which is insert-only, under the
    test rows' names.

### Car parks, from OpenStreetMap's data — 1 October

Harshit asked for the car parks to be in. No list exists for Modi'in:
neither the municipality's website nor data.gov.il has one. OpenStreetMap
maps 148 car parks in the city, almost none named.
`tool/import_parking_lots.py` added 19 of them:
- **Which lots:** public lots of 2,500 m² or more with a named public place
  within 175 m — the two train stations, the water park, the city pool,
  City Hall, Anava Park, the Re'ut farmers' market, Ishpro Center, and
  supermarket centres.
- **Names:** "חניון ליד <place>" ("Parking by …"). That is what the data
  shows and no more. Lots with nothing named nearby are left out.
- **Address, location, free or paid:** the street from the reverse lookup,
  the lot's middle, and free or paid where the map tags it.
- **Left empty:** hours, prices and capacity, which nothing maps.

The parking screens now carry "Map data © OpenStreetMap contributors"
under the list, as the data's licence asks. Registry
`tool/parking_registry.json`, `--undo`. The client edits, hides or adds
lots in the panel's "חניונים".

Checked: the live panel lists 19, and the live parking page shows them at
390 and 1440 px. A test lot entered earlier through the panel's form
appeared on the site and hid correctly, and was deleted.

**The Municipal page's parking card** was a title and an arrow with an
empty lower half. The frame's "Parking Right Now — Modiin Center — High
availability" claims an occupancy nothing measures, so the card was left
empty when there were no car parks. It now shows what the data knows:
- **With the person's location** (checked, never asked for): the nearest
  car park and how far it is, plus "free" when it is. This applies within
  25 km of the city.
- **Otherwise:** how many car parks there are, and how many are free.

Checked: on the live site at 390 px it shows "19 חניונים · 14 מהם בחינם".
On the emulator with a test location in central Modi'in it shows "Parking
by Yeinot Bitan · 0.2 km".

### Panel bugs: shared files, hours, the audit log, the team — 1 October

- **Removing a gallery photo could delete a file used elsewhere.** The
  editor checked only other galleries before deleting the file and its
  library row. It now also asks `media_usage` (00034), which searches every
  table; anything found, such as a logo, a cover or an article picture,
  keeps the file. If it can't ask, the file stays.
  Checked: a temporary business's cover was found as a use, and not found
  once cleared.
- **Opening hours were deleted and inserted again on every save.** A failed
  insert left the business with no hours, every day got a new id, and the
  columns the editor doesn't show (a second opening, a note) were wiped. Now
  each day is upserted on (business, day), and only days the editor dropped
  are deleted. Checked with a temporary business: ids kept, a day updated, a
  dropped day removed.
- **The businesses list stopped at 500.** With the parks there are about
  380; it now pages through all of them.
- **Articles and events didn't reach the audit log.** Articles never logged.
  Events logged only cancelling, since saving and publishing went past the
  shared helper. Create, edit, status, publish and category changes now call
  `recordAdminAction`, as businesses do. Not clicked through: the audit log is
  insert-only, so a test would stay in the client's log.
- **Any admin could manage the team.** Migration 00042: every admin still
  reads `admin_users` and `admin_roles`, but adding, changing or removing a
  member or a role takes a super admin (`is_super_admin()`). Checked with a
  temporary content editor and a temporary super admin, both deleted after.
  What each role may do section by section is the client's decision and is
  not built; all three admins today are super admins.

### Bugs from the day's testing — 1 October

- **The website's Map tab at phone width was a grey page.** The screen used
  google_maps_flutter, whose web version needs Google's script, which the
  site does not load. It now draws AppMap like the other maps: the native map
  in the app, Google's tiles in a browser. The marker code it carried is gone.
- **The step group page in English** squeezed "Average per member" and the
  column headings, and cut names short. Labels may take two lines, the
  headings shrink to fit with room between them, and names wrap.
- **The city leaderboard** wrote "steps" in English in the Hebrew app (now
  the translated label). Its Neighbourhood/City switch rounded its buttons
  left-to-right, so in Hebrew the selected one looked cut off at the card's
  edge; the rounding now follows the reading direction.
- **A park's page on the desktop site** lit "עסקים" in the navbar and showed
  the shop icon in its badge. A park lights nothing, since the navbar has no
  Municipal item, and its badge shows the Municipal page's park icon.

Checked on the deployed site (Map tab at 390 px, a park page at 1440 px) and
on the Android emulator (Map tab and its card, the leaderboard in Hebrew, the
group page in English), with temporary accounts deleted after.

### Google's map everywhere, OpenStreetMap gone — 1 October

Harshit: "remove open street map view with the google maps in entire all
sides and panels". The app's main map was already Google's, and the
website's maps drew Google's tiles (WebMapTiles). Six phone maps still drew
OpenStreetMap: restaurants, events and real estate, an event's and a
listing's venue map, and parking.

They now share `lib/shared/widgets/app_map.dart`:
- **In the app:** Google's native map (Maps SDK for Android and iOS, no
  charge per view), with the design's pins drawn as bitmaps. That is
  `MapPinBitmap`, which can now also draw the restaurants map's round pin.
  Google's own business markers are hidden, as on the website. A detail
  page's small map is still, and uses lite mode on Android.
- **In a browser:** the website's renderer over Google's tiles, as before.

The OpenStreetMap fallback is gone too. With no key, or if Google refuses,
a map shows its background and pins, not another provider's map.
`osm_attribution.dart` is deleted. The municipal places page keeps its
"Map data © OpenStreetMap contributors" line: that credits the data
imported from it, which the licence requires, not a map.

The panel draws no maps. Locations are pasted as coordinates from Google
Maps.

Checked on the Android emulator: all six maps on Google, pins, the selected
card, the parking list moving the map to a lot (two temporary lots, deleted
after), the still venue maps. An iPhone needs the iOS key
(`ios/Flutter/Maps.xcconfig`), as the main map already did.

### SEO: every old address kept, a real page for each, the old titles — 1 October

The client: preserving the SEO "is critical"; the old site's links must be
exported and mapped to the new ones, with "the SEO title, the site name on
Google, etc."

**The map.** `tool/seo_inventory.py` reads the old site's sitemaps, 979
addresses, and its REST API for each item's Yoast title and description. It
matches every address to our database and writes `tool/seo/url_map.csv`,
with old address, kind, matched row, new address and how — the export for
Michael.
- All 665 articles and all 205 businesses keep their exact address.
- Ten articles had slugs the first import mangled into hex. They now have
  their WordPress slugs back (`tool/seo_restore_slugs.py`, undoable).
- The old site's 63 business categories, many of them search landing pages,
  go to the nearest of our 22 categories. The mapping was chosen by hand and
  is marked in the map for the client to review.
- Pages, professionals, agents and apartments go to the matching section.
- 100 addresses moved in all. Each gets a 301 in
  `deploy/nginx/seo-redirects.conf`.

**Old addresses on the new site.** The router answers `/news/<slug>`,
`/business/<slug>`, `/business-cat/<slug>` and `/new/<slug>` by looking the
slug up (`slug_routes.dart`), and drops the old trailing slash.

**A page per address.** The site draws text on a canvas, so a crawler saw
an empty page. `tool/build_seo_pages.py` runs in every deploy and writes
1,022 pages, each the app's `index.html` with:
- its title and description: Yoast's, copied into the panel's SEO fields
  where they were empty (816 rows, `tool/seo_fill.py`, undoable), otherwise
  "<name> - מודיעין בשבילך" as the old site wrote them;
- a canonical on `https://www.modiin4u.co.il` in the old address form, so
  nothing changes for Google when the domain moves;
- Open Graph tags;
- NewsArticle, LocalBusiness, Park and BreadcrumbList structured data, plus a
  WebSite entry with the old site's names ("Modiin4u" and "מודיעין בשבילך");
- the text and links, hidden from the eye under the app.

It also writes `sitemap.xml`, `robots.txt` and `shell.html`. nginx now falls
back to `shell.html` (the app, noindex) instead of `index.html`, which is
the home page now.

Flutter replaced every page's title with the app's name. On the website it
now keeps the served title while the visitor is on that page
(`lib/shared/page_title`, `main.dart`).

**The site name on Google.** The client's answer: "See in WordPress the
site name". WordPress's Site Title (Settings → General) is מודיעין בשבילך,
and that is the WebSite name, the Organization name and `og:site_name`.
Yoast's own site name, Modiin4u, is the `alternateName`, which Google also
reads for site names.

**Not launched yet.** The copies on the IP and sslip.io addresses must not
be indexed next to the live WordPress site, so every page says noindex and
`robots.txt` disallows all. At launch, `SEO_LIVE=1 tool/deploy_web.sh`
opens both.

Checked:
- on the deployed server with curl as Googlebot: pages, titles, canonicals,
  301s, shell, robots and sitemap;
- in a browser: old addresses open the right article, business and category
  pages, with the page's own title kept after the app loads.

Left for launch and for Michael:
- **Refreshing pages.** Pages are rewritten only at deploy. Once live, a
  cron on the server must run the generator, so news published in the panel
  gets its page.
- **The domain.** www.modiin4u.co.il moves to the server: certificate,
  bare domain to www, then submit the sitemap in Search Console.
- **Images.** The old `/wp-content/uploads/` image addresses are not
  redirected.
- **Category landing pages.** The client decides whether any of the merged
  ones should come back as categories of their own.

### Delete, in the admin panel, does not delete — 25 September

Tested the panel properly for the first time, signed in as a temporary
super_admin made for the purpose and removed afterwards. Categories and
articles were taken through a full round: create, edit, publish, archive,
deactivate, delete, each step checked against the table rather than the
screen.

**What works.** Create writes every field. Edit saves. Search filters.
Publishing sets `published_at` — so an article cannot be published without a
date, which used to leave it out of every list ordered by one — and the
anon key can see it immediately afterwards, which is the app. Archiving hides
it from the anon key again. The 500-row cap fix reads "500 מתוך 669 כתבות"
with a working "load more".

**What does not.** *Delete deletes nothing.* Fourteen of the sections mark the
row instead: categories, neighbourhoods, team, ad placements and home blocks
set `is_active = false`; articles archive; businesses close; events,
campaigns, push and agreements cancel; offers expire; listings are removed;
comments are rejected. Only tags, agents and challenges truly delete.

Marking rather than removing is the right behaviour — the client asked for a
trash, and a category taken out outright would take its `entity_categories`
links with it. The defect is that **nothing said so**. Twelve dialogs read
"למחוק את X?" and the menus read "מחק". An administrator pressing it believes
the thing is gone.

Two dialogs made claims that were simply untrue:

- Categories: *"all sub-categories will be deleted too"*. `categories.parent_id`
  is `ON DELETE SET NULL`, not cascade, and the action does not delete
  anything anyway. Both halves false.
- Checked the two that turned out to be **true** and left them alone:
  challenges does cascade to `challenge_participants`, and deleting an agent
  does leave listings in place with `agent_id` set null.

Fixed: seven dialogs now describe what happens to the row and whether it can
be brought back. Eight menu labels changed from "delete" to the word for what
they do — השבת, הסתר, בטל, סיים, הסר. Categories and articles each had **two
menu items doing the same thing**, one of them called "delete"; that one is
gone, along with its unreachable handler.

**And the trash is not wired at all.** `trash` has a screen, a filter, a
restore and an "empty it" button — and nothing writes to it. No provider
inserts, no trigger. It holds zero rows and always will. The provider's own
comment says the original row "lands here with the whole record in
`entity_data`, enough to put it back"; that never happens. The screen now says
so, the way the analytics and flags screens do. Building it is a real feature
and wants the client's go-ahead.

---

### Fourteen maps drawing OpenStreetMap tiles with no credit — 25 September

Walked all 20 public routes on the deployed site watching the browser console
and the failed requests. Nineteen were clean. `/realestate-map` failed to
fetch tiles — which turned out to be OpenStreetMap throttling a burst from
loading map pages back to back, not a defect — but it sent me to the policy,
and the policy found something real.

`tile.openstreetmap.org` is used by **14 screens**, phone and web. Its usage
policy allows that, with conditions. One is not met:

> Display visible OpenStreetMap attribution, typically "© OpenStreetMap
> contributors". Never hide attribution behind toggles or off-screen.

Not one of the fourteen said where the map came from. And the policy is as
plain about the consequence: *"Access may be blocked without prior notice."*
Being blocked would empty every map in the app at once, on both platforms,
with nothing in the code to explain why.

`lib/shared/widgets/osm_attribution.dart` is the credit, added to all
fourteen. It is the plain always-visible kind rather than flutter_map's
`RichAttributionWidget`, which hides the credit behind an "i" — which is the
thing the policy forbids. One widget rather than fourteen copies, so the day
the tile provider changes, the credit changes once.

The other conditions are met: tiles are fetched only as they are viewed (no
pre-seeding), and web pages send a Referer.

**Worth raising with the client before launch.** The policy offers no SLA —
*"Availability is best-effort"* — and a city app's maps going blank on a busy
day is not a risk worth carrying for free. A paid tile provider is a cost
decision, and it wants deciding before residents depend on it, not after.

---

### A "Continue with Google" button that did nothing — 25 September

Found by reading the browser console on the deployed site rather than the
code: every visit logged a failed request to `https://www.google.com/favicon.ico`.

It was the icon on a "Continue with Google" button on both onboarding
screens, and following it turned up three things at once:

- **The handler was `// TODO: Google sign-in`.** Pressing it did nothing.
- **The provider is off.** `/auth/v1/settings` reports `google: false`, so it
  could not have worked even if wired.
- **There is no such button in Figma** — no Google, Apple or Facebook sign-in
  anywhere in the file. It was never designed; it was assumed.

The icon itself was the giveaway: fetched from google.com, which a browser
refuses on CORS, so it fell back to a generic glyph and logged an error each
time. A resident would have pressed a button that looked like the fastest way
in and had nothing happen.

Removed from both screens. Google sign-in is real work if the client wants it
— credentials in Google Cloud, the provider enabled in Supabase, the redirect
listed — and it wants a design first. The `continueWithGoogle` string is left
in the ARB files against that day.

---

### The Hebrew half had drifted too

The first pass compared only English, which was half the job and the less
important half — the residents read Hebrew. Running the same check on the
second argument of every `_t()` found **24 more**, and two kinds that the
English pass could not have shown:

- **`מתווך נדל"ן` with an ASCII double quote** where Hebrew takes a gershayim
  (`״`, U+05F4). Sweeping for it found 58 across 32 files — `סה"כ`, `מע"מ`,
  `מ"ר`, `ממ"ד`, `בד"ץ`, `ע"י` — against 28 already correct. The ARB file was
  right in all 11 of its cases, so the convention was settled and only the
  Dart had fallen behind. All 58 fixed.
- **`קרא עוד` addressing one man** where the app speaks to people in the
  plural everywhere else — `גלו`, `הזינו`, `לחצו`. Now `קראו עוד`.

Also caught one of my own: the home search hint was changed to match Figma in
English and the Hebrew was left behind, so for one deploy the two halves said
different things.

**Seven Hebrew near-matches remain and all seven are correct.** Beyond the
shapes above: `הרשאות` (permissions) and `התראות` (notifications) are one
letter apart and label genuinely different cards — it looked like a bug until
the card was read — and three web pages open with an inviting heading
(`גלו מבצעים לפי קטגוריה`) where the phone has a compact section header.

**Six English near-matches are left and all six are correct**: a heading the phone
wraps with `\n` and the web does not, a unit prefixed on one side
("km · Estimated distance"), a map pin labelled in the singular against a
plural layer name, and one string interpolating `$wait` where the ARB uses
`{seconds}`. The script's own docstring lists these shapes so nobody settles
them by mistake.

Two other things worth knowing: `confirmNewPassword` exists twice in the ARB
under `chooseStrongPassword` and `chooseStrongNewPassword` with identical
text; and the "Check your email" dialog after sign-up has no Figma frame —
Supabase requires the step and the design does not cover that state, so the
dialog is ours.

### The deploy key

`tool/deploy_web.sh` now passes an identity. The server takes a key of its own
(`~/.ssh/modiin4u_deploy`) rather than the default `id_ed25519`, and rsync was
offering the wrong one — which fails as `Permission denied
(publickey,password)`, indistinguishable from having no access at all. Set
`DEPLOY_SSH_KEY` in `.env.local` to override; it falls back to that path.


- [x] **C1** Email sign-in with a one-time code. Sign-in was a local object
      that fabricated a person out of whatever was typed — any address and any
      password let you in, and it was forgotten on the next launch. It is now
      the real Supabase session: `AuthNotifier` listens to `onAuthStateChange`,
      restores the stored session on launch and reads the `profiles` row.
      Password fields are gone from both screens, because there is no password
      in this model. Sign-up carries the name into the account's metadata so
      the profile is created with it. Proven on the device end to end — the
      request reaches Supabase and its rate-limit reply comes back as a
      sentence a resident can read
- [x] **C1a** Migration `00015_auth_bootstrap.sql` — **not yet run.** Nothing
      ever created the `profiles` row, and `full_name` is NOT NULL, so the
      first thing a new account did was fail. Adds the trigger on
      `auth.users`, backfills anyone already there, and adds the missing
      INSERT policy
- [x] **C1c** **Corrected: sign-in follows the design.** It had been built as
      a one-time code, which the design does not have — `Sign In.png` shows a
      password field with "Remember Me" and "Forgot Password?", and
      `Sign Up.png` a password and a confirmation, plus a **Real Estate
      Broker** account type that had been dropped. All of it is back and
      matches. Change Password works, and verifies the current password by
      signing in with it first, because Supabase has no check of its own — a
      borrowed unlocked phone could otherwise change it without knowing it
- [ ] **C1b** Two dashboard settings, and no resident can sign in until both
      are done:
      **(a)** **Site URL** is still `http://localhost:3000`, so the
      confirmation link in the sign-up email goes nowhere;
      **(b)** **custom SMTP**, because the built-in sender allows a couple of
      messages an hour — the live test hit `over_email_send_rate_limit` on the
      second attempt
- [x] **C1d** Email confirmation handled properly. The link now lands on
      `/auth/callback`, a page in this same build that says the address is
      confirmed — a web address rather than the app's own scheme, because an
      email is often opened in a desktop browser where no app scheme exists,
      and a page works everywhere with no per-platform setup. The custom
      scheme stays registered on both platforms, so a link opened on the phone
      can be switched to it later without another release. Signing up also
      offers to send the confirmation again, since someone who loses the email
      is otherwise stuck — they cannot sign in, and signing up again with the
      same address is refused
- [x] **C1e** A password-reset link gets its own screen. It signs the person
      in, so without one the app would open as normal and the password they
      had forgotten would still be the one on the account
- [x] **C2** **Account deletion** — client priority, and required by both Apple
      and Google. The button existed and only signed out. It now calls
      `delete_own_account()`, which removes the `auth.users` row; the foreign
      keys already say what follows, so a listing or an article is detached
      and survives while the person's own reviews, comments, favourites and
      steps go with them. Confirmed twice before it runs
- [x] **C3** Favourites save to the `favorites` table. Every heart in the app
      was decoration — a white circle with nothing behind the tap — and the
      Favourites screen listed six invented rows. One `FavoriteButton` now
      backs all of them, so the same heart appears filled wherever the item
      turns up. The saved keys are held as a single set rather than a query
      per card, since a list of twenty businesses would otherwise be twenty
      round trips to colour twenty hearts; the write is optimistic and reverts
      if it fails. Wired into the home business and event cards, the events
      list, the event hero, both restaurant cards, the business page and the
      Favourites screen itself
- [x] **C3a** The Favourites screen reads the saved rows back out of their own
      tables — one query per kind, and a kind with nothing saved is not
      queried. Real photographs, real ratings, Hebrew dates, and filter chips
      that match what can actually be saved: Bars and Apartments are gone,
      because a bar is a business like any other and there is no property
      table to save from
- [ ] **C3b** Verified as far as it can be without a session: tapping a heart
      while signed out offers sign-in rather than doing nothing, and that
      button opens the sign-in screen. The saved state itself cannot be
      exercised until C1b is done
- [x] **C4** Admin area entry point, behind a role check. `/admin` was an
      ordinary route with nothing in front of it, so anyone who typed the path
      opened the whole control centre — and there was no way in from the app
      at all, so the client could not reach it either. `AdminGate` now asks who
      is there first, and an administrator gets a "Control Center" row in the
      profile menu that a resident never sees. Admin status is resolved through
      the same `is_admin()` the row level security policies use, so the screen
      and the database cannot disagree about who is one
- [x] **C4a** Three tests in `test/admin_gate_test.dart` pin the boundary — a
      resident turned away, an administrator let through, and the gate waiting
      rather than deciding while the session is still being restored. Written
      as tests because this cannot be exercised on a device until C1b is done

---

## 6. Phase D — needs client keys

- [x] **D1** Google Maps on the main map screen, on the client's key. The
      pins are the same ones the app drew before — Google takes bitmaps for
      markers rather than widgets, so the white disc, the coloured inner
      circle and the glyph are drawn to an image and cached per pin, and the
      design is unchanged. Verified on the device: real Google tiles, our
      pins, tap selects and opens the card, and the map pans so the card does
      not cover the pin
- [x] **D1a** The key is **not in git.** Android reads it from
      `local.properties` through a manifest placeholder, iOS from a gitignored
      `Flutter/Maps.xcconfig` by way of Info.plist. Confirmed by unzipping the
      built APK: the key is in the packaged manifest, the placeholder is
      resolved, and nothing tracked contains it. A build without the key still
      compiles — only the map stays blank
- [x] **D1b** Billing is working. The map draws normally, with no "for
      development purposes only" watermark, which is what an unbilled project
      renders
- [ ] **D1c** Three further map screens — restaurants, events and real estate
      — plus the small map on the event page are still on `flutter_map`, so
      they draw open-source tiles. They work; they just do not match. The
      package stays until they are moved
- [ ] **D1d** Location itself: `geolocator` is added and the permissions are
      declared, but nothing asks for it yet. "Near you" and distance need it,
      and it should be gated on the Access switch from E1a
- [ ] **D1e** Before release, one key per platform. A key carries only one
      application restriction — Android, iOS or referrer — so a single shared
      key cannot be locked down. Also rotate this one: it was pasted in chat
- [ ] **D2** Persona AI chat on the home search bar, including the conversation
      screen, which does not exist in the design set

---

## 7. Phase E — admin panel on live data

- [x] **E1a** The person's own half of **notifications and access**, which is
      what the client's phrasing points at: the four notification switches were
      held in the widget and forgotten the moment the screen closed. They write
      to the profile now, behind a master switch — with notifications off the
      topics below dim, because they cannot apply. A new Access section
      exposes the `location_enabled` and `health_enabled` columns that were
      already on `profiles` and had nothing driving them. Signed out, the
      switches dim and say why rather than pretending to remember. Four
      switches flipped quickly are four state changes and one write, not four
      writes racing each other to the same row
- [x] **E1b** Migration `00016_notification_preferences.sql` — run; its
      profile columns and `device_tokens` were replaced by 00045's devices.
      Adds the four topic columns to `profiles` and a `device_tokens` table:
      there was nowhere to record a device, so a push campaign had no one to
      send to. Booleans rather than one jsonb column, so an audience can be
      narrowed with an ordinary indexed WHERE
- [ ] **E1c** Actual delivery — built 2 Oct (00045, `push-dispatch`,
      `lib/core/push/`; see "Push notifications" above). Waiting on the
      Firebase project's keys and Apple access, then a device test
- [ ] **E1** **Notifications and access** — client priority. The screens
      (`admin_push_screen.dart`, `admin_team_screen.dart`) and the tables
      (`push_campaigns`, `push_automations`, `admin_roles`,
      `admin_role_permissions`, `admin_users`) already exist
- [x] **E2** Businesses and articles: create, edit, publish, delete, with
      image upload to the `media` bucket. Businesses gained an opening-hours
      tab with a fill-the-week shortcut and a category picker
- [x] **E3** Twenty-one of twenty-three sections on live data. Fifteen were
      the same four operations against invented rows, so that shape is written
      once in `AdminTableNotifier`. The two left are `flags`, which has no
      table, and `data`, which is only the dashboard's aggregates
- [x] **E4** The control centre is web only. All 23 of its screens had been
      compiled into the mobile app that goes to Play

---

## 8. Phase F — language, quality, release

- [x] **F1a** The groundwork for both languages: ARB files, a locale kept on
      the device so it holds before anyone signs in, and the switch. Sign-in,
      settings and the language screen are translated. The language screen had
      offered eight languages, six of which did not exist and did nothing when
      chosen
- [ ] **F1** The remaining strings — roughly a thousand across the mobile
      screens, in the same shape as the ones already done;
      32 mobile screens are currently English-only while the app is locked to
      Hebrew RTL
- [x] **F2a** The admin panel opened in a browser for the first time, at
      desktop width. It renders as intended — sidebar, tabs, live list reading
      "220 עסקים" — and two faults showed that a phone cannot show: the
      images (B5a) and the slugs (B5c)
- [x] **F2b** Sign-in, sign-up and reset stretched their fields across the
      whole window on a desktop browser. They were drawn for a phone and
      never constrained. All three now hold to 430px and centre
- [ ] **F2c** Flutter's service worker caches the whole bundle, so a
      deployment can leave someone on the previous version until they clear
      it. Worth settling before the first deploy to Kamatera
- [ ] **F2** Device and browser testing, analytics, performance
- [ ] **F3** Signed release builds, store listings, submission

---

## 8b. Performance

- [x] **Fonts are bundled.** The app was downloading 1.6 MB of Rubik, Inter and
      Nunito over the network on first launch, because 1,937 `GoogleFonts.*`
      calls had nothing to resolve against locally. Text rendered in a fallback
      until the files landed, then re-rendered. The eleven weights actually used
      now sit in `assets/google_fonts/`, named the way the package looks them up
      (`Family-Variant.ttf`, not a weight number), and
      `GoogleFonts.config.allowRuntimeFetching = false` in `main.dart` keeps it
      that way. Verified: a fresh install downloads nothing.
- [x] **Home screen rebuilds are scoped.** Each row is a `_ProviderRow` widget
      that watches its own provider, so one table changing no longer rebuilds
      the whole page.
- [x] **Text styles no longer go through google_fonts.** All 1,937
      `GoogleFonts.rubik|inter|nunito(...)` calls across 94 files became
      `TextStyle(fontFamily: AppFonts.x, ...)`. The package resolved the family
      and built a style on every call, and those calls sit in `build` methods
      that run every frame. The families are declared in `pubspec.yaml`, so
      `fontFamily` resolves directly and nothing imports `google_fonts` any
      more. This also dropped the profile APK from 132 MB to 116 MB, because
      the font files were being bundled twice.
- [x] **Home scrolls lazily.** It was a `Column` inside a
      `SingleChildScrollView`, so every section laid out whether or not it was
      on screen; it is a `ListView` now.
- [x] **Display refresh rate.** The handset runs at 90 Hz for every other app
      but was giving this one 60 Hz — `mActiveModeId=1` with the app open,
      `mActiveModeId=2` on the launcher. ColorOS leaves an app at 60 Hz unless
      it asks, so `MainActivity` now requests the fastest mode, before
      `super.onCreate` so the engine reads the new rate at start-up.
- [x] **Release builds work again.** R8 was failing on the Play Core classes
      the Flutter embedding references for deferred components, which this app
      does not use. Added `-dontwarn com.google.android.play.core.**` and the
      matching keeps to `proguard-rules.pro`. Release APK is 74.5 MB against
      116 MB for profile.
- [x] **Renderer.** Impeller and Skia measured within noise of each other on
      this device, so Impeller stays — it is where Flutter is heading.

### What the measurements said

A frame-timing probe on `SchedulerBinding.addTimingsCallback`, scrolling the
home screen in a release build at 90 Hz:

| | median |
|---|---|
| UI thread (build and layout) | **0.7 ms** |
| Raster thread (painting) | **16.6 ms** |
| Total | 27.1 ms, about 37 fps |

The UI thread is free — there is nothing left to win in Dart. The raster cost
is identical on the home screen and on a plain list, under Impeller and under
Skia, in profile and in release, which makes it a fixed per-frame cost rather
than anything in the widget tree.

For context, the phone's own launcher reports 56% janky frames on the same
run. It is a 2019 mid-range handset at 30% battery.

**Confirmed on a second device.** The same release build, the same scroll,
measured on a Redmi running Android 16:

| Device | Frames over budget, same test |
|---|---|
| Realme XT, 2019, Snapdragon 712 | 381 |
| Redmi, Android 16 | 0 – 2 |

So the app scrolls smoothly on current hardware. The jank was the old handset,
not the widget tree — which the 0.7 ms UI thread already suggested. Nothing
further to do here; revisit only if a current device shows jank.
- [ ] Measure properly with DevTools in profile mode before doing more. Frame
      timing through `dumpsys gfxinfo` and SurfaceFlinger returned nothing
      usable on this handset, because Flutter renders to its own surface.

### Likes, "helpful", owner replies, a review taken back — 25 Nov (00089)

The client (24 Nov): comments and reviews should feel like Facebook or
Instagram, to draw residents in; he approved likes, "helpful" on reviews,
the business owner's replies with a badge, editing or removing one's own
review, and a smoother review list. The ♥ stays saving to Favourites; a like
is a 👍 beside it (Harshit, 25 Nov).

- **Likes (`reactions`, 00089):** on articles (the bar under the story),
  businesses (the rating row), comments and replies, and reviews; "Helpful"
  on reviews. Only published things can be liked, not by a blocked account,
  one each. A screen's buttons ask for their counts together — one request
  for the counts and one for "mine" per screen, not per item. A tap shows at
  once, is put back if refused, and a second tap waits for the first.
  Signed out, it offers sign-in. App only, as with all accounts.
- **Owner replies:** `reply_to_review` lets the business's owner (or an
  admin) answer a published review in `admin_response`; empty text takes it
  away. The app shows it under the review with an "Owner" badge, or
  "Modiin4u" for the team's; the panel's own reply is switched back on.
- **One's own review:** Edit opens the review sheet with its stars, words
  and photos (new photos up to four in all); saved, it goes back to the
  queue (the guard, 00075). Remove calls `withdraw_my_review`: hidden — in
  the panel's trash, not deleted — and the form to write a new one returns.
  Only that function sets `withdrawn_at`; a review restored from the trash
  is no longer withdrawn.
- **The review list (phone):** Newest · Highest rated · Most helpful, five
  at a time, the next five coming in as the reader nears the bottom of the
  page (25 Nov, as the client's list asked: "loading more as you scroll");
  "Show more" stays for a page too short to scroll. The notification's review
  is always among those shown; every action under a review or comment at
  least 44 high.
- Tested on a local copy of the tables involved, 27 of 27 (likes only on
  published things, privacy of who liked, owner and admin replies, edits
  back to the queue, withdrawing and restoring). Production needs 00089
  applied before an app with this ships.

### Notifications for likes and answers, and "My activity" — 25 Nov (00090)

The client's "later" items, asked for now (Harshit, 25 Nov).

- **Notifications (00090):** a like on your review or comment, "helpful" on
  your review, and an answer to your review — the owner's ("The business
  replied to your review") or the panel's ("Modiin4u replied…") — tell you.
  They go to 'profiles', the audience behind the "Replies to my reviews"
  switch, so one switch covers what others do with your writing. Who liked
  is not said (likes are private). Once a day per item and kind, so ten
  likes in an hour are one notification and a like taken back and given
  again is not two; your own like tells nobody; rewording an answer or
  removing it tells nobody. Likes on articles and businesses have no writer
  to tell. Tested in a transaction rolled back on production, all cases.
- **Applying 00090 changes the live app at once:** an answer written in the
  panel starts telling the reviewer, with the app as it is in the stores.
- **My activity** (menu, signed-in residents): your reviews and comments,
  newest first, each with its place, its state (waiting for approval, not
  published), likes, "helpful" and whether it was answered; tapping one opens
  it where it was written. A withdrawn review is not listed; a reply whose
  review is no longer shown is left out, having nowhere to open. Profile's
  older "My activity" row still leads to the step counter.
- **The website (Next.js):** what the app adds, the site shows (Harshit, 25
  Nov: every app feature goes to the site too). Reviews carry their likes,
  "helpful" and the answer with its "Owner" / "Modiin4u" badge, and sort by
  "Most helpful"; an article's comments section is always there, with likes.
  Writing stays the app's: 👍, Helpful, Reply, "Write a review" and "Write a
  comment" each open a prompt to get the app with the store badges (the
  client, 25 Nov: show the comments and the way to answer, and lead to the
  app). Then the rest, so the site matches the app: the article's and the
  business's own 👍 with its count, the phone-width review list sorted
  (Newest · Highest rated · Most helpful) and loading as it scrolls, "Rate
  this neighbourhood" (the prompt), and /my-activity/ behind the site's
  sign-in (Messages' session), linked from the phone menu and Messages.

### App performance, measured — 24 Nov

Audited first (startup, requests, the database's own statistics), then only
the app-code changes approved; the database's access rules and the large
category images are measured and waiting for a separate decision.

**Measured on the OnePlus 6T, profile build, signed out** — requests counted
from production's `pg_stat_statements` (PostgREST's per-request statement,
net of an idle window), data from the phone's per-app counters, "row ready"
by screenshots until Home's first row stops changing. Results are in the
report of 24 Nov; the method is repeatable.

**Changed (app code only):**
- Splash: Home's reads start while the logo shows (the same requests,
  earlier — none extra; no location prompt).
- Sign-in: the profile was read twice on a launch with an expired token (the
  stored session, then its renewal); the admin and owner checks run
  together; favourites and preferences reload on a change of account, not on
  any change to the profile.
- Business categories and their links: one shared read each (Home, the
  Businesses tab, Restaurants, the directory each read them themselves);
  Home's restaurant row starts its reads together; the links are read a
  thousand at a time (the server stops at 1000 rows without saying so).
- News: one read of every article link instead of one per category (9 per
  open), kept two minutes after News closes; article filing reads only the
  category's names, a thousand at a time.
- Events: only from today on (the list read every event ever published, and
  its one reader dropped the past ones).
- A return to the app: the forced-update and deleted-account checks run after
  two minutes away, as the rest of the refresh (they ran on every return).
- Home's badges (bell, messages): kept 60 s across tab switches; a new
  message or a return still refreshes them at once.
- Keyboard: the business and event pages no longer rebuild whole on every
  frame of the keyboard (`MediaQuery.paddingOf`); the comment box rebuilds
  only its Send button while typing.
- Images: the business page's cover is decoded at the size drawn; the wide
  (tablet) layouts decode at the size drawn in the app (`nativeDecodeWidth`;
  the web is unchanged); Urban Profile place photos (at least 3x, for the
  saved card), review avatars, the blurred profile header.
- Smaller: the voucher clock ticks in its own widget; the theme is built
  once; article links keep one recognizer each; event categories and the
  map's four lists are read together; providers watch the account's id, not
  the whole account.

**Not changed, waiting for a decision:** the database's access rules
(`is_admin()` per row — 14 ms against 1.2 ms on the article list),
re-compressing the 26 category images (3.5 MB each), keeping Google Places
answers for the session (Google's terms), disk caching for the tablet
layouts' images.

### Alt text for gallery photos — 19 October

The Media library already had an alt-text field, and the business page reads
it. The gallery editor in a business's or neighbourhood's form had none, so a
photo added there could not be described without opening the library. Each
thumbnail now has a small alt-text box (`media.alt_text`, one language, 125
characters); it is saved with the form, and only for photos whose text changed.
Not done: a neighbourhood page still uses its name as alt for every photo (the
site reads only the addresses), and single pictures (event, article, offer,
cover) have no alt field — the site uses their title or name.

### App links and sign-up links on www — 22 Oct (for build 7)

Build 6 was already on Play, so these wait for build 7. Android's verified
links now claim www as well as app.modiin4u.co.il for `/join/`, and `/u/`
(Urban Profile) is verified too — it was left unverified on 9 Oct, when www
was still WordPress and could not serve assetlinks.json. The interim sslip.io
host is dropped: it is being retired, and on older Android one host that
fails verification stops them all. Both hosts serve assetlinks.json with
Play's key and the debug key. The phone build scripts now pass
`AUTH_REDIRECT_URL=https://www.modiin4u.co.il/auth/callback` (in Supabase's
allow-list); the code's default (app.modiin4u.co.il, which only redirects to
www) stays, as the panel's web build shares it. Tested on an emulator: both
hosts `verified`; a www `/u/` and a www `/join/` link opened the app with no
chooser; `/news/` still opened the browser. iOS already lists www in its
entitlements; its sslip.io entry is still there.

### Play Console's recommendations for build 6 — 26 Oct (in build 7)

- **Edge-to-edge:** `enableEdgeToEdge()` in MainActivity, so Android 8–14
  draw like 15+ (where targeting SDK 35+ enforces it). Checked on Android 14
  and 16: headers under the status bar, tabs clear of the navigation bar.
- **Deprecated window-colour APIs** (`setStatusBarColor` and the like): all
  in the Flutter engine (FlutterActivity, PlatformPlugin) and Google Play
  services, none in our code. They go when Flutter and Play services move
  off them; nothing to change here.
- **Bitmap downsampling:** from the file_picker plugin (`FileUtils`) and the
  Chromium WebView support library, decoded with build 7's mapping file.
  Third-party; left.
- **R8:** `android.r8.optimizedResourceShrinking=true` (gradle.properties).
  Resources named only at run time — the notification icon and colour that
  push-dispatch names — are kept in `res/raw/keep.xml`. A release build
  worked on a device (map, pins, businesses, articles). Android Gradle
  Plugin 9 is not supported by Flutter 3.35; stays at 8.11.

### A broker's link on every listing they publish — 26 Oct (00085)

The client: a broker adds a link once, and it appears on every property page
they publish. Harshit's answers: the broker enters it, and it reads "Visit
broker's website" (לאתר המתווך). It is kept on the broker's profile
(`profiles.broker_url`), not on each listing, so changing it changes every
listing at once. Brokers are app accounts (`profiles.is_broker`), so the
field is in the app's Edit Profile, for brokers only; a bare `www.…` gets
`https://`, anything that is not a web address is refused there and by the
column's check (http/https, 300 characters). Profiles are private, so the app
and the site read the link through `listing_broker_link()`, which returns
only that field, and only for an active listing marked as a broker's whose
owner is still a broker and not blocked. The panel's Edit user shows the link
for a broker and can correct or clear it. The button sits under Contact on
the app's and the site's listing pages; on the site it opens in a new tab,
`rel="nofollow ugc"`, since the address is the broker's, not ours. A listing
the panel enters for an agent (`real_estate_agents`) has no link: those
agents have no account.

28 Oct, from a bug check: the site and the wide-tablet screen dropped the
link on a listing that names no contact (the card was skipped whole), while
the phone app showed it alone; now every layout shows it alone there. The
app reads the link again each time a listing opens (`autoDispose`), so a
broker who changes theirs is not shown with the old one until a restart.

### A business page's logo and its buttons — 29 Oct

The client, from his phone: the logo was enlarged instead of fitting its
circle, and "ניווט" invited more than the phone and the website, which
should be the other way round.
- **The logo is shown whole** (`contain`, not `cover`) on the site's phone
  and desktop pages and the app's phone screen (the wide-tablet screen
  already did). A square logo still fills the circle with no white ring,
  as he asked on 11 Oct; a wide one (Eyal Levi's is 1280×289) is no longer
  cut down to its middle letters.
- **The phone leads:** "התקשרו" is the solid button, "לאתר" an outlined one
  beside it (solid when there is no phone), and directions a circle at the
  end with Messages, WhatsApp and Instagram. With neither a phone nor a
  website — a park — directions stays the button. The circles wrap to a
  second line on a narrow phone rather than run off it.

### Three app fixes from end-to-end testing — 30 Oct

Found testing the app on Android and the iPhone simulator.
- **A way back from Real estate.** It is a page of the tab shell opened with
  `go`, so there is nothing behind it to pop: Android's Back closed the app
  (the shell let Back exit from any page it counts as Home), and on an
  iPhone the arrow, shown only when there was something to pop, never
  appeared. Back now exits only from `/` itself, and the arrow is always
  there and goes home. Its header row had no width, so the arrow would have
  sat on the title.
- **English names in a list's search.** The search in a category or the
  restaurant list, and the restaurants map's, matched only the name shown —
  the Hebrew one in Hebrew — so "pizza" or "teddy" found nothing there
  though the home search found them. They now match both names, as the
  map's own search already did.
- **A deleted listing's photos.** Deleting a listing from My Apartments
  removed the row and left its uploaded photos in storage for good. The
  owner's own `listings/<id>/…` files are now removed with it; one that
  cannot be does not fail the delete.

### Three banners on the article page — 4 Nov

The client: banners at the beginning, the middle and the end of the article
page, replaceable from the panel, and right on a phone. Migrations 00086 and
00087.
- **From Articles, article by article, with defaults.** First built as
  three campaign slots under Campaigns (00086); he manages them from
  Articles. Each article's editor has a "באנרים בכתבה" card — top, middle,
  end, each a desktop image, an optional phone image and an optional link —
  kept in `articles.banners`. "באנרים לכל הכתבות" on the Articles screen
  sets the defaults (`article_banners` in app_settings), shown in any place
  an article leaves empty. Empty in both, a place draws nothing — no grey
  boxes, no invented ads. The three campaign slots are switched off, not
  removed (00087).
- **Only web addresses** count, for the pictures and the links, on the site
  as in the panel's check: nothing else saved there becomes a link.
- **Saving** sends only what changed, so a banner-only edit writes only
  `banners`, which the publish trigger does not watch — no notification.
  The editor compares the banners by their contents: `==` on two maps is
  never true, and every save would have rewritten them.
- **The middle** is the end of the top-level paragraph nearest half the
  story's text — never inside a list, table, quote or figure. A story needs
  four paragraphs or more, and the break must fall between a quarter and
  three quarters of the way, or it gets no middle banner (it would sit on
  the end one). Of the 692 published stories, 577 get one.
- **Phones.** Below 1100 px (the site's phone layout) the phone image is
  shown in place of the desktop one, which on a phone is a thin strip;
  without one, the desktop image fills the width. Sizes in the panel:
  desktop 796×228, phone for example 800×500. `active_banners()` also
  returns a campaign's mobile image now, for later use.
- **Media check.** The panel's unused-file check (00034) searches json
  columns, so a banner's file is never cleared away as unused.
- **The app** shows the same three on its article screen
  (`article_banner.dart`): the article's own or the default, the phone
  image on a phone, the middle one by the same rule (`MArticleBody.
  middleCut`), a tap opening the link outside the app. The defaults are
  read again on each article opened, so a change shows without restarting
  the app. It reaches people with the next store build.

### The article editor keeps paragraphs — 4 Nov

Found in the end-to-end test after the branches were merged. The HTML
reader under the panel's editor (flutter_quill_delta_from_html) takes `<p>`
for inline text and starts a new line only before a heading, list, div,
quote or code block. So an article opened in the editor showed its
paragraphs run together, and typing anything saved them as one paragraph,
which also cost the article its middle banner. It had been so since the
editor came in (7 Oct); merely opening and saving never wrote the body, and
no article edited since the launch was found merged.
- `editorDelta` (`editor_html.dart`) reads both an opened article and a
  formatted paste: every top-level element that is not inline text starts
  its own line.
- Checked by reading all 694 bodies in and out again, without saving: 633
  came out different before, 61 after. Those 61 hold what the editor has
  never had a form for — tables (the Shabbat-times box), lists nested in
  lists, paragraphs inside a quote or a wrapper `<div>` — and the reader
  still runs their lines together or drops some (a nested list loses the
  line above it). For those articles the editor's HTML view is the safe way
  to edit.

### The clock over a detail page's photo — 4 Nov

Harshit, on an iPhone: the article page "goes under the Dynamic Island".
Only the pages that open on a photo do — a business or restaurant, an
event, a listing, a neighbourhood, a deal, an article — and they do it on
purpose: the Figma frames run the photo up to the top edge, and the buttons
already sit below the island. What was wrong was the clock and the battery,
drawn black by the light theme, which could hardly be read on a dark photo.
He chose to keep the photo to the top and make them readable (not to start
the photo below the status bar).

`StatusBarScrim` (21 Oct: the white strip once the photo has scrolled away)
now also turns the clock white while the photo is under it, over a soft
black shade at the top that ends just past the status bar, so the round
buttons keep their white; it turns dark again with the strip. Home (the
blue header) and Profile (the veiled photo) keep white icons without the
shade. The event page, which had no strip, now has one. Under every page,
`main.dart` sets a dark clock: the phone keeps the last style it was given,
so a white page with no bar of its own would otherwise keep the white clock
of the photo page before it. Checked in the iPhone simulator: event,
article, business, listing at rest and scrolled, then News and Municipal.

### A portrait cover on a business page — 4 Nov

Harshit: Eldad Nona's page (a refrigerator technician) showed a strip of
his shirt — the head cut off — because the cover fills its frame
(`object-cover`) and his photo is a portrait (900×1200) in the desktop's
page-wide band, about 1440×550: a third of the photo's height was left. The
phone's 260-tall header lost two thirds of it too.

`CoverPhoto` (`site/src/components/business/ui.tsx`) keeps filling the frame
as the design draws it, unless the frame is more than 1.6 times wider than
the photo (filling it would keep less than about 60% of its height): then
the photo is shown whole over a blurred copy of itself. On the desktop it
sits on the side away from the name (left in Hebrew), on the phone in the
middle. A wide cover (16:9 in the desktop band is 1.47) is drawn exactly as
before. The shape is only known once the photo is in, so it fills until
then. Checked locally at 1440 and 390 px on his page and on a wide cover.
The app's business page has the same 260-tall header and is not changed.

The business cards in the lists (`BusinessCard`) cropped him the same way
(Harshit, the category page). The shared `Photo` takes the same rule as an
option (`whole`), on for that card only; the restaurant, home and deal cards
that share it are unchanged. On the desktop's 1.9-wide card 10 of the first
30 businesses in the directory are photos narrow enough to switch: portraits
taken on a phone (the technician, a shawarma cook, a lawyer), now shown
whole. The phone's list has square thumbnails, where none switch.

### Unstyled pages after a deploy — 4 Nov

After the deploy of the cover fix, live pages came up without their styles
(Harshit's screenshot of a category page) or as "Application error". nginx
keeps a copy of each page for up to a day and, once a copy is past its
minute, serves it while it fetches a new one (`proxy_cache_background_update`
with `use_stale updating`, proxy.conf). That old copy names the old build's
CSS and script files, and `rsync --delete` had just removed them: 404. Each
page mended itself after one visit, so every page cached before the deploy
broke once, for whoever came next — after every deploy until now.

`deploy_site.sh` now keeps the old builds' `.next/static` files (an rsync
protect rule) and removes the ones more than a week old; their names carry
a hash, so an old file never stands in for a new one. For this deploy the
old files were already gone: the pages heal as they are visited, or at once
by emptying `/var/cache/nginx/modiin4u-pages` on the server.

### Next.js 15.5.29 and the server's image library — 5 Nov

The security review (5 Nov) found the site on Next.js 15.5.27, which
`npm audit` flags for GHSA-2464-fhr4-w9xw: remote code execution through the
image resizer (`/_next/image/`) when SVG files are involved. The resizer is
public, and residents can upload files into the storage it reads. Harshit:
fix this one only. `next` and `eslint-config-next` are now 15.5.29, the
newest of the 15.5 line (no move to 16).

The deploy installed the server's Linux image library (`@img/sharp-linux-x64`
and its libvips) only when it was missing, so whatever sharp a build
brought, the server went on with the first one it ever had, and fixes in
the library never reached it. `deploy_site.sh` now installs it again
whenever its versions differ from those the build's sharp names, and prints
the versions the site will load (the deploy stops if it cannot load them).

Checked locally on the production build (`--build-only`, run as the server
runs it): the pages render with their styles and no script errors; a stored
photo is resized at the site's widths to the same bytes the live site
gives; an SVG, another host and the metadata address are refused (400).
`npm audit` still names the postcss that Next bundles (high): it runs only
while the site is built, on our CSS, not on anything a visitor sends.

### The panel's searches and its trash and activity log — 6 Nov

The panel's end-to-end test (6 Nov) found typed searches answering wrongly
in eight sections — articles, businesses, real estate, neighbourhoods,
municipal places, categories, car parks and campaigns. Their debouncer's
`_pending?.ignore()` cancels nothing (it only silences errors), so every
letter still sent its own query 400 ms later and whichever came back last
won: usually the first letter's, slowest because it matches the most.
Typing "פאנל" in Articles listed 480 articles; pasted, the same word found
the one it should. Those eight now use the debouncer events, deals and push
already had: a timer cancelled by the next letter, and when the screen
closes.

The trash and the activity log are kept for the whole session, so an
article archived after the first visit was missing from the trash until
Refresh was pressed, and four new actions left the log at "193 records".
Each now reads its list again when it is opened, with the filter back on
"All" as its chips show.

Checked on a local build against the live database: in all eight sections
a word typed letter by letter and the same word pasted give the same count;
a row archived and a log entry added while the screens were closed appear
when they are opened (13 → 14 items, 193 → 194 records). The test rows and
the temporary admin were removed after.

The debouncer only helps while letters come faster than 400 ms. Typed
slower, or with a pause inside the word, each search still goes out, and
Articles, Businesses and Media — the three sections with their own loading
code rather than AdminTableNotifier — kept whichever answer came last. The
other six sections of the eight were already safe: AdminTableNotifier
numbers its loads and drops one a newer load has overtaken. The three now
do the same. The website had one box like it, the places search in the
Urban Profile steps (`UrbanSteps.tsx`); it now ignores an answer for text
that has since changed, as the app's version already did. The app's own
search boxes were checked and need nothing: they filter what is loaded, or
are Riverpod providers that drop a superseded answer themselves.

Checked live after the deploy, typing a letter every 600 ms with the first
letter's answer held back 3 s in the browser, so that it lands last. Before
it, "פאנל" in Articles listed 479 articles, the answer for "פ". After it:
Articles shows "פאנל"'s own 0, Businesses "פיצה"'s 11 (not "פ"'s 180), Media
"logo"'s 0, and the website's places search "קפה"'s 3 (not "ק"'s 20). A
browser holding the old service worker kept running the old panel until its
cache was cleared, as deploy_web.sh warns. The temporary admin was removed
after.

### Panel lists read again when opened; overtaken loads dropped — 6 Nov

Every section's list was kept for the whole session, which was found for
the trash and the activity log this morning and is true of all of them. On
the live panel a report filed while Reports was closed was still missing
when it was opened again (4, not 5) and appeared only after the page was
reloaded; Reports and Comments had no Refresh button either, so a moderator
could miss what residents sent in. The list also kept its search: reopened,
Articles showed an empty box and "All" over the last search's rows.

The section lists are now `autoDispose`: a section's list is let go when the
section is left and read anew when it is opened, so every visit is like the
first, which was always right — rows as they are now, with no search and the
filter on "All", as the screen shows. Each list is used only by its own
screen (Users by the dashboard's Users section), and editors open over the
panel's page without taking it down, so a list stays alive while its editor
is open. Trash and the activity log keep the reload they got this morning.
Reports and Comments have a Refresh button, as Trash has.

The same race as the searches, in three more places, now dropped by counting
loads:
- Trash tabs: "All" reads seventeen tables, one kind reads one, so a tab
  clicked while "All" was loading had its list replaced when "All" answered.
- Tags: the usage counts are read after the list, and an older load's
  counts could land last and put its rows back.
- The app's favourites and notification settings, which reload when the
  person signed in changes: a read started for the previous person could
  land after the switch and show their saved items, or their settings,
  which a change then saved to the new account.

The website's resident profile (`/u/<name>`) said "This profile is private"
when the read failed; it now says it could not be loaded, with Try again.

### What the panel reads — 6 Nov

A read-through of what the panel asks the database for (the other session's
audit, the same day) found it reading far more than it shows:

- **Articles** read every column, the whole body of 500 articles among them,
  to draw a table of titles. The list now reads the twelve columns it shows;
  the editor reads the article whole when it is opened, because an editor
  opened on the list's row would have saved an empty body over the real one.
- **Promotions** made one `promotion_target` call per request, up to 200 at
  once. It now reads the businesses, deals and jobs named, one query per
  kind, and picks the title and picture as that function does.
- **Users**: "Banned" and "Verified" picked from the newest 500 profiles in
  the browser; the database is now asked (`setColumnFilters`, new on
  AdminTableNotifier, sets several column filters in one load).
- **Media** counted every row for its totals on every load, each search
  included, and ran `media_usage` — which searches every text column of
  every table — each time a file's details were opened. The totals are
  counted once a visit and after an upload or a removal; usage is kept per
  file for the visit, while a removal still asks afresh before it deletes.
- **Thumbnails** in Articles, Businesses and Push loaded the full upload for
  a 40-pixel picture; they use NetworkPhoto, the website's resizer at the
  panel's address (no Supabase resizing).
- **Overview → content**: the totals were summed from one read, which stops
  at 1000 rows (695 articles today). Every row is now read, a page at a
  time; the database's own sums are switched off (PGRST123).

Also: Reviews kept a debouncer whose `ignore()` cancelled nothing, so its
search went out once per letter; it now uses the list's own. Trash and the
activity log read their list twice on opening (the reload added this
morning came on top of the first read); they are `autoDispose` like the
other sections, which makes the reload unneeded. The resident profile page
shows the sign-in prompt again when the person signs out after a failed read.

Checked on a local build against the live database: the Articles request
names its columns and an opened article has its body; "Verified" asks for
`is_verified=eq.true` and shows the 4; Reviews sends one search for a word;
Trash reads once on opening; Media counts its totals once and opening a
file's details twice asks `media_usage` once; the content totals read in
pages and show 598 of 695 articles with views. Promotions has no requests
today, so its new lookup was not exercised.

### What the app and the website load — 6 Nov

A check of what each part asks of the database and of a visitor's phone
found the app doing the most needless work, and the website sending more
than its pages need.

The app:
- Every launch fetched the businesses, all the articles, the listings and
  the jobs twice. The items a person has hidden were read after the lists
  had started, always as a new set, and each list threw away its first
  fetch and sent it again. They are read before the app starts now, and
  set only when they differ.
- Home's news row read every published article (693, about 830 KB) to show
  the first few. It reads twelve, as the website's phone home does, with
  "See all" for the rest. The business list keeps all its columns: search
  and the bar filter read the full description, so leaving it out would
  change what people see, for a saving of about a fifth.
- The hourly renewal of the sign-in token read the profile again with three
  queries and set a new user, and every screen watching the account
  reloaded its own data. A renewal for the person already loaded is
  ignored.
- A return after two minutes refetched every list ever opened, because the
  News lists, the map's pins and the nearest car park held on to them. They
  are let go when their screen closes, so a return reads what is on screen.
- News kept its category links for the whole session, so a new article
  never reached its category until a restart. They are read again when News
  opens, on pull-to-refresh and on a return. Home and Events had no
  pull-to-refresh and have one now, and Events' Retry fetches again rather
  than handing back the same failure.
- Business thumbnails, deal logos, the restaurant map's covers, comment
  avatars, article photos and banners are kept on the phone and decoded at
  the size drawn. Several were fetched again on every visit, and the
  thumbnails were decoded at full size. The originals are still what is
  downloaded (9 Oct): small copies are for when they are stored at upload.

The website:
- Every page loaded supabase-js, about a quarter of its JavaScript, for the
  header's Messages icon and the bell. The bell's calls are now plain
  requests, and the header loads the library only for a browser that has
  signed in.
- The directory drew all 228 cards and hid most of them. It draws the ones
  shown and keeps the rest as plain links for search engines, which takes
  the page from 1.2 MB to 0.7 MB.
- Cards, the nav and the footer no longer prefetch. Every page is drawn on
  request, so a prefetch only reached the server past its cache.
- Search stops at a hundred businesses and a hundred articles, as listings
  did.
- The category links are read a thousand at a time, because a single read
  stops at a thousand (627 today).

Not done here: nginx sends the page data for in-site navigation
(`text/x-component`) uncompressed, at 360–380 KB a click. That needs one
line in `gzip_types` on the server, and is the client's to approve.

Checked on the iPhone simulator against the live database, with a
temporary request log since removed. A cold launch sends each list once,
fourteen requests in all, and the news row asks for twelve. After News was
opened and closed, a return after two minutes read only Home's rows, not
the 693 articles. Reopening News read its category links again. The
website was checked on a local production build in one browser: the
directory, search, the bell, and sign-in with a resident account made for
the test and removed after. The token renewal and the pull gestures could
not be driven in the simulator, and were checked by reading the code.

### Panel writes that must reach a row; the events empty state — 6 Nov

Row-level security refuses a write by matching no row, and the write then
reports success. `updateRow` already asked for the written ids back; about
forty writes did not — the shared delete, saving an article or an event,
their status changes, banning a resident, the Reviews reply, hiding a
reported review, the home blocks' order, merging tags, removing a remote
config, the business menu and category links, the gallery's removals, alt
texts and order, step groups, jobs and deal claims. A refused one would
have said "saved". They now go through `updateRow` or `expectWritten` (the
same check for any write ending in `.select('id')`) and fail with "the
change was not saved". Left as they were: writes that may rightly match
nothing — dating a first publication or a closure only where none is set,
clearing hours or categories before writing them again, closing the other
reports on an item, and the clean-up after a failed upload. Nobody is
refused today, since the panel's admins are super admins; this matters
once limited roles are given out.

The gallery also removed a photo's file before its record, so a refused
delete would have left a record pointing at nothing; the record goes first
now, and the file only once it has.

Events with none to come said "no events have been published yet" on the
website (and in the old Flutter web screens), while nine had been and were
over. They now say "No upcoming events", as the app does.

Checked on a local panel build against the live database, with the browser
answering writes itself so nothing reached the table: a step group's Hide
answered with no rows showed "the change was not saved" and left the group
active; answered with its row, it went through without an error. The group
was unchanged in the database after.

### iPhone steps without HealthKit; a competition counts only its hours — 24 Nov

**Why.** App Review turned the iPhone app 1.0 (4) down on 15 Oct under
Guideline 5.1.1(ix): apps in regulated fields "or that require sensitive user
information" must come from an organisation account, and the client has no
legal entity. HealthKit was the app's only health element. Removing it does
not by itself satisfy the guideline — 5.1.3 lists Core Motion's "Motion and
Fitness" among the especially sensitive data too — so App Review is to be
asked before or with the resubmission. The step counter stays, daily, as the
client asked for it (handover point 1, the daily goal, 5 Oct points 12–15).

**iPhone: Core Motion instead of Apple Health.**
- `MotionSteps` (ios/Runner/AppDelegate.swift, channels `modiin4u/motion`
  and `modiin4u/motion/today`) reads `CMPedometer`: steps and distance
  between any two moments of the last seven days, and today's live count
  from midnight. The motion coprocessor counts whether or not the app runs,
  so nothing resets when the app or the phone restarts.
  `motion_steps.dart` is its Dart side.
- The day's figure, the week (seven days instead of thirty), the distance
  and the live count come from it. Lost on the iPhone: calories, a watch's
  steps, anything older than a week (days already saved stay saved).
- The HealthKit entitlement, both Health usage descriptions (Info.plist and
  both InfoPlist.strings) are gone; the Motion description now names steps
  and walking distance. The `health` plugin is used through
  `dependency_overrides` from `packages/health_android_only` — 13.3.1 as
  published, declared for Android only — so the iPhone build contains no
  HealthKit at all.
- Found on the way: the iPhone's step sensor never ran. The app asked for
  `Permission.activityRecognition`, which permission_handler answers
  "permanently denied" on iOS, so an iPhone without Apple Health counted
  nothing. Core Motion asks its own Motion & Fitness question; once refused
  (iOS asks only once) the Steps screen's card opens Settings.
- Android is unchanged: Health Connect and the sensor as before.

**A competition counts only its hours (00088).** It added up whole days of
`daily_steps` from its start date to its end date, so the morning before it
opened and the evening after it closed counted, and nothing refused a date
outside it. Now:
- `challenge_steps` keeps, per competition, person and date, the steps
  inside the competition's hours. The phone reads each date's part of it for
  exactly those hours — Core Motion on an iPhone, Health Connect on Android
  (`stepsBetween`); with the sensor alone, today only, from the moment the
  app first saw it running — and between readings the part grows with the
  live count. It is saved on the same occasions as the day.
- `record_challenge_steps` is the only way in: nothing before the start,
  nothing for a switched-off competition, nothing more than two hours after
  the end, no date outside it; each date keeps its highest, so a repeat or a
  second phone never adds to it. The phone's count itself cannot be checked.
- **Winner: the most steps when it ends** (Harshit, 24 Nov — the client's
  "the most steps wins", 5 Oct point 15), no longer the first to the goal.
  `settle_challenge_winners` (pg_cron, every 10 minutes) names it two hours
  after the end: the total, or with "goal in a single day" the best day; a
  tie goes to whoever got there first. The old trigger on `daily_steps` is
  dropped; the two notifications are the same. The win message reads the
  competitions the person won in the last two weeks (`myRecentWinProvider`),
  since the winner is named after it stopped being the running one.
- While one runs, both leaderboards are the competition's
  (`challenge_leaderboard_people` / `_neighborhoods`), counted the way the
  winner is chosen; otherwise the last seven days, as before. The daily
  goal, week, month and step groups still read `daily_steps`.
- Panel: **End now** on a running competition sets its end to this moment
  (Disable still takes it away without a winner). The participant count is
  the people with steps in it.

**After an independent review (24 Nov), before anything was applied:**
- Only exact readings of the competition's hours are saved (Core Motion's
  or Health Connect's own figure for those hours, read again just before
  each save). The live count between readings is only shown, and it grows
  with the phone's step count — not Health Connect's total, which jumps
  when a watch syncs earlier steps; saved, a jump would have stayed for
  good. Android without Health Connect is unchanged: its sensor figure is
  the only one, shown and saved.
- A competition that ended within two hours gets a last exact reading,
  saved at once, even when the next one has already begun (the phone asks
  for up to three competitions, every ten minutes at most).
- iPhone at midnight: the live count starts again at zero at once
  (`NSCalendarDayChanged`), and the day's figure is not saved while it
  still belongs to yesterday.
- Android starts its sensor before the competition is read, as before.
- One refresh at a time; past dates already read are not read again; only
  changed dates are sent, and the database writes a date only when it grows.
- Database: a date is bounded by the competition's hours that date (12,000
  steps an hour) and by the person's saved day; at most 120 dates per call;
  ties on a best-day competition go to whoever's best day came first;
  figures from dates a moved competition no longer covers do not count;
  the panel's participant count (`challenge_participant_counts`) and End
  now (`end_challenge_now`, the database's clock) are admin-only functions.
- The win check on returning to the app runs at most every half hour.
- Version 1.0.0+10: a new upload needs a build number above anything sent.

### The PersonaAI chat loaded in advance — 25 Nov

On the website, "Ask" opened PersonaAI's window on its grey placeholder for
up to a minute. Measured: their chat can start only once it has
`assets/shared-language-….js`, published by PersonaAI that morning, 4.6 MB
(1.7 MB compressed), served from one nginx server in Tel Aviv at about
25 KB/s to us in India (72 s). Their chat page alone is fast once that file
is there. simplecrypto.co.il, with the same widget, took 55 s from an empty
browser too. It only seems fast because it loads the widget with the page,
so the chat is ready before anyone clicks. A message to PersonaAI asking
them to split the file, put it behind a CDN or compress it better was
drafted for Harshit.

What the site now does (`AskButton.tsx`, the layout):
- **Loaded in advance with marketing consent.** For a visitor who accepted
  marketing cookies, the widget's script loads once the page has settled
  (after `load`, when the browser is idle). It builds its chat window
  hidden, so the chat is ready by the time they ask. Checked: nothing shows,
  no bubble, the page scrolls and the phone's tab bar works. Once it is
  ready, "Ask" opens the chat with its content in about 0.1 s, at 1300 and
  390 px. It waits for marketing because the script keeps, for 30 days,
  where the visitor came from (ad tags, click ids, the referring site).
  The cookie window's "Marketing" text now says so, in both languages.
  The consent version is not raised: measuring where visitors come from
  from ads is what marketing already covered. A new version would ask
  everyone again; that is the client's call.
- **Without that consent, as before:** the first "Ask" loads it. Only the
  address is looked up in advance (`dns-prefetch`, the visitor's own DNS).
  The connection is opened (`preconnect`) when a pointer, finger or the
  keyboard reaches an "Ask" button. Neither sends PersonaAI anything or
  stores anything.
- Not done: warming the browser's copy of PersonaAI's files for everyone
  (a hidden frame on their file). It would send every visitor to PersonaAI
  before any choice and download 1.7 MB on every first visit, chat or not.
- With the widget on the page, PersonaAI's own features run too: a
  `?pai_link=` link from their WhatsApp opens the chat by itself, and a
  proactive trigger set to open the chat would now do so. The client has
  none (`/api/public/triggers` empty on 25 Nov).
- The app opens the same chat page and waits on the same file. Only the
  first opening is slow, as the WebView keeps it.

### The article editor: toolbar, double-click, pasting from WhatsApp — 27 Nov

**Why.** The client (27 Nov): the article page is not convenient — the
toolbar with Bold is left behind at the top of a long article, a
double-click does not select, and bold pasted from WhatsApp arrives as
asterisks. All three are in `admin_rich_editor.dart`, so every page that uses
the editor (articles, information pages) has them.

- **The toolbar follows the page.** The page scrolls, not the editor, so the
  toolbar is moved down by as much as the editor's top has gone out of view,
  with a shadow while it is, and stops at the editor's end. The editor box is
  laid out from the bottom so the toolbar is painted over the text. It
  listens to the page's scroll position and compares that position on each
  change: Flutter replaces it now and then, and the first try listened to the
  old one and never moved.
- **Double-click.** flutter_quill counts two clicks as a double-click only
  within 300 ms; Windows allows 500 by default and macOS can be set slower.
  In the browser, a 250 ms double-click selected the word and a 400 ms one
  only placed the cursor. Two mouse clicks within 500 ms at the same place
  now select the word under them (letters and digits, and a quote mark
  between letters, so רס"ן is one word). Two clicks 700 ms apart still only
  place the cursor.
- **Pasting.** In a browser, Ctrl+V / Cmd+V never reached the editor's paste
  handling: the browser puts the clipboard's plain text into Flutter's hidden
  field and the editor takes it as typed. So WhatsApp's `*bold*` stayed
  asterisks, and — found on the way — the Google Docs formatting kept since
  23 Oct (`cleanPastedHtml`) was not kept on Ctrl+V either. The editor now
  listens to the browser's paste event (`browser_paste.dart`, web only)
  while it has the keyboard: HTML is tidied and pasted as before; plain text
  with WhatsApp's marks gets `*bold*` and `_italic_` as bold and italic
  (`whatsAppTextToHtml`; `file_name_2` and `5*3*2` stay as typed);
  strikethrough and monospace are left as typed, as the article page draws
  neither. Anything else goes to the browser's ordinary paste. A paste no
  longer ends with a paragraph break of its own, which split a sentence it
  was pasted into.
- Checked in the browser on a local build of the panel with a temporary
  admin: a long published article opened and not saved, and a new article
  never saved.

### No step counter in the app — 30 Nov (build 12)

**Why.** App Review rejected 1.0 (11) on 28 Nov under Guideline 5.1.1(ix):
an app with health or fitness data must be published from an organization's
developer account, and the client's is an individual's. HealthKit had gone
on 24 Nov (above); the step counter, read through Core Motion with the
Motion & Fitness permission, was the only fitness feature left. Harshit and
Nav proposed taking it out of the iPhone app until the account is an
organization's, which needs a legal entity (Apple case 102998336824). The
client (30 Nov) took it out of the Android app as well, to go live as soon
as possible.

- **One switch,** `stepCounterInApp` in `lib/features/steps/steps_in_app.dart`,
  set to false. The side menu's and Profile's Step Counter rows and
  Settings' Fitness data switch are hidden. `/steps`, `/steps/groups/:id`
  and `/join/:code` redirect home, so a notification or an invitation link
  still lands somewhere. The competition's win message is neither read nor
  shown. Nothing else creates the step counter, so neither the sensor nor
  Health Connect is read and nothing is saved to `daily_steps`.
- **iPhone:** `NSMotionUsageDescription` is commented out in Info.plist and
  both InfoPlist.strings, and so is the Fitness entry in
  PrivacyInfo.xcprivacy. AppDelegate.swift's `MotionSteps` and its
  `import CoreMotion` are under `#if STEP_COUNTER`, which nothing defines.
  `pedometer` is overridden with an Android-only copy
  (`packages/pedometer_android_only`), as `health` already is: the iPhone
  never used it, but its pod linked Core Motion into the build.
- **Android:** `ACTIVITY_RECOGNITION`, the step sensor feature, the three
  Health Connect permissions, Health Connect's rationale intent filter, the
  `ViewPermissionUsageActivity` alias and the two Health Connect entries in
  `<queries>` are commented out. MainActivity's handler for those two links
  stays and is never reached. The plugins stay in the build; without the
  permissions they read nothing. A release APK's permissions (aapt2):
  internet, location, network state, notifications and Firebase's own —
  no activity recognition, no `health.*`.
- **The plugins themselves, later the same day:** Health Connect's client
  library still put its SDK service into the Android app. Both overrides
  (`packages/health_android_only`, `packages/pedometer_android_only`) now
  declare no platform at all while the counter is off — their Dart code
  still compiles, but neither plugin is built into either app. The bundle
  then had no Health Connect class, service, query or permission.
- **The release, outside the code:** `docs/release-1.0.0-12/` — the
  checklist with the evidence from the IPA and the bundle, the App Privacy
  and Data safety answers (with what Firebase and the Google Maps SDK
  collect), the Play and App Store listing changes, and the Privacy Policy
  and Terms passages for the client's lawyer. Still open there: HealthKit
  is on the App ID (the IPA's profile carries it), the legal texts, the
  store forms, Play's signing SHA-1 for the bundle, and a look on phones.
- **The app's privacy manifest, aligned with the App Privacy label:**
  `PrivacyInfo.xcprivacy` declares only what the app's own code collects —
  Coarse Location (the chosen neighbourhood, not the phone's position) and
  Product Interaction (favourites, likes) now linked; Emails or Text
  Messages (Messages) and Other Data Types (date of birth, family status,
  pet, interests) added. The SDKs declare their own (GoogleMaps 9.4.0,
  google_maps_flutter_ios 2.17.4, Firebase 12.19.0). Checked on an iPhone 8
  Plus the same day: a fresh install of build 12 never asks for Motion &
  Fitness, and iOS lists no Motion & Fitness for the app.
- **The client's decisions, 30 Nov:** delete the historical step data; no
  age check at sign-up (the texts are to say so — legal-text-changes.md
  R1–R10); promotional notifications will go to neighbourhoods (Developer's
  Advertising or Marketing for Coarse Location and Device ID, in the label
  and `PrivacyInfo.xcprivacy`).
- **The step data:** 123 `daily_steps` rows from 4 accounts, exported first
  (`~/Documents/modiin4u-backups/2026-11-30-step-data/`, outside the repo).
  A run meant as a read-only dry run of the deletion script deleted them —
  and the one walking group with its member — because the database
  connection ignores `PGOPTIONS` (`default_transaction_read_only`). Harshit
  kept the 123 rows deleted, as approved, and had the group restored from
  the backup; it was, checked equal to it, nothing else changed. Read-only
  work on the database opens `begin transaction read only` and checks it;
  a write script is never "dry-run" against it.
- Untouched: the step screens and their code, the panel's challenges and
  groups, the website's `/steps` and `/join/` pages, and the step data
  already in the database.
- Version 1.0.0+12.
- Checked in the release IPA (`tool/build_ios.sh`): version 1.0.0 (12); no
  Motion or Health key in Info.plist or either InfoPlist.strings; no Fitness
  in the bundled privacy manifest; no `pedometer.framework`; nothing in the
  app links Core Motion or HealthKit or names `CMPedometer`,
  `CMMotionActivityManager` or `HKHealthStore`. Analyzer clean on the
  changed files; tests pass. The local web build is the panel only, so the
  screens are checked on an iPhone.
- Outside the code: App Store Connect's App Privacy without Fitness (and
  Health, if listed); Play Console's Data safety without fitness data, and
  its Health apps / Health Connect declaration withdrawn; neither store's
  description or screenshots showing the step counter.
- To bring it back: `stepCounterInApp = true` and undo the commented blocks
  listed in `steps_in_app.dart`; for the iPhone, `STEP_COUNTER` in the
  Runner target's Active Compilation Conditions (or drop the `#if` lines).
  The pedometer override can stay.

### Search as you type, beside the AI chat — 30 Nov (website and app)

The client: "we should also have a regular general search and not just this
redirect to AI, but in addition – because some people might want an instant
search." Agreed with him: **the bar searches, the Ask button opens the AI**,
with an "Ask the AI" option under the results; categories are matched; jobs
join the search later. This replaces the 8 Oct choice (the phone's bar opened
the chat and the search hid behind its magnifier). The website first; then the
app, which Harshit chose to **include in 1.0.0 (12)** rather than hold until
after those builds: both must be built again after this change, looked at on
the phones again, and App Review sees it along with the step-counter fix.

- **What is seen.** Results from the second letter: up to three categories
  with their counts, a few businesses, events, deals, listings and articles,
  then "All N results" and "Ask the AI". On a desktop they drop down under
  the home page's bar and the results page's (arrow keys, Enter, Escape; the
  bar moves up on a short window). On a phone the bar opens a full-screen
  search: Back closes it, and Back from a result returns to it as it was.
  Before typing, the categories with the most businesses; nothing found says
  so and offers them again.
- **Matching** (`site/src/lib/search-match.ts`). Done in memory rather than
  with the database's `ilike`: every word, in any order; Hebrew final letters
  as ordinary ones ("מוסך" finds "מוסכים"); singular and plural against
  category names; "במודיעין" / "in Modiin" ignored beside other words and at
  the end of category names; a word found only inside another ("שבת" in
  "תושבת") ranks below a whole one.
- **Order.** A running promotion first, as before; then name, category,
  description; then those with a picture. Articles the better match, then the
  newest.
- **Categories kept out of the menus** (`in_menus` off: "Businesses on the
  Site", the two war-time lists, "Open on Shabbat") are neither suggested nor
  matched. Switching one on in the panel brings it in.
- **Data** (`site/src/lib/data/search-index.ts`). Everything searched is
  read at most once in two minutes (about 1.3 MB) and held by the server, so
  typing costs the database nothing. `/api/search/` answers the bar; the
  results page uses the same matching, so their counts agree.
- **"Ask the AI" only opens the chat**: the typed words are not passed to it.
- **The app** (`lib/features/home/search/`, `lib/shared/search_match.dart`):
  the home bar opens the search screen with the keyboard up; "All N results" or
  the keyboard's search key turns it into the whole list; Back from a result
  returns to it. Same matching and order as the website — a change to one
  belongs in the other. It is matched on the phone over the lists the app
  already reads (all article cards among them, about 800 KB on the first
  search), so typing asks the database nothing. Results show as each list
  arrives; a list that cannot be read is said, with Retry, never "nothing
  found". The desktop results page (wide tablets) uses the same matching.
  Parks are now read again on return to the app, as businesses are.
- Checked: `test/search_test.dart`; on an iPhone 15 simulator and an Android
  emulator, Hebrew and English, with writes to the database refused — the
  totals and category counts matched the website's for eight words. Not yet on
  real phones.

### Category descriptions, 404 for switched-off categories, panel SEO titles — 1 Dec (website)

The client asked for each category page's description (an introduction and
the common questions, kept in `categories.description`) to be shown to
readers and to Google, and — after our review — dropped the separate FAQ
field: the questions are already in the descriptions as h2/h3 and
paragraphs. Google no longer shows FAQ results in Search (7 May 2026), so no
FAQPage markup was added either.

- **The description** shows under the H1, above the filters and the grid,
  styled as an article's text. Closed, its first paragraph, three lines at
  most, then "קרא עוד"; the whole text is in the HTML as sent. Only these tags
  reach the page — p, h2, h3, ul, ol, li, a, strong, em, br — each written anew
  with no attribute but a link's address, which must be on the site, a web
  page, mailto: or tel: (`site/src/lib/safe-html.ts`). Shown only on a
  category's own page (`categoryPath`), so the nine old professionals
  addresses that list Services do not repeat its text; only in Hebrew, until
  the panel has an English description (the client's choice).
- **A switched-off category answers 404** rather than the directory, unless a
  redirect in the panel sends it elsewhere (the middleware checks those
  first; a new one takes up to the five minutes the list is held, which the
  client accepted). WordPress addresses the panel never had a category for
  (הטבות, חוגים) still show the directory. The same for the professionals
  pages whose category is switched off.
- **The panel's SEO title and description** now lead on the old addresses
  too — בריאות, ספורט-וכושר, רכב, the seven old professionals categories and
  /professionals/ (the client: the panel is the single source of truth);
  WordPress's where the panel field is empty. Their H1 stays WordPress's. The
  nine professionals addresses that list Services keep WordPress's titles, or
  ten pages would share one. `tool/check_seo_parity.py` now reports these
  titles as different from the WordPress snapshot; that is intended.

## 9. How the data layer is built

The pattern established in A1. Everything else follows it.

```
live table  →  model (fromJson)  →  repository  →  provider  →  screen
```

- **Model** — `lib/features/<feature>/models/`. `fromJson` maps the live table
  defensively: every field null-checked, dates parsed with a fallback.
- **Repository** — `lib/features/<feature>/repositories/`. Thin wrapper over
  `SupabaseConfig.client`, returns `List<Map<String, dynamic>>`.
- **Provider** — `lib/features/<feature>/providers/`. `FutureProvider` that maps
  rows to models. `FutureProvider.family` for by-id lookups.
- **Screen** — `ConsumerWidget`, `provider.when(loading:, error:, data:)`, with
  `ShimmerLoading`, `ErrorRetry` and `EmptyState` from `lib/shared/widgets/`.
  `RefreshIndicator` calling `ref.invalidate(...)`.

### Schema mismatches to watch for

The models in the repo were written against an imagined schema, not the live
one. Check every field against the live table before wiring a screen.

Found so far in `Article`:

| Model expected | Live table has |
|---|---|
| `image_url` | `featured_image`, `mobile_image`, `og_image` |
| `author` (required String) | `author_id` (uuid, currently null) |
| `category` | no column — categories come through `entity_categories` |
| `related_business_ids` | a separate `article_businesses` table |

Found in `Business`:

| Model expected | Live table has |
|---|---|
| `category` | no column — via `entity_categories` |
| `neighborhood` (String) | `neighborhood_id` (uuid), joined as an object |
| `description` | `short_description`, `full_description` |
| `image_url` | `cover_url`, `og_image_url` |
| `kosher_status` | `kosher_level` |
| `has_outdoor_seating` | `has_outdoor` |
| `hours` inline | separate `business_hours` table |

`Review` has not been checked yet.

### Verifying a change

Build and drive the app on a real handset rather than trusting a green analyze:

```bash
flutter run -d <device>
adb shell input tap <x> <y>
adb exec-out screencap -p > shot.png
```

Read the runtime log for exceptions — a `RenderFlex overflowed` only ever shows
up there, never in static analysis.

## "Open now" was stale on the website (3 Dec)

A report: Domino's showed "סגור עכשיו" on Thursday at 13:37 with hours
12:00–24:00. The comparison already treated a closing time before the opening
one as the next day's. The status was worked out on the server, and nginx
serves a cached copy of the page, stale while it fetches a new one, so a page
nobody had opened for hours showed the status of that earlier hour.

- The site now works the status out in the browser (`OpenStatus.tsx`) and
  again every minute; the server's HTML carries none.
- Site and app: after midnight the previous day's opening is what holds
  (before, today's row was read), and "Closes" names the opening now in.
- A midnight closing time prints as "24:00" (English desktop: "12:00 AM").
  What is stored, and the structured data, are unchanged.
- The app still reads the phone's own clock, not Israel's.

## Discover and AI search: authors, the Facebook group, image sizes (11 Dec)

The client's spec of 10 Dec ("משימות למפתח Discover ו-AI"). What was built,
and the choices behind it:

- **Authors.** A new `authors` table, edited in the panel (articles →
  "כותבים"). "מערכת מודיעין בשבילך" is the default author (slug `modiin4u`),
  and an article with no author shows it — so no article row was changed:
  rewriting them would bump `updated_at`, the date Google reads as modified.
  `articles.author_id` pointed at `profiles` and was never used; it now
  points at `authors`. Each author has a page, `/author/<slug>/`, with its
  stories and ProfilePage data; the default author's page takes its text from
  the about page until a bio is written in the panel. The article's byline
  links there, and the structured data names the author with that URL.
- **The photo credit** moved off the byline onto the picture; the panel field
  is now "קרדיט תמונה".
- **Updated date.** The byline adds "עודכן" when `updated_at` falls on a later
  day than publication. The 593 articles imported on 13 Oct carry that date.
- **Facebook group.** A footer link, a home-page block (`home_blocks` type
  `community`, edited in the home builder: link, labels, and an article to
  explain the group), and the group in the Organization `sameAs`.
- **Images.** Discover wants pictures at least 1200 px wide. Sizes are kept in
  `image_sizes` (url → width, height) rather than on the article, for the same
  `updated_at` reason; the panel measures a cover when it is set, warns below
  1200, and records it on save. Publishing without a cover is refused.
  `tool/article_image_sizes.py` measured the existing ones; with `--enlarge`
  it scales covers between 800 and 1199 wide to 1200 in place, keeping the
  originals under `articles/originals/` (`--restore` puts them back).
  `--small` takes the narrower ones too; on 11 Dec all 219 under 1200 were
  enlarged (173 from 800–1199, 46 under 800 — those look soft and are worth
  replacing with larger photos). A phone photo is turned upright first.
  The site sends the size in og:image, the article's ImageObject and the feed,
  and robots allow `max-image-preview:large`.
- **News sitemap.** `/news-sitemap.xml`, the last 48 hours, listed in robots.
- **FAQ.** An article with an H2 containing "שאלות נפוצות" and questions as H3
  ending in "?" gets FAQPage data. Seven FAQ articles use other layouts (bold
  paragraphs, details/summary) and are not read. Google shows FAQ results only
  for government and health sites now; the data is for AI search.
- **Tables** in a category's description are kept (the sanitizer dropped
  them) and scroll sideways on a phone.
- **Businesses.** No aggregateRating in the structured data (the spec): the
  stars are the site's own reviews, and Google allows no rating markup that a
  site gives the businesses it lists. The page still shows the reviews. A business under restaurants is a `Restaurant` with `servesCuisine`
  from its subcategories (kosher, food trucks and the restaurants category itself left out).
- **H1s.** A category's H1 is its own name when the page is at the category's
  own address; the SEO-template H1 stays for old addresses.
- Publisher Center was not set up: Google stopped taking new publications in
  April 2024 and ignores feeds since March 2025.

## Shabbat page, restaurants page, business FAQ, redirects, scheduled articles (14 Dec)

The client's second Discover/AI list (13 Dec).

- **Shabbat times** (`/shabat-times-modiin/`). Title and H1 are the client's
  ("זמני שבת במודיעין: כניסת שבת וצאת שבת השבוע"), with this week's times in
  the title. Under the H1, one sentence with both times; then the card, a table
  of the next 8 Shabbatot and festivals (one Hebcal calendar call, a
  festival's span from its first candle lighting to its Havdalah), and
  Friday's sunset from Hebcal's zmanim, the same elevated sunset its candle
  lighting counts back from, cut to the minute so "20 minutes before" adds up.
  How the times are counted (20 before, 30 after; some families 30 or 40 —
  the client's words). Four FAQ answers built from the times and settings;
  "what is open" points to the guide by its own title. Links: the newest
  Torah column (newest story in עירוני titled "פרשת <a parasha Hebcal
  named>" — "פרשת" alone also catches news), the guide, `/events/`.
  WebPage `dateModified` is the Sunday the week began.
- **Restaurants** (`/search-rest-modiin/`). Title, description and opening
  words live in `app_settings.restaurants_page` (00095, seeded with the
  client's title and description), edited in Businesses → "עמוד המסעדות";
  `{count}` is the restaurants counted from the data. Quick links go to
  existing categories; mehadrin has none (two restaurants are marked so), so
  it has no link. Delivery uses the list's `?delivery=1`. A cuisine table
  (the cuisine sub-categories, as in `servesCuisine`) and five FAQ answers,
  each from the data: kosher (category or kosher level), open on Shabbat
  (flag or category), Friday evening (Friday hours as published, closing at
  20:00 or later), dairy, Yishpro.
- **Business FAQ.** A description's block "שאלות נפוצות על …" (question lines
  ending in "?", the answer on the lines after) becomes FAQPage data and an
  accordion (the newsroom's line as the H2, an H3 per question). A blank
  line and a non-question line end it; 42 end with a holiday-hours note,
  which stays a paragraph. 113 businesses have one.
- **Hours in the data.** Most businesses have only `hours_text`. It becomes
  `openingHoursSpecification` only when every line is one day in Google's
  form; otherwise nothing is guessed. `acceptsReservations` when a
  restaurant has a reservation link. Ensō's "יום שבת1" was already so on
  WordPress; the import cut nothing (162 match the old site; 8 were edited
  since). Six more rows have a joined or cut line; listed for the client.
- **Duplicate headings.** Both layouts are in the HTML, so every heading
  appeared twice. The phone copy's titles are `role="heading"` paragraphs;
  the desktop's h2s are the outline.
- **Article H1** is the panel's title. WordPress's H1 matched it on every
  story but the two the client retitled. Business pages keep WordPress's
  H1 on purpose (it is often the fuller name).
- **Redirects at once.** The panel, after saving a redirect, POSTs
  `/__redirects/refresh/`. The middleware reads the list again (at most once
  in 3 s, no input taken) and, for each address whose rule changed, fetches
  it through nginx with `X-Modiin4u-Refresh: 1` in each cached language.
  nginx honours that header only from the server's own addresses
  (`cache.conf` map) and stores the fresh copy. Without the call, the
  five-minute read still catches up.
- **Scheduled articles.** Status `scheduled` (00093) with the time in
  `published_at`; pg_cron publishes due ones every minute (00094), so the
  push trigger fires as for a hand publish. The read policies show only
  `published`. The panel allows a future date only for a scheduled article,
  needs a cover for one, and dates an early hand publish now.

## No Municipal section in the app (14 Dec, M4U-113)

- **Why.** App Review turned 1.0.0 (12) down on 4 Dec under 5.1.1(ix), and
  both of Apple's screenshots were of the Municipal tab. A main tab named
  for the municipality, with a government building for its icon and tiles
  for health, emergency, institutions, education and forms, reads as
  government and health services. Apple publishes those only from an
  organization's account. The private-app notice (build 12) and the
  renames of 10 Dec changed the wording, not the tab (Michael's review).
- **What.** The fifth tab is "גלו" / "Discover" with a compass. It holds Shabbat times, parking and parks,
  with no search, no notice and no service tiles. `/municipal/<section>`
  opens the tab. The iPad's wide layout drops the Municipal card from its
  home page and shows the same tab. Clinics and pharmacies stay in the
  business directory.
- **Commented out, not removed** (Harshit). Michael suggested iOS only;
  commenting out takes it from the Android app too. Uncomment the lines
  marked M4U-113 once the account is an organization's. The website keeps
  its municipal page, and the unused alert strip stays in the code.
- **Store listing** (`docs/release-1.0.0-13/`): the municipal lines are
  out of both descriptions, there is a new Review Note, and the "city
  services" screenshot must be replaced.
- **iPad** (15 Dec; the ticket says Apple reviewed on an iPad Air 11-inch,
  whose landscape is the wide layout). The wide home page has a Discover
  card, as that layout has no bottom bar; the tab there has the wide
  layout's own bar; the Parking page's back link and the English name of
  one event category no longer say "Municipal".

## "Join the Facebook group" strip (15 Dec)

- **What.** The client's brief: a strip under the headline of every article
  and the name of every business page, linking to the residents' group
  (`GroupStrip`, `.m4u-gstrip` in globals.css). Not on
  /news/modiin-modiinim-facebook-group/, which is about the group. The
  design starts from his example: the same parts and his drawn faces, a
  card rather than a pill, and on a phone two of the faces on the logo's
  edge, where his example hid them.
- **His rules.** Part of the page from the server at a fixed height (no
  layout shift), movement by transform and opacity only and none under
  "reduce motion", a new tab, `join_fb_group` to GA4 with the placement and
  the path.
- **On a phone's article** the picture is above the headline (his choice,
  23 Oct), so the strip is under the date but below the picture.
- **The member count** is one number in the panel (Home builder → "קבוצת
  הפייסבוק"; `facebook_group` in app_settings, no migration). Until it is
  saved there, the site shows the brief's 54,000.
- **The business cover's** text starts 40 px higher, or a name of two lines
  pushed the address out of it.
- The English headlines are ours, for the client to approve. He saw
  the preview and approved it before it went live.

## Order of businesses in a category, and promotion (15 Dec)

- **The client's order.** In every category: the places set by hand (1
  first), then the promoted, then the order there was before. The JSON-LD
  list follows the cards. The panel sets a place in two spots: Categories →
  "סדר העסקים" (drag) and the business editor, beside its categories.
- **A place belongs to one category** (`entity_categories.sort_order`,
  00096). One in "pizzerias" says nothing about "restaurants" above it.
  Taking a place that is in use moves the others down.
- **Promoted** is `is_featured` within its dates, or `promoted_until` (the
  owners' approved requests) still ahead. It is worked out when the page is
  drawn, so it ends by itself. Such a card says "ממומן" / "Sponsored".
- **A fixed order for the rest.** 492 of the 746 businesses were imported
  with one creation time, so "newest first" left them in whatever order the
  database kept, which changed whenever one was saved. The id settles it.
- **At once on the site.** The panel calls the site's `/api/refresh/` after
  a save, with the admin's own sign-in; the site forgets the tables it read
  and renews nginx's copies of the business's page and its categories. Next
  15.5 renews a named tag once per process, so each refresh makes a new one.
- **Left as they were:** the restaurants page's desktop rows (by rating) and
  the search.
- **Order of release:** 00096 before the site, the panel or an app build;
  all three read the new column.
- **Live since 15 Dec** (00096, site, panel), with the Facebook strip. The
  app has it from the build after 13.
- **New icons in the panel.** nginx lets browsers keep the icon font for
  seven days under one address, and the build puts only the icons in use
  into it. An icon new to a build is invisible to anyone who opened the
  panel that week, so this one uses icons the old font already had.

## Mobile upgrade, phase 1 (16 Dec)

- **What.** The client's "Mobile UX Upgrade Spec" of 15 Dec, in four phases;
  he approved them on 16 Dec. Phase 1 is the floating bottom menu, the
  business page and the cards. Website and panel only; the apps are apart.
  Where his mock-up and an existing component differ, the component wins
  (his rule).
- **Bottom menu.** Home, businesses, news, search, profile. Map and
  Municipal moved to the menu at the top. `--tabbar` and `--bars` in
  globals.css say where it stands and the room it needs; it hides while a
  menu or a photo is open. The site's top bar stays on business pages, though
  the mock-up has none: the menu is in it.
- **Live status.** From the day-by-day hours, else from `hours_text` when
  all seven days read cleanly (`lib/hours.ts`, which the structured data
  uses too). Anything else shows no status rather than a guess. Worked out in
  the browser: the pages are cached. Holidays are not known to it.
- **Cards.** The home page's card on every list, on phones too, with the
  logo, the status and WhatsApp. "Not rated yet" is gone everywhere. The
  directory's compact rows stay rows on a phone, with the status.
- **Save** is kept in the visitor's browser (`lib/saved.ts`), with a list at
  /saved/, linked from the menu: no account (his answer, 16 Dec).
- **Panel.** The order, menu, booking, Waze and Google Maps links, which the
  site now shows, are fields in the business editor. No migration.
- **Later phases.** Below.

## Mobile upgrade, phases 2 to 4 (16 Dec)

Migration 00097 goes on before the site is deployed: the site reads the
columns it adds, and a failed read is a failed page.

- **Deals and jobs on a business's page** stand only while one is running
  (start passed, end not). Its cards carry the deal's tag, which takes the
  "Open on Shabbat" mark's place on the photo.
- **Category page.** Quick filters (open now, kosher, delivery, has a deal,
  open on Shabbat), kept in the address; the count line; and a map of what
  the list shows. No map button when none of them has coordinates.
- **Similar businesses** come from the narrowest category the business
  shares with another, else the one above it; location lists and "kosher"
  lists are not a kind. It was the same neighbourhood before.
- **Articles.** Key points, a poll and mentioned businesses are optional
  fields in the editor. A business's card stands after the paragraph that
  first names it, else at the end. The top banner is after the second
  paragraph; the middle one needs a paragraph after it, so a few more short
  stories go without a middle banner (8 of the newest 150, from 4). Views
  are hidden under 100. The group's strip stays under the headline and is
  also at the end.
- **Reactions and votes** are one per device, by a random id made at the
  first tap and kept in the browser. A vote stands. The site's count adds
  the app's likes; the app's own count does not have the site's.
- **Reviews and comments without an account** (his answer, 16 Dec) are a
  name and text, hidden until approved in the panel. An article's is filed
  as `article_web`, not `article`: the installed apps stop on a comment with
  no author. So the apps do not show them until a later version does.
  Limits per network per hour, by a hash of the address kept for a day.
- **News page.** "חדשות מודיעין" in the title and the H1. "ממומן" on paid
  stories in every list. The sections were named twice because both layouts
  are in the HTML; the phone's are now heading roles.
- **Statistics.** Clicks on Order, Book a table and Deal, and cards shown in
  category pages: a number per business per day, with nothing about who saw
  it. The monthly report, with text to copy, is in the statistics window.
- **Panel.** Switching a deal off makes it a draft; a job, closed. Rewording
  a poll keeps its votes; a new poll starts from zero. A job going active
  for the first time notifies everyone subscribed to jobs (00069).
- **Refresh.** `/api/refresh/` also takes `articles`, and a deal, a job, a
  review or a comment renews the page it is on.

## Real estate on phones (18 Dec)

The client found the category inconvenient, and it was: title, search, type cards and tabs all stayed stuck, about 380 of 844 pixels. Now the title and search scroll away; only sale/rent, a Filter button and type chips stay. Phones got the filters only desktop had (rooms, price, neighborhood, floor, sort), in a sheet. Types can be picked together.

## Resident recommendations, stages 1 and 2 (18 Dec)

The client's two specs and his answers: the site is read-only for them; a
resident's first post waits, later ones go live after the word filter; two
reports take a post down; email verification only; the new bottom menu is for
the app. Migration 00098.

- Parks and public places are already businesses marked "park", so a post tags
  a business or an event and there is no second places list. A new place is
  added to the directory when its post is approved, with no address.
- The word list starts empty: which words are banned is the client's to say.
  Whole words only, with the Hebrew joined prefixes.
- The terms need a section on recommendations and photos. That is legal text,
  so it comes from the client, not from us.
- App: Home, News, Community, Businesses, Me; Map and Discover moved to the
  side menu. Saved posts are listed under Me; "Recommended this week" is on
  Home. The category filter goes by the tagged business, so event and new
  place posts show only under All.
- Site: /recommendations/ is read-only, with the download button. The menu is
  unchanged, so it is reached from a business page or a shared link.
- Panel: recommendation queue and blocked words; blocking a user also sends
  their posts back to approval (in the database too).
- A default word list is seeded and the terms section is a draft
  (docs/terms-recommendations-draft.md), both for the client to approve.

## Developer spec of 20 Dec (client's answers, 21 Dec)

- Business schema: type from the business's categories (not the one it is
  named by: Alibi Room is filed only under lists, so it stays LocalBusiness
  until the client files it under bars), street only in `streetAddress`,
  international phone, `logo`, `description`, `hasMenu` / `acceptsReservations`
  for food types, Reserve and Order actions, `sameAs` = Instagram only (there
  is no Facebook column; the website is not in `sameAs`, per the client).
- `aggregateRating` is back (reverses 10 Dec) at the client's request: only
  from approved reviews, only when there is at least one. Google's rules on
  self-serving reviews for LocalBusiness are the risk; he has been told.
- Hours: `readHoursText` now reads day ranges ("יום ראשון–חמישי: …") and
  "א׳-ה׳"; 541 of 656 texts parse, up from 501.
- Business FAQ is generated from the row (`business-seo.ts`), printed once
  and said once in FAQPage; it replaces the newsroom FAQ at the end of
  descriptions (the text after it is still shown under the new one).
- "More" block: 6, paid first, then best rated; link to the category.
- /events/: title, H1, description fixed in code; intro and FAQ are the
  `events` row of `site_pages` (00099, not yet applied), the FAQ in the same
  plain format as a business description.
- Events: `/event/<slug>/`, old ids answer a permanent redirect (308, not
  301); ticket button; HTML descriptions through `event-html.ts`.
- Home: Shabbat card, same Hebcal data as the Shabbat page.

## Event ticket button (client, 21 Dec)

- One button from `ticket_url`: "לרכישת כרטיסים · ₪80" (paid), "להרשמה" (free),
  a disabled "אזלו הכרטיסים" (sold out), none without a link. In the hero
  (website), the invitation card, and a sticky bar on the phone.
- The link pasted into the description is removed (with a label line that
  only introduced it). Each click sends `ticket_click` to analytics.
- Event offers: url, price (ILS), availability, validFrom (published_at); no
  offer without a ticket link.
