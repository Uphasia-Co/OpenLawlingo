# OpenLawlingo

**ลอว์ลิง** helps Thai law students learn the statutes they are examined on, a few minutes a day, as a game: short lessons, a section-card deck, daily goals, a monkey mascot to dress up, and a ranking. It started as team Lawlingo's entry at Hack on the Rock 2026 (CMU STeP), where it won 3rd place.

This repository is the app's source code, published under a **fair source** licence (see below). The question bank, the tuned AI prompts and the backend are not included.

## Layout

| Path | What it is |
|---|---|
| `apps/mobile/` | The Flutter app (iOS first; Android and web build from the same code). |
| `apps/web/` | Notes on the web build of the same app. |
| `docs/ARCHITECTURE.md` | How the app works: content, game engine, AI routing, data. |

## How it works, in one paragraph

The app loads a pack of statute cards (section number, principle, key phrase, fill-in line) from a content API and caches it, with a bundled snapshot as fallback. A Dart game engine turns the pack into lessons of 9 mixed questions (match, order, meaning, section, fill-in, typed recall). Typed answers are graded by AI in three tiers: an on-device model first (free, works offline), then a cloud model through a server function (cached and capped per user), then plain rules. Progress, streaks, ranks and the leaderboard sync to Supabase. Details: `docs/ARCHITECTURE.md`.

## Build and run

Requires Flutter (stable) and, for iOS, Xcode.

```sh
cd apps/mobile
flutter pub get
flutter test
flutter run -d chrome \
  --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=... \
  --dart-define=LAW_BASE=...
```

Without the Supabase settings the app runs in guest mode (progress on the device only). Without `LAW_BASE` it uses the small sample pack in `apps/mobile/assets/content/`. See `.env.example` for every setting.

## What is in this public copy

- **Included:** the app's code, UI, game engine, AI routing, tests that don't need private content, fonts, icons and sounds.
- **Replaced by stubs:** the question bank (`assets/content/lawlingo_snapshot.json` is a 4-section sample from public law text), the hand-checked teaching notes (`lib/game/card_notes.dart`) and the AI prompts (`lib/services/ai/prompts.dart`).
- **Not included:** the backend (database schema, server functions, cloud AI prompts), build pipelines, pitch material.

## Licence

[Functional Source License 1.1, ALv2 Future License](LICENSE.md) (FSL-1.1-ALv2). You may read, run, modify and share the code for any purpose **except a competing commercial product or service**. Two years after each release, that release's code becomes available under the Apache License 2.0. Third-party parts keep their own licences: see [CREDITS.md](CREDITS.md).

Statute text is the Thai Civil and Commercial Code (source: Office of the Council of State, krisdika.go.th). It is study material, not legal advice.
