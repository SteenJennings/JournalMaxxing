# Dayline design — the point of view

**A field journal, not a lifestyle blog.** Dayline is one person's
private record of their days. It should feel like a well-made notebook
that happens to have photos in it — not like a content app, and not
like every other AI-assisted app that shipped the same warm-beige
palette in 2026.

## The rules (enforced in `Theme.swift`, not by taste alone)

1. **Ink only, no accent color.** There is no accent hue. Ink marks
   the thing that matters on the page: the mic (the one action), the
   selected calendar day, the favorite mark, the mood word, the section
   kicker, the scrapbook margin tick. Everything is ink on paper. Ink
   never does two jobs in one view, and never decorates chrome (tab
   bar, buttons, navigation). The rust accent was cut 2026-11-25 —
   Steen called the orange-brown palette overdone AI slop; the layout
   and elements stayed, the color went. `accent` and `accentText` both
   resolve to `ink`, so the call sites keep reading the same.
2. **Hairlines, not shadows.** Surfaces are separated by a 1px ink
   hairline, never a drop shadow — except the mic, the one element
   allowed to float, and the small dark shadow that keeps white
   caption text legible over photos (text-over-photo is the one
   exception, and it is for legibility, not depth).
3. **Tags are words, not pills.** Tags and mood are set as plain
   lowercase text, separated by middots, under a small-caps label.
   No blue, no purple, no capsules anywhere in the app.
4. **Serif has a job.** Serif is for dates and titles only. Body text
   is the system font — readable, honest, not costume.
5. **Photos are prints.** Media gets a thin frame and a plain-text
   caption (video duration, Live), never a black pill badge.

## What changed in the taste pass (2026-11-23)

- `journalCard` went from 16pt radius + shadow to 12pt radius +
  hairline, no shadow. One card style, everywhere.
- The tab bar and the Polish + Save button went from rust to ink;
  the mic kept rust (later cut to ink with the rest of the accent).
- Tag pills (blue/purple capsules) are gone in Today, Year, and the
  mood display; `TagLine` replaces them everywhere. Mood is the one
  expressive word on a page: italic serif, ink.
- The Year grid is now a month-grouped index (serif month headers,
  day counts, newest first) instead of an undifferentiated grid.
  Favorites finally exist as a feature: `isFavorite` had been an
  orphaned model field since the scaffold — it now has a star toggle
  in EntryDetail and an ink star on Year cards.
- Scrapbook text chunks carry a short ink tick (the margin mark of a
  journal); media badges became plain caption text.
- Trends stopped being a default iOS `List` and joined the design
  language (scroll sections, hairline rows, tabular counts).
- DataView's Form buttons stopped being system blue (`.tint(.ink)`).
- The keyboard no longer covers Polish + Save: interactive dismissal
  plus a Done key (BACKLOG item 9, closed here).

## What changed in the swarm fix pass (2026-11-23)

- DataView stopped being a default iOS `Form` and joined the design
  language (scroll sections, journal cards, hairline rows).
- Trends got a loading state: tapping a tag clears the previous
  insight, shows a spinner, and marks the selected row — it no longer
  shows yesterday's insight while the new one loads.
- The day browser's black pill badge became plain caption text, like
  every other photo caption in the app.
- The success label went from system green to ink.
- Link previews are journal cards now (title + host), not LPLinkView's
  native chrome.
- Ink's text-safe shade (`accentText`, which is just ink now) is used
  for kickers, the mood word, and the selected-day disc.

## What changed in the ink-only palette swap (2026-11-25)

- Steen picked Ink only: `accent` and `accentText` in `Theme.swift`
  both resolve to `ink`. The mic, selected day, favorite mark, mood
  word, kicker, and margin tick are all ink now — no hue anywhere.
- The app icon's rust circle became ink (same circle + lines, no
  color). The layout and elements are unchanged; only the color went.
- The Year card's date + preview text were checked against a real
  screenshot and are on light paper, not over the photo — the dark
  area in the shot is the sunset test image's own dark bottom edge,
  not a background behind the text. No legibility defect there.

## Journal feed + sample journal (2026-11-29)

- A **Journal** tab (book.pages) shows every day in one continuous
  scroll, newest first, each as its full scrapbook. Year is the index
  (tap a day to open it); Journal is the feed (keep scrolling). Rows
  load only their own photos, and the LazyVStack keeps off-screen days
  from loading theirs.
