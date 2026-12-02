# Apple Journal deep dive — and what Dayline should take from it

Date: 2026-12-02. Researched against the current iOS 26 version of
Apple's Journal (iPhone; iPadOS 26 / macOS Tahoe 26 added the app to
iPad and Mac in 2025). Sources are Apple's App Store listing and
support docs plus independent reviews — full URLs at the end.

Why this doc exists: Steen ran Dayline on his phone on 2026-12-01 and
it worked but "wasn't exactly great," and he says Apple's Journal has
a lot of features worth adding and a much stronger design. This is the
evidence for that comparison, feature by feature and design element by
design element, judged for Dayline as a **personal project, not a
business** — borrow what serves him, ignore the rest. Streaks /
coaching / guilt mechanics stay banned (Dayline's "Deliberately NOT"
list), no cloud/iCloud, no paid entitlements, nothing that needs the
$99 Developer Program.

A first pass at this already exists: BACKLOG.md items 15–20 (filed
2026-12-01) — entry-time suggestions, keep-the-audio, search, Face ID
lock, Places view, neutral stats. This doc **confirms and extends**
those, it does not re-litigate them. The biggest extension is in item
15: Dayline may not need to build moment-grouping at all — Apple's
Journaling Suggestions API hands it to third-party apps.

## (a) How Apple Journal works

### The shape of the app

One reverse-chronological feed of entries, a `+` button at the bottom
to create a new one, filters by attachment type and bookmarks, and a
search field. Tapping an entry opens a calm full-screen view where
photos, places, and voice notes sit inside the text. There is no
separate "today" screen and no calendar-first navigation: the feed is
the home, with a calendar view and a Places map as alternate ways in.
On iPad there is a collapsible sidebar (Insights, settings) and most
of the screen goes to the entries and the editor. (Wikipedia;
ProdApps Design 8.5.)

Journal launched December 11, 2023 with iOS 17.2, iPhone-only. iOS 18
(Oct 2024) added search/sort, Insights, audio transcription, widgets,
State of Mind, and print/export. iOS 26 (Sep 2025) added multiple
journals, inline images, drawings/handwriting, a map view, improved
search, and recover-deleted-entries — and brought Journal to iPad and
Mac for the first time. Rating: 4.8 stars across ~350K App Store
ratings. (App Store listing; MacRumors iOS 18; 9to5Mac iOS 26.)

### 1. Journaling Suggestions — the core idea

"Instead of a blank page, you get a list of moments from your day,
put together on the device from your photos, workouts, the places you
went and what you listened to." (ProdApps.)

How a suggestion is built: on-device intelligence groups recent
activity into moments — a set of photos taken at one location, a
workout plus the playlist that was playing, an outing. Suggestion
categories: Activity (workouts/exercise), Media (podcasts, music,
videos), Contacts (people you message and call), Photos (library,
memories, shared photos), Significant Locations (places you spend
time), State of Mind (moods you log), plus Holidays and Celebrations
added in iOS 26. Each suggestion carries a writing prompt attached to
it, e.g. "What was the highlight of this walk?" or "Why did this song
stick with you?" On quiet days, reflection prompts on gratitude,
kindness, and purpose fill the gap. (9to5Mac iPad review; AppleInsider;
iGeeksBlog iOS 26 beta 7.)

Using one: tap a suggestion and its photos, workout, or podcast drop
straight into a new entry — or preview it first, swipe through the
attachments, select/deselect individual ones, then Add to Entry. You
can also browse suggestions by Recency ("Recent"), and delete a
suggestion with a long-press. Creating a new entry without viewing
suggestions is a setting (Skip Journaling Suggestions). (Apple Support:
"Write in your journal on iPhone"; ProdApps Features 8.0.)

