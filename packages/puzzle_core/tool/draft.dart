// Drafting aid for new puzzles: prints candidates for a person to pick from.
// Run from the repo root: dart run packages/puzzle_core/tool/draft.dart
import 'dart:io';
import 'dart:math';

import 'package:puzzle_core/puzzle_core.dart';

void main() {
  crosswords();
  nonograms();
  ladders();
  wordSearches();
}

const five = '''
ACORN APPLE APRON ASTER AROMA AMBER ANGEL ARBOR ASHES ALDER ATLAS BACON BAGEL
BAKER BASIL BATCH BEACH BERRY BIRCH BLOOM BREAD BRICK BROOM BROTH BRUSH BUNNY
CABIN CANDY CEDAR CHAIR CHESS CHILL CIDER CLOAK CLOCK CLOUD CLOVE COCOA COUCH
CREAM CRISP CRUMB CRUST DAILY DAISY DOUGH DREAM DENSE EAGLE EARTH EMBER EVENT
FAIRY FEAST FENCE FERNS FIELD FLAME FLOUR FLUTE FROST FRUIT GLOVE GRAPE GRASS
HAVEN HAZEL HEART HERBS HERON HONEY HOUSE IVORY JELLY KETTLE KNOLL LEMON LIGHT
LILAC LINEN LODGE MAPLE MARCH MARSH MELON MERRY MOSSY MOUSE MUSIC NORTH NOVEL
OCEAN OLIVE ONION OTTER OASIS PANSY PAPER PATIO PEACH PEARL PEONY PETAL PIANO
PLANT PLATE PORCH POPPY QUIET QUILT RADIO RAISE RAVEN RHYME RIVER ROAST ROBIN
SALAD SCARF SCENT SCONE SEEDS SHADE SHAWL SHEEP SHELF SKATE SLEEP SLEET SMILE
SMOKE SNAIL SPICE SPOON STONE STORM STOVE STRAW SUGAR SWEET SYRUP TABLE TEPID
THYME TOAST TODAY TRAIN TREAT TULIP TWINE UNCLE VISIT WATER WHEAT WINDY WOODS
WOVEN YEAST TEDDY ENTER ERASE EASEL ELDER EXTRA IDEAL INNER ISSUE NIECE NIGHT
NURSE OPERA ORDER RELAX RURAL TASTE THREE TOWEL TRACE YIELD YOUNG
''';

/// 5x5 grids with four blocked squares: three across words crossing three down.
void crosswords() {
  final words = five
      .split(RegExp(r'\s+'))
      .where((w) => w.length == 5)
      .toSet()
      .toList()
    ..shuffle(Random(7));
  final used = <String>{};
  print('CROSSWORDS');
  var shown = 0;
  for (final a in words) {
    if (shown == 24) break;
    search:
    for (final b in words) {
      for (final c in words) {
        if ({a, b, c}.length < 3 || [a, b, c].any(used.contains)) continue;
        final downs = [
          for (final i in [0, 2, 4])
            words
                .where((w) =>
                    w[0] == a[i] &&
                    w[2] == b[i] &&
                    w[4] == c[i] &&
                    !used.contains(w))
                .firstOrNull
        ];
        if (downs.contains(null) || {a, b, c, ...downs}.length < 6) continue;
        print('  $a $b $c / ${downs.join(' ')}');
        used.addAll([a, b, c, ...downs.cast<String>()]);
        shown++;
        break search;
      }
    }
  }
}

void nonograms() {
  const pictures = {
    'teacup (prototype)': '010100 111110 111101 111110 011100 111111',
    'house': '001100 011110 111111 110011 110011 111111',
    'mushroom': '011110 111111 111111 001100 001100 011110',
    'boat': '000100 001100 011100 111100 111111 011110',
    'cat': '100001 111111 101101 111111 011110 111111',
    'key': '011100 010100 011100 001000 001100 001100',
    'candle': '001000 001000 011100 011100 011100 111111',
    'umbrella': '001100 011110 111111 001000 001010 001110',
    'bird': '011000 111000 011111 011110 001100 001000',
    'leaf': '000111 011111 011110 111110 011100 100000',
    'heart': '010010 111111 111111 111111 011110 001100',
    'tree': '001100 011110 111111 011110 001100 001100',
    'fish': '011001 111111 111110 111111 011001 000000',
    'watering can': '000110 100101 011111 001111 001111 001111',
    'snowman': '001100 001100 011110 111111 111111 011110',
    'bell': '001100 011110 011110 011110 111111 001100',
    'lantern': '001100 111111 100001 101101 101101 111111',
    'pear': '000100 001100 001100 011110 111111 011110',
  };
  print('NONOGRAMS (fair = exactly 1 solution)');
  pictures.forEach((name, rows) {
    final p = NonogramPuzzle.fromData(
        {'picture': rows.split(' '), 'subject': name, 'hint': ''});
    print('  ${p.countSolutions(limit: 9)}  $name');
  });
}

