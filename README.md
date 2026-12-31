# Inkwell Almanac

A calm daily puzzle page, designed first for e-ink readers such as the Boox
Palma and playable on any Android phone. It has no ads, no countdowns and no
streaks to lose.

| Splash page | Front page | Crossword | Nonogram |
| --- | --- | --- | --- |
| ![Splash page](docs/screens/eink-splash.png) | ![Front page](docs/screens/eink-front.png) | ![Crossword](docs/screens/eink-crossword.png) | ![Nonogram](docs/screens/eink-nonogram.png) |

| Word ladder | Word search (Mobile mode) | Unlocked sketch |
| --- | --- | --- |
| ![Word ladder](docs/screens/eink-ladder.png) | ![Word search](docs/screens/mobile-search.png) | ![Sketch](docs/screens/sketch.png) |

## What it does

Each day has one page with four small puzzles. Solve all four and a line
drawing is inked into your almanac.

| Game | Size | How to play |
| --- | --- | --- |
| Mini crossword | 5×5, a different grid shape each day | Tap a square and type. Tap it again to switch direction. |
| Nonogram | 6×6 | Choose Fill or Mark empty, then tap squares. |
| Word ladder | Four-letter words | Change one letter at a time to reach the goal word. |
| Word search | 9×9, seven words | Tap a word's first letter, then its last. |

There are two display modes, chosen in Settings:

- **E-ink:** no motion, sound or vibration. The default on Boox, Bigme, Meebook
  and Dasung devices.
- **Mobile:** colour, animation, sound and vibration. The default elsewhere.

## Status

Milestone 1, version 0.1.0. The app is fully offline and has seven days of
puzzles, which then repeat.

Known gaps:

- Not yet tried on a real Boox Palma.
- Full screen refresh on Boox is a stub, so some ghosting is likely.
- The crossword clues need a read by a person.
- The app icon is Flutter's default, and release builds use the debug signing
  key. Both must change before publishing.
- iOS project files exist, but the iOS app has never been built.

## Run it

You need Flutter 3.50 or later and the Android SDK.

```sh
flutter pub get
flutter run
```

To build an APK for 64-bit ARM devices, including the Palma:

```sh
flutter build apk --release --target-platform android-arm64
```

The file is written to `build/app/outputs/flutter-apk/app-release.apk`.

## Test it

```sh
flutter analyze
flutter test

cd packages/puzzle_core
dart test
```

The layout tests open the app's screens at four sizes in both modes and save
pictures to `build/shots`.

## Where things are

| Path | What it holds |
| --- | --- |
| `packages/puzzle_core` | Rules and state for the four games. Pure Dart, no Flutter. |
| `packages/puzzle_core/tool/draft.dart` | Prints candidate nonograms, ladders and word searches for a person to pick from. |
| `packages/puzzle_core/tool/draft_crosswords.dart` | The same for crosswords, in seven grid shapes. |
| `assets/puzzles/week.json` | The bundled days and puzzles. |
| `assets/puzzles/words4.txt` | The 3,851 words the word ladder accepts. |
| `lib/model` | The daily page, attempts, and the look of each display mode. |
| `lib/providers.dart` | App state, using Riverpod. |
| `lib/services` | Sound, vibration and device-specific code. |
| `lib/ui` | Screens, the in-app keyboard, effects and sketches. |
| `test` | App, layout and full-week tests. |

## How it works

**Days.** Issue No. 1 is 27 November 2026. The page for a date is found by
counting days from then, so everyone gets the same puzzles. A new page starts at
local midnight.

**Progress.** Each play is saved on the device with `shared_preferences`, in a
shape close to the planned `attempts` table: time, mistakes, checks and status.
Unfinished puzzles from an earlier day are marked abandoned.

**Puzzles.** Each entry in `week.json` matches a row of the planned `puzzles`
table, so the content can move to a server later. The `data` field depends on
the game:

| `game_type` | `data` fields |
| --- | --- |
| `crossword` | `grid` (`#` is a blocked square), `clues.across`, `clues.down` |
| `nonogram` | `picture` (rows of 0 and 1), `subject`, `hint` |
| `word_ladder` | `start`, `goal`, `word_list` |
| `word_search` | `theme`, `grid`, `words` |

## Change the puzzles

1. From `packages/puzzle_core`, run `dart pub get`. Then, from the repo root,
   print some candidates:

   ```sh
   dart --packages=packages/puzzle_core/.dart_tool/package_config.json packages/puzzle_core/tool/draft.dart
   ```

   For crosswords, run `draft_crosswords.dart` from the same folder instead.

2. Edit `assets/puzzles/week.json`. Raise a puzzle's `version` when you change it.
3. Run `dart test` in `packages/puzzle_core`. It fails if a nonogram has more
   than one solution, a ladder's par isn't the shortest route, a hidden word
   appears more than once, or two crosswords share a grid shape.

The tests expect exactly seven days, each with its own sketch. To add more days,
add sketches in `lib/ui/sketches.dart` and update that check.

## Rules worth keeping

- **Puzzle screens never ask which display mode is on.** They read colours and
  motion from `Look` and send events to `JuiceService`.
- **Nothing moves in E-ink mode.** Use `Effect` for motion. It does nothing when
  animations are off, and a test checks this.
- **No page scrolls.** Scrolling smears on e-ink, so `PageFrame` scales the
  layout to the screen instead.
- **Boox-specific code goes in `DeviceAdapter` only.** Every other device gets a
  plain fallback.

## What's next

1. Test on the Palma: tap sizes, refresh and ghosting.
2. Add real full refresh through the Onyx SDK, and volume buttons for clues.
3. Add larger grids with a paged view.
4. Build the Rails backend: accounts, dailies, packs, purchases and sync.

## Word list

`words4.txt` holds the four-letter words of the ENABLE list, which its authors
released into the public domain, plus JUNE. 53 offensive words were removed by
hand. If you add or remove words, run `dart test` in `packages/puzzle_core`: a
ladder's par may change.

## Fonts

Manufacturing Consent and Old Standard TT are used under the SIL Open Font License.
The licence texts are in `assets/fonts`.