- A **sample journal** lives in the Data tab: "Load sample journal"
  creates seven days of entries with four bundled photos (saved to the
  photo library on seed, so they flow through the real photo code).
  Three days are text-only. The seeded entries are tracked by id, so
  "Clear sample journal" removes exactly those and never touches real
  entries. The seed sets the picks directly, so it sidesteps the
  Appetize ranking crash — design checks can finally show a full
  scrapbook, Journal feed, Year, and Trends with real content.
- Summaries by day/week/theme are the next step (Steen, 2026-11-29):
  a weekly digest and a per-theme summary, building on the Trends
  tag-insight work. Built 2026-11-29 (see below).

## Memory Lane + visual Trends + summaries (2026-11-29)

Steen liked the Memory Lane + Trends concept mock and asked to iterate
on it now. Three pieces, all ink on paper, all in the same voice:

- **Memory Lane** (`Views/MemoryLaneView.swift`): one past day,
  resurfaced as a card at the top of the Journal feed. The pick is
  deterministic — same calendar day in a prior year first ("A year
  ago today"), then a day sharing a tag with today, then a favorite.
  No randomness, no invented prose: the reason is a rule label and
  the line shown is the entry's own first sentence. Medical/negative
  entries are never heroed (`isSensitive` filters them before any
  rule). One memory a day, in-app only, no notifications.
- **Visual Trends** (`Views/TrendsChartView.swift`): entries per
  month as thin ink bars standing on a single hairline (the whole
  axis), with the day count above each bar and the month below.
  Top tags as plain words with counts ("dog 4 · brunch 3"), capped
  at six. It sits above the tag list; the list stays the interactive
  surface (tap a tag for its insight).
- **Summaries** (`Services/WeeklySummary.swift`): a weekly digest
  ("This week", top of Trends) and a per-theme summary that upgrades
  the Trends tag-insight card in place. Both are deterministic facts
  first (days, tags, moods, favorite) plus 2–3 sentences of Foundation
  Models prose when available; when the model is unavailable they
  degrade to a structured digest / the existing trendSummary template,
  never to fake prose. Prose is cached by a stable content hash (id +
  updatedAt + polished text + tags), so most Trends opens do no model
  work. Foundation Models is enough for these two summaries: a week
  of polished entries is ~250–750 tokens, far inside the ~4k-token
  context the polish call already designs around. Embeddings /
  semantic search are not needed here (selection is by date window
  and tag) — they stay parked as DISCOVERY.md phase 7.

## Trends volume, ranges, and pills (2026-11-29)

Steen's verdict on the first seeded Trends: "really crushed and
meaningless" — one week of data meant every tag sat at 1 and the
digest was still just text. Two fixes, same day:

- **Five months of mock data.** The sample journal now seeds July 1,
  2026 to today (~100 entries, ~65% of days, deterministic by day
  hash so the seed is identical every run). 28 realistic templates
  with recurring tags (dog, gym, run, food, cooking, walk, coffee,
  reading), ~35% of entry days carry a photo (cycling the four
  bundled photos), ~5% are favorites. The chart now has real shape
  across five months and tags have real counts.
- **Trends range filter.** Week / Month / All / Custom, as a segmented
  picker at the top of Trends. The chart, top tags, tag list, and
  digest all re-summarize to the selected range. Custom opens a sheet
  with From/To date pickers. The digest is a `periodSummary` for the
  range (not the old 7-day window), capped at the most recent 30
  entries so the model prompt stays bounded even for "All".
- **Top tags are pills now.** A chip per tag with its day count, in a
  horizontal scroll — the most frequent first. The word-cloud idea
  (bigger = more frequent) stays open; pills are the first step.
  The digest is still text for now; the volume is what makes it
  readable.

## Quality swarm pass (2026-11-29)

Second full audit (four lanes: data, Today flow, Trends/Journal/Year,
app shell). One P0, the rest P1/P2. Fixed in this pass:

- **P0 — Save-first (TodayView.polishAndSave).** The old order awaited
  ranking before any persistence, so a crash or stall in ranking lost
  the entry entirely (the Appetize repro). Now the entry is saved with
  fallback picks before ranking runs; ranking only upgrades the
  photos. Ranking also has a 30s timeout (first of ranking/sleep
  wins). `rankedSuggest`/`suggest` take an explicit asset pool so a
  day switch mid-polish can't rank the wrong day's photos, and
  `mediaOverride` is snapshotted up front.
- **YearCard overflow.** Portrait photos overflowed the 110pt frame
  and covered the date/preview — same mechanism as the Memory Lane
  card. Fixed with `.clipped()`.
- **Journal feed stale photos.** The row's `.task` had no id, so edited
  photos didn't refresh until the row scrolled off-screen. Now
  `.task(id: entry.mediaLocalIds)`.
- **Digest race.** Switching Trends ranges mid-load showed the old
  range's digest under the new title. Fixed with a generation counter.
- **Tag-insight race.** Tapping two tags quickly could show the first
  tag's text under the second's heading. Fixed by checking
  `selectedTag == tag` on completion.
- **All-time digest lied.** The 30-entry cap made the facts say "30
  days" while the header said "100 days". The cap is removed; the
  model prompt is already budgeted by `dayLines`.
- **Tab-bar clearance.** Today, Year, Data, and EntryDetailView now
  have the same 80pt bottom padding Trends and Journal already had.
- **DataView copy.** "Load a week of sample entries" now says five
  months.

Still open (queued, not fixed here): stale JSON import overwriting newer
entries (compare updatedAt), dedupe discarding the older text (merge
it), tag insight ignoring the Trends range (themeWindow's 30-day
cutoff), the in-memory `try!` fallback, import security-scoped URL
handling, and the Dynamic Type pass.

Fixed after this pass (2026-11-30): the speech `stop()` 2s delayed task
killing a new recording, the non-recording transcript mirror wiping
typed text, and re-polish discarding stored hand-picks (8b74d93, with
the `===` compile fix in d8bc6dd); seed-over-real-entries duplicates —
the seed now skips days with an existing entry (pre-test eval,
2026-12-01); and `stop()` leaving an audio tap installed when
`audioEngine.start()` throws — the tap is now always removed, so a
failed start can't hard-crash the next recording (pre-test eval,
2026-12-01).

