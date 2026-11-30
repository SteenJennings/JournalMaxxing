# Dayline Ideas Log

Parked product ideas from Steen — not prioritized, not started, just
tracked so nothing gets lost. When one gets picked up, it moves to
`BACKLOG.md` with a priority and a spec. Newest first.

## Eventually — Accounts, server, cloud storage (Steen, 2026-11-30)

The local-first setup is great for now, but eventually the app will
need login, a server, and cloud storage (e.g. Supabase) — for backup,
sync across devices, and anything that needs a server-side view of the
journal. Not now; tracked here for later. The local store stays the
source of truth on the phone; the server is a later layer, not a
replacement for the on-device models (polish, transcription, and photo
analysis stay on-device).

## 2026-11-30 — Scrapbook customization + day media (Steen, voice)

- **Voice-derived photo captions ("Dinner at Duke's" footer).** A line
  at the bottom of the entry tied to a photo — e.g. the entry ends with
  a photo and the caption "Dinner at Duke's restaurant" under it, so a
  specific moment gets its own photo + line instead of being buried in
  the paragraph. The caption is translated from voice and assigned to
  the photo in formatting: the AI lifts the line out of the spoken
  entry and attaches it to the photo. Parked as a later fix.
- **Manual scrapbook editing.** Add a photo manually to a scrapbook
  section, resize it, add a sub-caption that isn't necessarily tied to
  the exact text under it.
- **Text-only posts.** A day with no photos is fine — no forced media.
- **Entry formatting.** Bullet points, emojis, character in the text
  instead of one giant wall-of-text paragraph. The polished text should
  be shapable, not just a 10-sentence block.
- **Day media surface.** Start with text, then photos pre-populate —
  and surface "these are the photos and videos from the day" so you can
  scan what happened and not forget anything. The app may pre-select
  its suggested photos, but you can change them.
- **Quick post-save photo add.** After the post goes out, a fast way to
  go back in and grab a photo into it — one tap, not a re-do.

## 2026-11-30 — WhisperKit transcription test + swap

Apple's speech-to-text as Steen knows it from iMessage is terrible,
and that's the weak link — Foundation Models polish is only as good as
the transcript. Note the app uses the iOS 26 Speech framework, a
different path from iMessage dictation, but the test decides. On-device
test: dictate real entries and judge whether the transcript is clean
enough. If not, swap in WhisperKit (open-source on-device voice model).
Not a priority until on-device testing works; definitely a thing after.

## 2026-11-30 — Week-fallback photo pool

Today the ranking pool is the day's photos only — a day with no photos
gets no photos. Widen the search: if the day has no photos, pull from
the week. Steen trusts Apple's Vision/search here; the change is the
query window, not the model.

## 2026-11-29 — Trends word cloud

Steen's Trends feedback: top tags as a word cloud where bigger = more
frequent, as an alternative to the pills. Pills shipped (20800c8); the
word cloud is still open.

## 2026-11-29 — Two more sample photos

The seed cycles 4 bundled photos (dog, brunch, sunset, mountain). The
coffee/notebook and trail images were planned but never generated
(4-calls-per-request image limit). Generate them in a later request and
extend the seed's photo set.
