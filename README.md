# Dhaila Mar

A traditional 4-player Nepali team card game built with Flutter.

Four players, two teams, thirteen tricks, and one objective: capture the four
10 cards. Teammates sit opposite each other; opponents sit to the left and
right.

## Project status

| Phase | Scope | Status |
| --- | --- | --- |
| 1 | Project foundation, theme, navigation | Complete |
| 2 | Rules engine, deck, dealing, scoring, tests | Complete |
| 3 | Full UI: table, deal/Hukkum flow, results, profile, Quick Play | Complete |
| 4 | AI card-counting and strategy | Complete |
| 5 | Firebase multiplayer | Not started |
| 6 | Final polish, Android/iOS builds | Not started |

Quick Play is now playable locally: you sit at A1 with three strategic table
bots. Private rooms remain gated until the Firebase phase.

## Requirements

- Flutter 3.50.1 (stable) or newer
- Dart 3.14.0 or newer
- Android SDK for Android builds
- macOS + Xcode for iOS builds

This SDK's Material library is `package:material_ui/material_ui.dart`; the old
`package:flutter/material.dart` entry point is deprecated. All UI imports use
`material_ui`.

## Run

```sh
flutter pub get
flutter run
```

## Verify

```sh
flutter analyze
flutter test
```

## Rules implemented

The engine is pure Dart and lives in `lib/features/game/domain/`. Rules that
the original specification left open were confirmed with the project owner:

- Seats are `A1 -> B1 -> A2 -> B2`; teammates are opposite.
- Aces are high during play and low only for the initial dealer draw.
- The recipient (the seat after the dealer) receives the first five cards. They
  may keep the first three and name any suit as Hukkum, or decline; the next two
  cards then decide Hukkum by higher rank. Equal ranks let the recipient choose
  between the two revealed suits.
- Hukkum is fixed for one 13-trick deal and re-declared for the next deal.
- The recipient leads the first trick; the winner of each trick leads the next.
- Follow the led suit if possible. Highest trump wins; otherwise the highest led
  suit wins. Off-suit, off-trump cards cannot win.
- The game ends as soon as the fourth ten is captured when the split is 4-0 or
  3-1. A 2-2 split plays all 13 tricks and compares captured cards; a 26-26 card
  tie is broken by tricks won.
- 4-0 and 3-1 winners earn crowns. Only the 0-4 losing team gets Kot Khanu.
- The first dealer is drawn once per session. After that: a normal loss repeats
  the dealer, a 0-4 loss sends the deal to the dealer's teammate, and a win sends
  it to the next opponent in turn order.
- The dealer draw is a separate lottery; the game is then dealt from a fresh
  shuffled deck.

## Phase 3 notes

- Quick Play puts the local player at `A1` with bots at `B1`, `A2`, and `B2`.
- The table UI shows the felt, fixed seats, live trick, score strip, hand fan,
  Hukkum decision flow, and a round result screen.
- Local profile stats (games, wins, crowns, Kot Khanu) persist on device via
  `shared_preferences`.
- The table uses large seat avatars with partial hidden-card fans, a bright
  animated centre trick, captured-10 tokens in the score strip, named Hukkum
  suits, and tap/swipe-to-play hand cards with a deliberate upward throw.

## Phase 4 notes

- Bots receive a `BotView` snapshot containing only their own hand, the fixed
  Hukkum suit, the live trick, completed tricks, and public card/trick totals.
  They do not read other players' hands.
- The strategic policy counts unseen cards and infers void suits from off-suit
  discards, because following the led suit is mandatory.
- Play decisions prioritize capturing tens, avoid overtaking a winning partner,
  preserve trumps, and estimate whether remaining opponents can beat the current
  winner before committing a high card.
- Bot Hukkum decisions can decline a weak first-three offer and resolve a
  revealed-card rank tie in one controller call.

## Dependencies

- `flutter_riverpod` — state management and dependency injection
- `go_router` — navigation
- `shared_preferences` — local profile/settings persistence
- `material_ui` — Material Design widgets for Flutter 3.47+

Firebase packages are deliberately not installed yet. The local game will be
completed first; Firebase configuration and Cloud Functions are added in
Phase 5.

## Source layout

```text
lib/
  app.dart                     App widget and router wiring
  main.dart                    Entry point, orientation, system UI
  core/
    router/                    GoRouter setup and route names
    theme/                     Colours, spacing, typography, component themes
  features/
    game/
      domain/                  Pure-Dart rules engine and models
      presentation/            Game controller, strategic bots, table UI
    menu/                      Main menu
    profile/                   Local profile model, store, controller, screen
    splash/                    Splash screen
  shared/
    widgets/                   Reusable brand and background widgets
test/
  features/game/               Engine, controller, bot, table, result tests
  features/profile/            Profile store and screen tests
  widget_test.dart             App navigation tests
```

Private rooms/Firebase and release polish are planned for the next phases using
the same feature-first structure.