## What we refuse

- Streaks, scores, coaching copy, or anything that turns a journal
  into a habit app. The perfect-day program is paused by Steen's
  choice; the journal is not that app.
- Generic "delight" — confetti, gradients, glassmorphism, emoji as
  decoration. If a surface needs more emphasis, it gets a different
  layout, not a heavier effect.
- Invented narrative prose in stories (see DISCOVERY.md): the agent
  curates and labels; the words stay Steen's.

## Raw seed + backfill classification (2026-11-30)

Steen's question, answered honestly: the tagged seed's tags are hand-written, and Appetize never runs Foundation Models, so no screenshot so far shows the AI categorizing anything. The test for that is a backfill flow, not more mock data.

- `SampleJournal.seedRaw` writes the same five months with only the raw spoken transcript (messy dictation — filler, run-ons), the day's photos, and the favorite flag. Polished text, tags, and mood are left empty. Templates now carry a `raw` spoken version alongside `polished`.
- `BackfillClassifier.classifyUntagged` fetches every entry with an empty polished text and a non-empty raw transcript, runs the exact `polishFull` pipeline live polish uses (Foundation Models first, local rules fallback), and writes back polished text, tags, and mood. Saves every 10 entries; reports per-entry progress and a final count split by backend ("96 with Foundation Models, 0 with local rules").
- Data tab → Sample journal: "Load raw journal (untagged)" then "Classify with on-device AI". The classifier covers all untagged entries, not just seeded ones, so it also backfills imported raw entries. Takes a few minutes for five months.
- The honest check after classifying: compare the model's tags against what each entry actually says, and watch Trends — the chart, pills, and digest are now the model's work, not hand-written. Wrong or generic tags are a polish-prompt finding, not a chart finding.
- Appetize caveat: the flow runs there too, but only the local-rules fallback, so an Appetize classify proves the mechanics, not the model's judgment. The real test is on device.

## Re-classify (2026-11-30)

