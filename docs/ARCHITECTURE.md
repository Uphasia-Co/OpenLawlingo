# How ลอว์ลิง works

```
Phone (Flutter, apps/mobile)
 ├─ ContentRepo ── GET {LAW_BASE}/api/lawlingo   question pack, cached; bundled snapshot as fallback
 │              └─ GET {LAW_BASE}/api/section    live statute text for the card backs and "อ่านตัวบท"
 ├─ Game engine (lib/game) ── lessons of 9 questions, hearts, XP, ranks, quests, bananas
 ├─ Coach (lib/services/coach.dart) ── spaced repetition: picks today's review from mistakes
 ├─ AiRouter (lib/services/ai) ── grade typed recall · explain a section · make a fill-in card
 │     1. on-device model (flutter_gemma), free and offline
 │     2. cloud model via a Supabase Edge Function: cached per section, capped per user per day
 │     3. RuleGrader: Thai-normalised fuzzy matching, always available
 ├─ Nudges (lib/services/nudges.dart) ── local notifications: come-back messages, daily section card
 └─ Supabase ── email sign-in, progress, attempts, leaderboard RPC
```

## Content
`lib/models/content.dart` defines the pack: units → cards (`k` section number, `core` principle, `key` phrase, `trap`, `blank`/`blankAns`) plus ordering questions. `lib/game/card_notes.dart` can override fill-in options and add term notes per section (empty in this public copy). `lib/game/paragraphs.dart` restores paragraph breaks in statute text.

## Questions
`lib/game/questions.dart` builds each lesson from the pack: match, order, meaning, section number, fill-in (`blank`), typed recall. Wrong options come from other cards. XP per correct answer is `10 + min(combo, 5) × 2`.

## AI, and what it may not do
Every AI result shows a badge (on device · cloud · cached · rule), so users can see where it came from. A generated fill-in card must hide an **exact substring** of the real statute text (`RuleGrader.clozeOk`), so the model chooses what to hide but can never invent law. A model's "correct" verdict is downgraded when the answer shares nothing with the key phrase (`AiRouter.guard`).

## Data
- Guest mode keeps everything on the device.
- Signed in, `progress` (one row per user: XP, streak, per-section stats) and `attempts` (section, mode, correct, grader; not the typed text) sync to Supabase with row-level security.
- Accounts can be deleted in the app (Profile › ลบบัญชี).

## Not in this repository
The backend (schema, server functions, cloud prompts), the full question bank and teaching notes, build and release pipelines.
