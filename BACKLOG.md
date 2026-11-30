# Dayline Backlog — core-app improvements

Status: **proposed** (Steen, 2026-10-21 — "lets revisit this soon",
2026-11-23). None of these is started. The Discover/Memory Lane design
lives separately in `DISCOVERY.md`; this file is the core app — capture,
trust, and the reading experience. Ordered by value; revisit and re-rank
with field-test evidence before building anything.

## P0 — Protect the words

### 1. Draft autosave + recording-interruption handling — DONE (swarm fix pass, 2026-11-23)
Drafts persist per day (`DraftStore`, `dayline-drafts.json`), debounced
as you type/dictate, restored when a day is opened, cleared on save.
`AVAudioSession` interruption + route-loss handling stops recording
cleanly with a message instead of leaving a frozen "Listening" state.
The results stream dying mid-recording also stops cleanly now. (A
manual "resume" is still a tap on the mic — no auto-resume.)

### 2. Backup nudge
Everything is local by design and export is manual today (Data tab).
Add a quiet "no backup in 30 days" badge on the Data tab so a lost phone
never means a lost journal. No cloud, no account — just a reminder to
export.

## P1 — Capture the way a day actually happens

### 3. Journal in moments (timestamped segments on one day page)
One page per day stays right, but capture shouldn't require one nightly
sitting. Dictate at 10am, again at lunch, again at night — each appends
as a timestamped segment to the same day page, polished together or per
segment.

### 4. Chunked polish for long dictation — DONE (swarm fix pass, 2026-11-23)
Talk for five minutes and the Foundation Models ~4k-token context
ceiling overflows; polish falls back to near-raw text (accepted limit).
Transcripts over ~8000 chars are now polished in sentence-boundary
chunks (~6000 chars each) and stitched; a chunk that fails falls back
to its own raw text plus keyword tags instead of losing the rest.

### 5. Quick capture
Lock-screen / Home Screen widget or Action Button shortcut that starts
recording immediately. The "one-second journal" idea lives or dies on
how fast you can start talking. (Widgets/share extension were parked in
Phase 2 — re-check free-provisioning signing for the extension when
scoping this.)

## P2 — Make the page yours

### 6. Reorder photos + pick your own highlight — PARTIAL (swarm fix pass, 2026-11-23)
Media selection is hand-pickable today (day browser), but order is
algorithmic and the highlight/cover is the algorithm's pick. Let Steen
reorder and set the cover per day. What the swarm pass did: a re-polish
no longer clobbers an existing highlight (it keeps the stored cover
when it's still in the media set), and saved media order is preserved
across relaunch. Manual reorder + manual cover pick are still open.

### 7. Live Photo motion
Live Photos show a badge only today. Playing the motion in the
scrapbook (and later in Stories) is the single biggest "this feels
alive" upgrade for the least design risk.

### 8. Live preview while composing
The scrapbook preview appears after Polish + Save; ranked picks could
shape up live as you write, so you're composing the page rather than
approving it after the fact.

## P1 — Prove the transcription, widen the photo pool (parked 2026-11-30)

### 9. WhisperKit transcription test + swap
Steen's concern: Apple's speech-to-text as he knows it from iMessage
is terrible, and that's the weak link — Foundation Models polish is
only as good as the transcript it gets. Note the app does NOT use
iMessage dictation; it uses the iOS 26 Speech framework
(SpeechAnalyzer/SpeechTranscriber, on-device), which is a different,
more capable path. But the test decides, not the claim. On-device
test: dictate real entries and judge whether the transcript is clean
enough for polish to work with. If it's not, swap in WhisperKit (the
open-source on-device voice model, the Wispr Flow competitor) as the
transcriber — the Summarizer's backend seam is built for exactly this
kind of swap. NOT a priority until on-device testing works; definitely
a thing after that.

### 10. Week-fallback photo pool
Today the ranking pool is the day's photos only — a day with no
photos gets no photos. Widen the search: if the day has no photos,
pull from the week (same day-window query, expanded). Steen trusts
Apple's Vision/search here; the change is just the query window,
not the model. Also lets a quiet day borrow a good photo from nearby.

## P2 — Make the page yours, continued (parked 2026-11-30)

### 11. Scrapbook customization
Steen's words: "park these ideas for later." All one theme — the page
should be editable after the AI drafts it, not just approvable.
- Add a photo manually to a scrapbook section (paste/drop a photo in),
  resize it, add a sub-caption that isn't necessarily tied to the exact
  text under it.