void ladders() {
  final words = File('assets/puzzles/words4.txt')
      .readAsStringSync()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toSet();
  print('LADDERS (${words.length} words)');
  const pairs =
      'COLD-WARM LAMP-FIRE MILK-CAKE WOOL-COAT LEAF-TREE SEED-TREE SEED-ROSE '
      'RAIN-SNOW DUSK-DAWN BOOK-TALE MOON-STAR NEST-BIRD CORN-CAKE WARM-SOUP '
      'WOOD-FIRE FISH-POND HARE-TOAD WIND-SAIL SOUP-BOWL HIVE-BEES LAKE-POND '
      'WALK-HOME PEAR-PLUM SLOW-STEW HAND-FOOT YARN-SOCK KNIT-SOCK MIST-RAIN '
      'BIRD-SONG WORK-REST DARK-GLOW ROAD-HOME WARM-BATH LOAF-CAKE';
  for (final pair in pairs.split(' ')) {
    final [a, b] = pair.split('-');
    final path = shortestLadder(words, a, b);
    print('  ${path == null ? '-' : path.length - 1}  ${path?.join(' ')}'
        '${path == null ? pair : ''}');
  }
}

void wordSearches() {
  const themes = {
    'the garden shed': 'TROWEL SPADE GLOVES SEEDS TWINE BUCKET RAKE',
    'a walk in the woods': 'ACORN MUSHROOM FERN SQUIRREL BIRCH TRAIL MOSS',
    'the reading nook': 'BLANKET NOVEL PILLOW LAMP CHAIR LIBRARY PAGE',
    'the bakery window': 'CROISSANT BAGEL MUFFIN ECLAIR TART BREAD PIE',
    'by the seaside': 'SEAGULL HARBOR SHELL ANCHOR PEBBLE TIDE BOAT',
    'a rainy afternoon': 'UMBRELLA PUDDLE THUNDER BOOTS CLOUD DRIZZLE SOUP',
  };
  print('WORD SEARCHES');
  var seed = 11;
  themes.forEach((theme, list) {
    final words = list.split(' ');
    List<String>? grid;
    while (grid == null) {
      grid = wordSearchGrid(words, 9, Random(seed++));
    }
    print('  $theme: $list');
    for (final row in grid) {
      print('    "$row",');
    }
  });
}

/// Places [words] across, down or diagonally, never backwards. Returns null if
/// they do not fit or a word can be read twice.
List<String>? wordSearchGrid(List<String> words, int n, Random random) {
  final grid = List.generate(n, (_) => List<String?>.filled(n, null));
  const steps = [(0, 1), (1, 0), (1, 1), (-1, 1)];
  final order = [...words]..sort((a, b) => b.length - a.length);
  for (final word in order) {
    var placed = false;
    for (var attempt = 0; attempt < 200 && !placed; attempt++) {
      final (dr, dc) = steps[random.nextInt(steps.length)];
      final r = random.nextInt(n), c = random.nextInt(n);
      final endR = r + dr * (word.length - 1),
          endC = c + dc * (word.length - 1);
      if (endR < 0 || endR >= n || endC >= n) continue;
      final fits = Iterable<int>.generate(word.length).every((i) {
        final there = grid[r + dr * i][c + dc * i];
        return there == null || there == word[i];
      });
      if (!fits) continue;
      for (var i = 0; i < word.length; i++) {
        grid[r + dr * i][c + dc * i] = word[i];
      }
      placed = true;
    }
    if (!placed) return null;
  }
  // No vowels in the filler, so it cannot spell anything by accident.
  const filler = 'BCDFGHJKLMNPQRSTVWXYZ';
  final rows = [
    for (final row in grid)
      row.map((ch) => ch ?? filler[random.nextInt(filler.length)]).join()
  ];
  final puzzle = WordSearchPuzzle(theme: '', grid: rows, words: words);
  return words.every((w) => puzzle.occurrences(w) == 1) ? rows : null;
}