While you write, Apple Intelligence can suggest **customized writing
prompts based on what you write and any photos or drawings you add**
— tap the prompt button in the toolbar, swipe through, tap one to add
it to the entry, up to three per entry. (Apple Support: "Use Writing
Prompts while you write"; "Change your Journal settings".)

Privacy model: suggestions are built on-device from sources you
switch on one by one (Settings → Privacy & Security → Journaling
Suggestions). Two notable toggles: **Prefer Suggestions with Others**
(uses Bluetooth to detect the number of nearby devices/contacts, not
which ones, to prioritize moments spent with people) and **Discoverable
by Others** (on by default; lets contacts' iPhones count you as nearby
for their suggestions — shares no name or location). Suggestions are
created on the iPhone and can sync to iPad. (Digital Trends; MacStories;
allthings.how.)

**The part that matters most for Dayline: the Journaling Suggestions
API.** Apple opened the same on-device suggestions to third-party
apps. Day One and Everlog shipped support days after iOS 17.2. The
API's privacy rule is the key detail: a third-party app can only
access the suggested data *after the user inserts it* — the app shows
Apple's suggestion picker, the user picks a moment, and only then does
the app receive that moment's attachments. Developers cannot
contribute to the suggestion pool, only consume it. (MacStories;
TweakTown.) That means Dayline could offer Apple's moment-grouping
without building any of it — if the API works under free Personal Team
signing (it is a public framework, no special entitlement is
documented, but this needs a compile-time check, not an assumption).

What Apple documents that it does **not** do: no AI that summarizes
entries, infers mood from what you said, finds patterns across
entries, or lets you chat with your history. (Lound comparison, facts
verified against Apple's pages Aug 2026.)

### 2. Entry composition

An entry combines formatted text with photos, videos, drawings,
handwriting, map locations, and voice recordings — and since iOS 26,
**attachments sit inline within the text**, not in a separate media
section. The App Store copy: "Customize the layout by placing
attachments seamlessly within the text you write." iOS 26 also added a
"rich entry layout" covering images, weather data, audio snippets, and
location maps in one polished layout (MacObserver — weather is
reported in roundups, not confirmed in Apple's own docs; reviewers
still list weather as a Journal gap, so treat it as unverified).
(MacObserver; TechRadar.)

- **Text formatting:** lists, quotes, and various text styles; colored
  text and highlighting added in iOS 18. No custom fonts, no page
  colors, no ruled lines. (App Store; ProdApps Design 8.5.)
- **Audio:** record your voice directly into an entry and have it
  **transcribed automatically** (iOS 18+; English only per Apple's
  docs), or record ambient sound for context. The transcription can be
  inserted into the entry ("Add Transcript to Entry"). The recording
  itself stays attached with playback. (App Store; eztoolset.)
- **Handwriting & sketches:** draw/doodle with a finger, or write whole
  entries by hand with Apple Pencil on iPad. (App Store; 9to5Mac.)
- **Places:** attach a location to an entry; a setting adds the current
  location to new entries automatically. (Apple Support settings.)
- **Entry title:** a setting controls whether new entries get a title —
  Always, Only for Moments, or Never. Titles come from the moment or
  are typed. (Apple Support settings.)
- **Moment Date:** a setting uses the date from the moment as the entry
  date, so the timeline sorts by when the event happened rather than
  when you wrote about it. (Apple Support settings; AppleInsider.)
- **Share-sheet capture:** start an entry from another app (Music,
  News, Safari, Photos) via Share → Journal. (Apple Support.)
- **Home Screen quick actions:** long-press the icon for New Entry,
  View Suggestions, Add Photos, Record Audio. (Apple Support.)

What it does not have: no tags, no templates, no On This Day view.
(ProdApps Features 8.0.)

### 3. Multiple journals

iOS 26 lets you create multiple journals — separate journals for
travel, work, gratitude, each with its own name, icon, and color.
Reorder by long-press drag; edit name/color/icon the same way.
(Apple Support; 9to5Mac.)

### 4. Places view (map)

Entries can be viewed on a map based on where they were written, and
you can find entries made nearby. Pins carry the entry; tapping one
opens it. The Places map is repeatedly called out by reviewers as one
of the two screens that are "a pleasure to browse" (the other is
Insights). (App Store; 9to5Mac; ProdApps.)

### 5. Calendar view, search, filters, sort

- **Calendar:** find past entries by date; the calendar marks entry
  days. (App Store; AppleInsider.)
- **Search (iOS 18+, improved in iOS 26):** text search by word or
  phrase, plus filters by category — Photos, Drawings, Reflections,
  Locations, Bookmarked — and by date and mood. Recent searches are
  shown. (eztoolset; GeekChamp; 9to5Mac iOS 26.)
- **Sort:** by date, and by Moment Date vs entry date. Filter by
  attachment type (text-only, photos, audio, videos) and bookmarks.
  (AppleInsider; Wikipedia.)
- **Bookmarks:** save entries for fast lookup. (Wikipedia.)

### 6. Insights

Added in iOS 18. A dedicated page (plus an optional summary strip at
the top of the journal, toggled in Settings → Show Insights Summary)
showing: current writing streak, days journaled, longest streak,
longest writing gap, total words written, average words per entry,
times a location has been visited, places visited, entries per
month/year. A calendar of entry days sits on the page. Apple's framing
is "fun stats that encourage you to write more frequently."
(MacRumors iOS 18; Wikipedia; Apple Support settings; ProdApps.)

### 7. Widgets (Home Screen + Lock Screen)

Widgets show the current streak at a glance or present writing
prompts that change throughout the day. Lock Screen widgets offer
direct access to record audio, add photos, log a state of mind, or add
location. (App Store; AppleInsider; MacRumors iOS 18.) Reviewers note
the streak widgets can freeze or claim you have no streak when you
do, apparently tied to iCloud sync. (ProdApps Performance 7.5.)

### 8. Face ID / passcode lock

Lock the journal so only you can open it with Face ID, Touch ID, or
your device passcode. Three paths: long-press the app icon → Lock;
in the app, More button above the Insights summary → Lock Journal;
Settings → Apps → Journal → Lock Journal. You can choose how quickly
it locks again. Limitation reviewers flag: **there is no passcode of
its own** — the lock reuses your device passcode, so anyone who knows
it can open the journal. (Apple Support: "Protect your journal
entries"; ProdApps Security 9.0.)

### 9. State of Mind / Health

Log your state of mind right inside Journal and save it to the Health
app; writing time is automatically saved as Mindful Minutes in Health.
(Apple Support; App Store.)

### 10. Scheduling / reminders

Set a journaling schedule — a notification at a chosen time on chosen
days — or let Journal nudge you at times that fit how you use the
phone. iOS 26 added smart notifications that prompt at contextually
relevant times, and notifications when new journaling suggestions are
ready. (App Store; AppleInsider; iGeeksBlog.)

### 11. Export / print / backup / recover

- **Whole journal:** Settings → Apps → Journal → Export All Journal
  Entries produces a single ZIP (AppleJournalEntries.zip) with entries,
  photos, locations, and other media. (thedroidguy; ProdApps.)
- **Per entry / range:** print individual entries or a date range, or
  save them as PDF via Share. (thedroidguy; App Store.)
- **Backup:** entries are NOT in a regular iCloud backup; they sync
  through iCloud (end-to-end encrypted with two-factor Apple Account)
  or are included in an encrypted local backup to Mac/PC. (Apple
  Support: "Protect your journal entries".)
- **Recover deleted (iOS 26):** recently deleted entries can be
  restored, like Photos' Recently Deleted. (9to5Mac iOS 26; TechRadar.)

### 12. What it notably does not do

No tags, no templates, no On This Day view, no automatic weather
(per reviewers), no Apple Watch app, transcription is English-only,
suggestions only come from the iPhone (they can skip days after a
time-zone change), handwriting on iPad can vanish after saving, and
very large journals (a million words / 3,000 entries was one report)
can push it into crashes. No custom fonts or page colors; photos
follow a blog-like layout rather than a scrapbook one. (ProdApps
Features 8.0 / Performance 7.5; ToolGPA.)

## (b) Design analysis — what makes Apple's design stronger

ProdApps rates Journal's design 8.5/10. The honest summary of why it
feels stronger, element by element — and where Dayline's own design
is actually the more distinctive one.

### 1. The feed is text-led, not media-led

Apple's feed row is a **title, the first lines, and one photo**. That
is the whole row. It is light, scannable, and fast: you can read a
month of days in one screen of scrolling, and the one photo is a
memory cue, not the content. Dayline's Journal feed shows **each
day's full scrapbook** — the complete text interleaved with every
photo. It is richer per day and much heavier per screen: one day can
fill the viewport, and a month of browsing is a long scroll of full
pages. Apple's row says "here is what happened, tap for the story";
Dayline's row says "here is the whole story, keep scrolling." The
feed is the first thing you see every open; Apple's lightness is the
single biggest design gap.

### 2. Every entry has a title

Apple entries carry a title — from the moment ("Lunch at Duke's") or
typed — and the title is what the feed row leads with. A title is a
handle for memory: you scan titles and know which day you want.
Dayline entries have a date and a tag line, no title. Dates all look
alike; "Tuesday, November 24" carries no information until you read
the text. Titles are the cheapest scannability win in the app.

### 3. Suggestions are the entry point, not a feature

Apple's compose flow does not start with a blank page. The `+`
button opens suggestions first: moment cards, each with its grouped
attachments visible (a photo strip, a workout line) and a prompt
question doing the work of a first sentence. The card answers "what
happened" and "what should I write" at the same time. Dayline's Today
opens to a mic and silence; the day's photos exist behind a "Browse
today" tap, and there is no prompt anywhere. The design lesson is not
"add a suggestions tab" — it is that the **starting screen should
already contain something to react to**.

### 4. Native restraint: one typeface, one hierarchy, no decoration

Journal looks like an Apple app in the best sense: SF Pro throughout,
the standard iOS type scale (large title → headline → body → caption),
standard row heights, standard navigation. Nothing in it is trying to
be noticed. That restraint is doing real work: because chrome is
utterly predictable, the content — your words and photos — is the only
thing that varies, so it is the only thing you look at. Dayline's ink
on paper is more *distinctive* than Apple's default, and its serif
dates and hairlines are a genuine editorial voice Apple does not
have. But Dayline's voice is carried by custom rules that have to be
re-decided on every new surface (see the DESIGN.md rule drift: rule 3
says "no pills" while Trends top tags are pills), whereas Apple's
restraint is the system default — it cannot drift. The lesson for
Dayline is not to become generic; it is that **every new surface
should reuse the same three or four moves** (serif date, small-caps
kicker, hairline, ink mark) and nothing else, so the voice stays
consistent without a rulebook.

### 5. Insights is a dashboard, not a chart

Apple's Insights page is a browsable summary: streak count, a
calendar marking entry days, words written, places visited — stats as
a set of small, glanceable modules you can scan in seconds. Dayline's
Trends is one thin ink bar chart plus a digest paragraph plus tag
pills: it is a good chart and a good paragraph, but it is not a
dashboard. You cannot glance at Trends and answer "how much did I
write this month?" The borrowable element is the **summary strip at
the top of the feed** (Apple makes it a toggleable setting): a few
neutral counts — days journaled, words written — sitting above the
entries, so the shape of the journal is visible without opening a
separate tab.

### 6. The map is a second way to remember

Places is not a feature, it is an alternate index: the same entries,
arranged spatially instead of chronologically. Time and place are the
two ways people actually recall a day ("when was it?" / "where was
it?"), and Apple gives both first-class views. Dayline gives only
time (Year grid + calendar). The map is also the most visually
distinct screen in Apple's app — a field of pins is immediately
legible in a way a list of dates is not.

### 7. Liquid Glass chrome gets out of the way (iOS 26)

iOS 26's Liquid Glass gives Journal translucent toolbars and a tab
bar that shrinks as you scroll and expands when you need it — chrome
recedes so content fills the screen. Dayline's design rules refuse
glassmorphism explicitly ("no gradients, no glassmorphism"), and
that refusal is right for the ink-on-paper voice. The borrowable
principle is not the glass, it is the **behavior**: chrome that
shrinks on scroll and returns on demand. Dayline already floats its
tab bar; making it recede while scrolling would buy the same
content-first feeling without touching the palette.

### 8. Where Dayline's design is already ahead

Say it plainly, because it is true and it matters for what to borrow:

- **Scrapbook peppering beats Apple's blog layout.** Apple's photos
  sit in a blog-like block between paragraphs; Dayline interleaves
  them left/right through the text, which reads like a page and
  feels like a memory. ProdApps itself calls Apple's layout "a little
  sterile" for a paper diary.
- **The ink-on-paper voice is more distinctive.** Apple's design is
  strong because it is invisible; Dayline's is strong because it has
  a point of view (field journal, serif dates, hairlines, one ink
  mark per view). Do not trade the voice for Apple's neutrality.
- **The mic as the one action.** Apple's `+` opens a menu of choices;
  Dayline's mic is one tap to talking. For a voice-first journal,
  that single obvious action is the better design.

## (c) Gap map — Apple Journal vs Dayline today

Status per row: **have** (Dayline already does it), **partial**
(present but thinner, or the pieces exist without the surface),
**missing** (not built), **deliberately-not** (decided against, do
not re-litigate without Steen changing his mind).

| Apple Journal feature | Dayline today | Status |
|---|---|---|
| Journaling Suggestions (moments + prompts) | Memory Lane resurfaces past days; no entry-time suggestion; day's photos behind "Browse today" | **Partial** — BACKLOG 15; extended below via the Suggestions API |
| Writing prompts while composing | None; polish is freeform | **Missing** — part of 15 |
| Audio record + auto-transcription, recording kept | Transcribes live via Speech framework; audio discarded after transcription | **Partial** — BACKLOG 16 (keep the audio) |
| Voice as the entry (talk → finished entry) | Core of Dayline: speak → Foundation Models polish → tags + mood | **Have — ahead** (Apple transcribes; it does not polish, tag, or infer mood) |
| AI polish / tags / mood from what you said | Foundation Models polish + tags + mood; local-rules fallback; re-classify loop | **Have — ahead** (Apple documents no entry summarization or classification) |
| Photos ranked by relevance to your words | Vision-label ranking against transcript + polished text; ~60% matched + quality slots | **Have — ahead** (Apple attaches photos; it does not rank them against the text) |
| Scrapbook layout (photos interleaved in text) | ScrapbookLayout: text chunks with media alternating left/right, videos full-width | **Have — ahead** (Apple's is blog-like blocks; iOS 26 inline images are new there) |
| Inline images in text | Yes, the scrapbook is inline by design | **Have** |
| Entry titles | No titles; date + tag line only | **Missing** |
| Feed rows (title + first lines + one photo) | Journal feed shows each day's full scrapbook | **Partial** — the feed exists, the row is too heavy |
| Multiple journals | One timeline by design | **Deliberately-not** (one timeline is the point) |
| Places view (map) | No location capture at all | **Missing** — BACKLOG 19 |
| Calendar view | MonthCalendarView with entry dots; tap a day to open/edit it | **Have** |
| Search + filters + sort | No search anywhere in the app | **Missing** — BACKLOG 17 (near-term) / DISCOVERY step 2 (full) |
| Bookmarks | Favorites (star toggle, Year card mark) | **Have** (equivalent) |
| Tags | FM tags, lowercase words with middots (DESIGN rule 3) | **Have — ahead** (Apple has no tags at all) |
| Insights (stats dashboard) | Trends: bar chart + digest + tag pills; no counts strip, no entry-day calendar | **Partial** — BACKLOG 20 (extend to a summary strip) |
| Streaks | None, banned | **Deliberately-not** |
| Widgets (Home / Lock Screen) | None | **Missing** — BACKLOG 5 (quick capture); widget needs a free-provisioning re-check |
| Home Screen quick actions | None | **Missing** — part of 5 |
| Face ID / passcode lock | None | **Missing** — BACKLOG 18 |
| State of Mind → Health | One-word mood only; no Health integration | **Deliberately-not** (mood is lighter and better) |
| Scheduling / reminder notifications | No notifications anywhere by design | **Deliberately-not** (no-nag stance; a single optional evening nudge would need his explicit ask) |
| Export (JSON + Markdown) | Data tab: JSON full + Markdown export, JSON import | **Have** (Apple: ZIP + PDF/print — a PDF export would be a nice-to-have, not a gap) |
| Recover deleted entries | No deletion UI at all | **Missing** — new (see recommendations) |
| Handwriting / sketches | None | **Missing** — not recommended (see below) |
| Share-sheet capture from other apps | None; share extension parked | **Missing** — needs a free-provisioning re-check before scoping |
| On This Day resurfacing | Memory Lane card (anniversary first, then shared tag, then favorite), sensitivity-filtered | **Have — ahead** (Apple has no On This Day view) |
| Themes / collections / trips | Planned in DISCOVERY.md (phases 1–6), not built | **Missing** — Discovery-layer dependency |
| Weather in entries | None | **Missing** — not recommended (likely needs the paid program; see below) |
| Cross-device sync | None; local only | **Deliberately-not** (no cloud, no account) |

## (d) Recommended adds, ranked by value for Dayline

Ranked for a personal app: what makes tonight's journaling better,
not what fills a feature matrix. Items 15–20 are the BACKLOG versions
— confirmed here, with the extensions noted. New items get the next
numbers (21–23) for filing into BACKLOG.md.

### 1. Entry-time suggestions via Apple's Journaling Suggestions API — extends BACKLOG 15

The single highest-value borrow, and it is two things at once: the
biggest functional gap (blank page) and the biggest design gap (the
starting screen contains nothing to react to). Instead of building
moment-grouping, **use Apple's**: present the system suggestion
picker from Today on an empty day, and the user's pick drops its
attachments (photos, workout, place, song) into the day, with the
suggestion's prompt question shown as the first line to answer. The
day-scoped photo fetch and the Vision ranking already exist, so a
picked moment plugs into the same pipeline — the suggestion supplies
the starting material, Dayline still does the polish and the ranking.

**Correction (2026-12-02): the entitlement is real, and the original
wording above was wrong.** The first version of this section said the
API is "a public framework with no special entitlement documented."
That is false. Apple's own Journaling Suggestions documentation
states the `com.apple.developer.journal.allow` entitlement is
required, and "the suggestions picker fails to present without it"
— added by enabling the Journaling Suggestions capability in Xcode.
Whether that entitlement works under free Personal Team signing is
unresolved from public docs: one independent entitlement reference
lists `com.apple.developer.journal.allow` as "Restricted" (no public
request form; via an Apple representative, a partner program, or a
DTS incident), while Apple's docs describe enabling it in Xcode as
a normal capability and real third-party apps (e.g. Zoho Notebook)
ship with it. Apple's supported-capabilities table does not resolve
it in text form.

What it would take: **new capability, medium scope.** Add the
JournalingSuggestions framework, present its picker, handle the
returned moment (attachments + prompt). **Before building anything,
run the 2-minute test on Steen's Mac:** Dayline target → Signing &
Capabilities → + Capability → Journaling Suggestions, with his
Personal Team selected. If Xcode provisions it, the API is viable
and this stays recommendation #1. If Xcode refuses it
("entitlement not allowed" / not available to this team), the API is
blocked under free signing and the fallback is the BACKLOG 15 plan
(a Dayline-built moment card from the day's own photos + a prompt
question) — same screen, weaker grouping. Privacy note: the app only
receives a moment after the user picks it, so nothing about his day
leaks to Dayline before he chooses.

### 2. Entry titles + lighter Journal feed rows — NEW (21)

The cheapest design win in the whole comparison. Add an optional
title per entry (auto-filled from the first line of the polished text
or from the picked moment, editable in Today), and change Journal
feed rows from the full scrapbook to Apple's shape: **serif date,
title, first two lines, one photo**. The full scrapbook stays one tap
away in EntryDetailView. This is what makes the app feel designed
rather than assembled: a month of days becomes scannable in seconds,
and the title becomes the handle you remember a day by.

What it would take: **small UI, small–medium scope.** One new model
field (`title`, optional, on DayEntry), auto-fill at polish time,
edit in Today, and a new lightweight Journal row. No new permission,
no new capability. The full-scrapbook row can stay as a "expand"
state if he misses it — but try the light row first.

### 3. Keep the voice recording — BACKLOG 16, confirmed

Hearing your own voice from a day is a memory cue nothing else
replaces, and it is the most faithful record of the day — the polish
is a derived artifact. Record alongside transcription (the audio
tap is already installed for speech; capture it), store the file
locally, reference it from the entry, and play it back from the entry
view with a waveform. Apple's version keeps the recording with the
transcription; Dayline currently throws the audio away.

What it would take: **new capability, medium scope.** Audio capture
to file next to the transcription stream, a file reference on
DayEntry, a player UI in the entry view, and a storage/retention
answer before building (recordings accumulate — a per-day file with a
size display in the Data tab, and a "delete recording, keep text"
option, is the minimal honest design).

### 4. Search — BACKLOG 17, confirmed

Table stakes once the journal holds months of entries, and the gap
Apple closed in iOS 18 that Dayline still has open. Near-term version:
plain text search over raw + polished text, tags, and mood, with date
and tag filters, living in the Journal tab (a search field pinned at
the top of the feed, Apple's placement). The Discovery layer's
taxonomy-planned search (DISCOVERY.md step 2) is the fuller version
and should replace this when it lands — build the simple one now
rather than waiting for the layer to search at all.

What it would take: **small UI, small–medium scope.** SwiftData
predicate search over stored text fields; no new permission, no new
capability, no model work. The ranking is the only judgment call:
exact tag match first, then text match, newest first.

### 5. Face ID lock — BACKLOG 18, confirmed

The smallest scope on this list for a real privacy win: anyone
holding the phone can read the journal today. Lock on launch (and on
return from background after a timeout) with Face ID, passcode
fallback, optional and off by default until he asks for it on.
Apple's limitation is worth copying honestly: the lock reuses the
device passcode, so it is not a separate vault — it stops a casual
snoop, not someone who knows his passcode.

What it would take: **small UI, small scope.** LocalAuthentication
(`LAContext`), a lock gate in the app root, a toggle in the Data tab.
No new permission beyond the Face ID prompt, no paid entitlement.

### 6. Location capture + Places view — BACKLOG 19, confirmed

Time and place are the two ways people recall a day, and Dayline
only has time. Capture the day's location (opt-in: a per-day "add
current location" at save time, Apple's settings model — not
continuous tracking), store it on the entry, and show entries on a
map. This also feeds the Discovery layer's Places/Trips design
(DISCOVERY.md step 4), which already wants geocoded places and trip
clustering — location capture is the prerequisite that unlocks it.

What it would take: **new permission + new capability, medium–large
scope.** CoreLocation "when in use" permission, a coordinate + place
name on DayEntry, a MapKit view, and the geocode cache from
DISCOVERY.md. Do not build the map before capture exists; the capture
is the item, the map follows. Note the platform limit from
DISCOVERY.md: location depends on photo EXIF or the capture moment —
a day with neither simply has no place facet.

### 7. Insights summary strip — extends BACKLOG 20

Apple's Insights works because it is glanceable: a few neutral counts
at the top of the feed, not a separate analytics page. Add the strip
to the top of the Journal tab (toggleable, Apple's setting model):
days journaled this month, words written, average words per entry,
places visited once item 6 exists. Descriptive only — counts, no
verdicts, no streaks, no gaps. The existing Trends chart and digest
stay as the deeper view.

What it would take: **small UI, small scope.** Computed counts from
the existing store; no new permission, no model work.

### 8. Entry deletion + recover deleted — NEW (22)

Dayline has no entry deletion UI at all, which is itself a gap
(there is no way to remove a bad entry), and Apple added
recently-deleted recovery in iOS 26. Pair them: delete from
EntryDetailView (with confirmation), entries go to a Recently Deleted
list in the Data tab for 30 days, then are removed. This also
unblocks the dedupe hazard's last edge: a duplicate entry can be
deleted by hand instead of only by the launch dedupe.

What it would take: **small UI, small scope.** A soft-delete flag +
timestamp on DayEntry, a filtered list in the Data tab, a purge pass.
No new permission.

### 9. Quick capture — BACKLOG 5, confirmed

Apple's Home Screen long-press actions (New Entry, View Suggestions,
Add Photos, Record Audio) and its Lock Screen widgets are the same
idea as Dayline's quick capture: the "one-second journal" lives or
dies on how fast you can start talking. A widget that starts
recording immediately, plus the long-press actions, is the version of
this that fits Dayline. Note the standing caveat from BACKLOG 5: the
widget/share-extension path was parked in Phase 2 pending a
free-provisioning signing re-check — verify that before scoping the
build, and if widgets need the paid program, the long-press actions
alone are still worth doing (they need no extension).

What it would take: **new capability, medium scope.** Widget
extension + App Intents for record-now; long-press quick actions are
small. Re-check free provisioning first.

### 10. Entry formatting (lists, quotes) — BACKLOG 11 (partial), confirmed

Apple's formatting stops at lists, quotes, and a few text styles —
and that is enough. Dayline's polished text is one unbroken block;
the "Dinner at Duke's" footer and sub-caption ideas in BACKLOG 11
are the Dayline-native version of the same need (shape the text,
don't just approve it). Small, and it belongs after the bigger
structural items above — formatting a feed you cannot scan is
polish on the wrong surface.

What it would take: **small UI, medium scope.** A lightweight
attributed-text model for the polished text (list/quote markers from
the polish prompt, rendered in the scrapbook). The prompt side is the
work, not the rendering.

### Not recommended

- **Handwriting / sketches.** Apple's is an iPad + Apple Pencil
  story; finger-drawing on an iPhone journal is low value for Steen
  and a real scope cost. Skip.
- **Weather in entries.** Reported in iOS 26 roundups but not in
  Apple's own docs, and reviewers still list weather as a Journal
  gap — unverified. More importantly, WeatherKit is a paid-program
  capability, which violates the $0 constraint. Skip unless it turns
  out to be free-tier accessible, which is unlikely.
- **Multiple journals.** Deliberately not — one timeline is the
  point of Dayline.
- **State of Mind / Health integration.** Deliberately not — the
  one-word mood is lighter and better, and Health is a second system
  to maintain.
- **Scheduling / reminder notifications.** Deliberately not — the
  no-nag stance stands. If he ever wants a single optional evening
  nudge, that is his explicit ask, not a borrow.
- **Streaks, coaching, guilt mechanics.** Banned. Apple has them;
  Dayline must not, even though Insights is the natural place they
  would go. The neutral counts in item 7 are the line: describe,
  never judge.

## (e) The memory perspective — reconstruction vs retrieval (2026-12-02)

Steen (2026-12-02): "from a memory perspective this Apple Journal
is actually really strong." He is right — and it is worth being
precise about *which* memory job Apple is strong at, because that is
the question the Dayline-vs-Apple decision turns on.

Apple's memory strength is **reconstruction**. It remembers what
happened — the photos, the places, the workout, the song — groups
them into moments, and hands them back as prompts before you write.
That is the "unwritten memories" job (DISCOVERY.md's term for days
with photos but no entry), done with data Dayline does not even
collect: workouts and routes, music and podcasts, contacts, significant
locations. The Places map and the calendar are the same strength from
different angles: spatial memory and temporal memory. Search is
retrieval of what you already wrote. Audio + transcription is a
verbatim record. All of it is the phone reconstructing the day for
you, so you never start from a blank page — or a blank memory.

What Apple does **not** do is **retrieval and strengthening** — the
half that makes a memory stick rather than just resurface once:

- **No On This Day resurfacing.** Nothing brings a day back a year
  later on its own. Dayline's Memory Lane already does this
  (anniversary first, then shared tag, then favorite), and Apple has
  no equivalent.
- **No active recall.** Nothing quizzes you on a past day ("what did
  you have for dinner last Tuesday?"), which is the testing effect —
  recalling beats re-reading for retention. This is BACKLOG 14(a).
- **No chaining.** Moments stay single entries; nothing links them
  into a trip or a story. Trips are the flagship chain in
  DISCOVERY.md step 5.
- **No concept search.** No "show me all the gym days" — Apple
  searches text and filters by type, not by what the day was about.
  That is DISCOVERY.md step 2 (taxonomy-planned search).
- **No entry format for recall.** Apple never asks "what do you want
  to remember about today?" and never considers whether AI polish
  weakens the generation effect (your own words stick better than
  readymade text). That is BACKLOG 14(b).

So the division of labor, if the Suggestions API turns out to be
usable under free signing (see the correction in (d) item 1):
**Apple does the reconstruction, Dayline does the remembering.**
Apple hands Dayline the moment it reconstructed; Dayline keeps the
voice, polishes it, ranks the photos, resurfaces it a year later,
quizzes you on it, and chains it into trips. That is a better split
than either app alone — and it is the sharpest statement of what
Dayline is for: not a journal (Apple already has one), but the memory
layer on top of one.

If the API is blocked under free signing, the split still holds in
weaker form: Dayline rebuilds the moment card itself from the day's
photos (BACKLOG 15 fallback) and keeps everything else. The
reconstruction gets thinner; the remembering stays the point.

## Sources

- App Store — Journal: https://apps.apple.com/us/app/journal/id6447391597
- Apple Support — Write in your journal on iPhone:
  https://support.apple.com/en-au/guide/iphone/iph9824e83ce/ios
- Apple Support — Protect your journal entries on iPhone:
  https://support.apple.com/guide/iphone/protect-your-journal-entries-iph9c59b1557/ios
- Apple Support — Change your Journal settings on iPhone:
  https://support.apple.com/en-au/guide/iphone/iphf965002cf/27/ios/27
- ProdApps — Journal Review & Alternatives:
  https://productivity-apps.com/apps/apple-journal
- ToolGPA — Apple Journal: https://toolgpa.com/tools/apple-journal
- 9to5Mac — Apple Journal coming to iPad and Mac with big upgrades:
  https://9to5mac.com/2025/06/17/apples-journal-app-is-coming-to-ipad-and-mac-with-big-upgrades/
- 9to5Mac — iPadOS 26 Journal review:
  https://9to5mac.com/2026/01/05/ipados-26-adds-new-journal-app-and-ive-been-using-it-almost-every-day/
- TechRadar — Journal coming to iPad and Mac, 6 new features:
  https://www.techradar.com/phones/ios/apple-journal-is-finally-coming-to-the-ipad-and-mac-with-6-new-features-and-they-could-be-the-reason-i-switch-from-notes
- MacRumors — iOS 18 brings Insights, widgets, Health to Journal:
  https://www.macrumors.com/2024/06/10/ios-18-brings-new-insights-to-journal-app/
- MacRumors — Apple releases iOS 26 with Liquid Glass:
  https://www.macrumors.com/2025/09/15/apple-releases-ios-26/
- Apple — All New Features, iOS 26 (PDF):
  https://www.apple.com/os/pdf/All_New_Features_iOS_26_Sept_2025.pdf
- MacObserver — iOS 26 features incl. Journal rich entry layout:
  https://www.macobserver.com/news/apple-intelligence-isnt-for-everyone-but-these-ios-26-features/
- MacStories — Apple's Journal App: Journaling for All?
  (Journaling Suggestions API):
  https://www.macstories.net/reviews/apples-journal-app-journaling-for-all/
- Digital Trends — Journaling Suggestions privacy:
  https://www.digitaltrends.com/phones/no-your-iphone-journaling-suggestions-isnt-spying-on-you-news/
- allthings.how — Turn off Journaling Suggestions:
  https://allthings.how/how-to-turn-off-journaling-suggestions-in-the-journal-app/
- thedroidguy — Lock and back up Journal:
  https://thedroidguy.com/iphone-journal-app-lock-1294666
- Wikipedia — Journal (Apple): https://en.wikipedia.org/wiki/Journal_(Apple)
- rottenwifi — iPadOS 26 Journal review:
  https://blog.rottenwifi.com/ipados-26s-journal-app-made-my-ipad-a-surprisingly-good-daily-journal/
- Lound — Apple Journal comparison:
  https://lound.ai/compare/apple-journal/
- iGeeksBlog — iOS 26 Beta 7 changes:
  https://www.igeeksblog.com/ios-26-beta-7-changes/
- GeekChamp — Journal app on iPhone in iOS 18:
  https://geekchamp.com/how-to-use-all-the-new-features-in-journal-app-on-iphone/
- eztoolset — How to Use Journal in iOS 18:
  https://eztoolset.com/how-to-use-journal-in-ios-18-complete-iphone-guide/
- Apple Developer — Journaling Suggestions:
  https://developer.apple.com/documentation/journalingsuggestions
- Apple Developer — Presenting the suggestions picker and processing
  a selection:
  https://apple-docs.everest.mt/docs/journalingsuggestions/presenting-the-suggestions-picker-and-processing-a-selection/
- Apple Developer — Supported capabilities (iOS):
  https://developer.apple.com/help/account/reference/supported-capabilities-ios
- John Haney — Apple Entitlements That Require Approval:
  https://www.johnhaney.com/blog/apple-restricted-entitlements/