- Text-only post: a day with no photos is fine, no forced media.
- Formatting: bullet points, emojis, character in the text instead of
  one giant wall-of-text paragraph. The polished text should be
  shapable, not just a 10-sentence block.
- The "Dinner at Duke's" footer: a line at the bottom of the entry
  tied to a photo — e.g. the entry ends with a photo and the caption
  "Dinner at Duke's restaurant" under it, so a specific moment gets
  its own photo + line instead of being buried in the paragraph.
  Steen (2026-11-30): the caption is translated from voice and
  assigned to the photo in formatting — the AI lifts the line out of
  the spoken entry and attaches it to the photo. Parked as a later
  fix, not a now-build.

### 12. Day media surface + quick post-save photo add (parked 2026-11-30)
Steen: "just some more ideas." The entry flow starts with text —
dictate/write first — then photos pre-populate around it. But also
surface the day's media explicitly: "these are the photos and videos
from the day," so you can scan what happened and not forget anything
from your day. The app may pre-select its suggested photos, but the
user can change them. And after the post goes out, there should be a
fast way to go back in and grab a photo into it — post-save editing
should be one tap, not a re-do of the entry.

## P1 — Learning & cognition (exploration, 2026-11-30)

### 13. Weekly goal tracking — EXPLORATION
Steen: track a weekly goal, push on it in updates, and remind us about
our goals on entry. Not a build yet — the exploration defines the shape.
- A goal for the week (e.g. "run 3x", "write every day", "cook twice"),
  set in plain words. The journal already encodes what happened
  (tags, moods, text), so a goal like "run 3x" may be detectable from
  entries — or the user confirms it. Exploration question: tag match,
  user confirm, or both?
- Pushed in updates: the weekly digest (Trends) shows where the goal
  stands, as progress, not a verdict.
- Reminded on entry: a line on the Today page when you open it to
  journal — the goal and where you stand — not a notification.
- Constraint to respect: the "Deliberately NOT" list bans streaks /
  coaching / guilt mechanics. A goal reminder is a nudge, not a
  streak. The exploration must draw that line explicitly: what counts
  as a reminder vs. a guilt mechanic, and where the reminder lives so
  it never becomes a red badge.

### 14. Memory & recall: quizzing on past days, and a science-backed entry format — EXPLORATION
Steen: quiz us on cognition about days in the past, or at least find a
science-backed approach for the entry format to improve memory/recall.
Two halves, one exploration.
- (a) Quizzing: active recall of a past day — a question about what
  happened ("what did you have for dinner last Tuesday?"), answered
  from memory, then the entry reveals. The act of recalling is the
  point; no score needed. Open questions: when does it appear (on
  entry? inside Memory Lane? a weekly review?), and how is the day
  chosen (spaced — days/weeks old — or recent)?
- (b) Entry format for recall: what about how the entry is written
  makes the day more memorable later? Candidates: a "what do you
  want to remember about today?" prompt; writing before seeing the
  photos; a one-line summary in your own words before the AI polish.
- Science to verify in the exploration (starting hypotheses, not
  settled design): retrieval practice / testing effect (recalling
  beats re-reading — Roediger & Karpicke); spacing effect (recall
  strengthens when spaced over days/weeks — Ebbinghaus; Memory Lane
  already resurfaces deterministically, a quiz is the active
  version); generation effect (your own words stick better than
  readymade text — Slamecka & Graf); levels of processing /
  elaboration (connecting the day to what you know — Craik &
  Lockhart); cued-recall order (recall first, then check the photo —
  photo first turns it into recognition, which is weaker); and the
  photo-taking impairment effect (offloading to the camera can weaken
  memory for the moment — Henkel; directly relevant, since the app
  auto-attaches photos).
- The live tension to resolve: if the AI rewrites your words, the
  generation effect suggests you remember less. The exploration
  should test whether a "your words first, polish second" order
  preserves the memory benefit, and whether the polish should stay
  visibly separate from what you actually wrote.

## Pre-field-test fix (done in the taste pass, 2026-11-23)

### 9. Keyboard covering Polish + Save — DONE
While editing, the keyboard could cover the Polish + Save buttons.
Fixed with interactive keyboard dismissal plus a Done key above the
keyboard (TodayView, taste-pass branch).

## Deliberately NOT on this list

- Streaks / coaching / guilt mechanics. The perfect-day program is
  paused by Steen's choice and the journal is not a habit app.
- Cloud sync / iCloud / widgets that need paid entitlements — the $0,
  local, no-$99-Developer-Program constraints still stand.
