# Inkwell Almanac

A calm daily puzzle page, designed first for e-ink (Boox Palma) and playable on
any phone. Each day has a mini crossword, a nonogram, a word ladder and a word
search. Solve all four and a sketch is inked into your almanac.

This is Milestone 1: fully offline, with seven days of puzzles that repeat.

## Run it

Needs Flutter 3.50 or later.

```
flutter run                                # on a connected device
flutter test                               # app tests
cd packages/puzzle_core && dart test       # puzzle rules and puzzle content
```

The layout tests write a picture of every screen to `build/shots`.

## Where things are

| Path | What it holds |
| --- | --- |
| `packages/puzzle_core` | Rules and state for the four games. Pure Dart, no Flutter. |
| `packages/puzzle_core/tool/draft.dart` | Prints candidate puzzles for a person to pick from. |
| `assets/puzzles/week.json` | The bundled puzzles, shaped like the planned `puzzles` table. |
| `assets/puzzles/words4.txt` | Words accepted by the word ladder. |
| `lib/model` | Daily page, attempts, and the look of each display mode. |
| `lib/services` | `JuiceService` (sound and vibration) and `DeviceAdapter`. |
| `lib/ui` | Screens. |

## Rules worth keeping

- **Screens never ask which display mode is on.** They read colours and motion
  from `Look` and send events to `JuiceService`.
- **Nothing moves in E-ink mode.** Use `Effect` for motion; it does nothing when
  animations are off. A test checks this.
- **No page scrolls.** `PageFrame` scales the layout to the screen instead.
- **Boox-specific code goes in `DeviceAdapter` only.** `OnyxDeviceAdapter` is a
  stub until the Onyx SDK is added, so full refreshes are requested but do not
  happen yet.
- **Every puzzle must be fair.** `bundled_puzzles_test.dart` checks for a single
  nonogram solution, true ladder pars, and one place for each hidden word.

## Fonts

UnifrakturMaguntia and Old Standard TT, under the SIL Open Font License. The
licence texts are in `assets/fonts`.