`BackfillClassifier` has two modes over one loop. `classifyUntagged`
(first pass: empty polished text only) and `reclassifyAll` (every
entry with a transcript, overwriting polished text/tags/mood). The
second is the model-tuning loop Steen asked for: change the prompt or
swap the model, re-run it, and historical entries get re-classified
under the new model — no re-seeding, no re-dictating. The raw
transcript is never touched; it's the source of truth and the AI
fields are regenerable from it. Data tab button is behind a
confirmation dialog because it overwrites. Once the journal is on
Steen's phone, the data is permanent there (SwiftData store survives
the 7-day re-sign; only deleting the app loses it), so seed +
classify is a one-time setup and re-classify is the ongoing tool.

## Diagnostics logging for the on-device test (2026-11-30)

The log already covered decision points (speech permissions/locale/
download, polish backend + tags, photo fetch counts, saves, backfill
totals) in a 500-line ring buffer at Application Support
(`dayline-diagnostics.log`), mirrored to OSLog, shareable from the
Data tab. Three gaps for debugging a real test, now closed:
- **Taps.** Key actions log a `UI` line: Start/Stop recording,
  Polish + Save, Load sample/raw journal, Classify, Re-classify
  (confirmed), Clear sample journal, and every tab switch. So "I
  tapped X and nothing happened" is checkable.
- **Raw model response on parse failure.** When Foundation Models
  returns no `POLISHED:` line, the log now keeps the first 400 chars
  of the raw response — previously that was lost and the failure was
  opaque. On success the parsed tags + the entry's polished text
  suffice.
- **Per-entry backfill lines.** One compact line per classified entry
  (date, tags, mood, backend). The totals alone couldn't trace a bad
  tag to its call; 96 lines is fine for a 500-line buffer on a test
  run, and the dropped-lines marker records overflow.
The log is the debug path on device: the simulator can prove the
plumbing (file written, share works) but only the phone produces
real FM polish, real transcription, and real photo ranking. Send the
log (Data tab → Share log) after a test session, plus the iOS crash
log from Settings → Privacy & Security → Analytics & Improvements →
Analytics Data if the app itself dies.

## Debug toasts (2026-11-30)

Failures used to hide in the diagnostics log until someone shared it.
Now they also surface on screen the moment they happen — but only in
Debug builds. `ToastCenter` (`App/ToastCenter.swift`) is a
`#if DEBUG`-gated singleton: `show` is a no-op in Release, so a
release build never shows them. The toast is a small ink-on-paper
pill at the top of the screen, auto-clears after 4s, never intercepts
taps, and a newer toast replaces an older one. Every toast site also
writes a `Log.event` — the toast is the immediate signal, the log is
the durable record.
Wired sites: polish falling back to local rules (the important one —
the entry still saves and says "Saved", so without the toast there's
no on-screen signal the model didn't run), save failure, transcription
start/stream failures, and the classify/re-classify completion
summary (Foundation Models vs local-rules split).

## Quality fixes before the on-device test (2026-11-30)

Three queued swarm P1s that would bite during the test, fixed:
- **Speech stop() killing a fresh recording.** The delayed 2s
  watchdog in `stop()` cancelled `self.resultsTask` and overwrote
  `self.transcript` unconditionally — if the user tapped the mic
  again inside that window, `start()` had already reset the text
  and installed a NEW results task, so the stale watchdog killed
  the new recording and wiped its transcript. Now it captures the
  task at stop time and only cancels that one, only nils the slot
  if it's still the same task, and only applies the drained final
  text if no new recording started (generation check).
- **Transcript mirror wiping typed text.** The mirror replaced the
  editor when NOT recording, so a stale transcript arriving after
  stop wiped anything typed. The stop handler already appends the
  leftover speech safely, so the mirror now only runs while
  recording.
- **Re-polish discarding stored photos.** `loadEntry` restored the
  entry's photos into `suggestedAssets` but not `mediaOverride`,
  so re-polishing re-ranked and replaced them. Now the stored
  photos are set as `mediaOverride`, and re-polish keeps them.

## CI fix (2026-11-30): Task has no `===`

The 8b74d93 run failed to compile: the stop() watchdog compared
`self.resultsTask === staleTask`, but `Task` is a struct, so `===`
doesn't apply. Fixed with a monotonic `resultsTaskGeneration`,
bumped when `start()` creates a new results task; the watchdog only
nils the live task and only applies the drained final text when the
generation still matches. Lesson: never compare a `Task` for
identity — carry a token.
