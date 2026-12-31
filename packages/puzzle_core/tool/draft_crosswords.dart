// Drafting aid: fills 5x5 crossword patterns from a word list and prints
// candidates for a person to pick from and write clues for.
// Run from the repo root, like draft.dart (see README.md).
import 'dart:io';
import 'dart:math';

const patterns = {
  'lattice': ['.....', '.#.#.', '.....', '.#.#.', '.....'],
  'diagonal': ['....#', '.#.#.', '.....', '.#.#.', '#....'],
  'ring': ['#...#', '.#.#.', '.....', '.#.#.', '#...#'],
  'comb': ['.#.#.', '.....', '.#.#.', '.....', '.#.#.'],
  'clipped': ['#....', '.....', '.....', '.....', '....#'],
  'steps': ['...##', '....#', '.....', '#....', '##...'],
  'slant': ['##...', '#....', '.....', '....#', '...##'],
};

const threes = '''
ACE AGE AIR ALE ANT APE ARC ARM ART ASH ATE AWE BAG BAT BAY BED BEE BET BIG BIN
BIT BOW BOX BUD BUN BUS CAB CAN CAP CAR CAT COB COD COG COT COW CRY CUB CUP CUT
DAB DAY DEN DEW DIG DIM DIP DOE DOG DOT DRY DUE EAR EAT EEL EGG ELF ELM END ERA
EVE EWE EYE FAN FAR FED FEW FIG FIN FIR FIT FLY FOG FOX FUN FUR GAP GEM GET GUM
HAT HAY HEM HEN HER HIM HIP HOP HOT HUG HUM HUT ICE INK INN IVY JAM JAR JAY JET
JOB JOG JOY JUG KEY KID KIT LAP LAY LEG LET LID LIP LOG LOT LOW MAP MAT MOP MUD
MUG NAP NET NEW NIB NOD NUT OAK OAR OAT OIL OLD ONE ORE OWE OWL OWN PAD PAN PAT
PAW PEA PEG PEN PET PIE PIN PIP PIT POD POT PUP RAG RAM RAT RAW RAY RED RIB RIM
ROE ROW RUB RUG RUN RYE SAD SAP SAW SEA SEE SET SEW SHE SHY SIP SIT SKY SOW SPA
SUM SUN TAB TAG TAN TAP TAR TEA TEN TIE TIN TIP TOE TON TOP TOW TOY TUB TUG TWO
URN USE VAN VET WAG WAX WAY WEB WED WET WIG WIN WIT YAK YAM YES YET ZIP
''';

const fives = '''
ACORN APPLE APRON ASTER AROMA AMBER ANGEL ARBOR ASHES ALDER ATLAS BACON BAGEL
BAKER BASIL BATCH BEACH BERRY BIRCH BLOOM BREAD BRICK BROOM BROTH BRUSH BUNNY
CABIN CANDY CEDAR CHAIR CHESS CHILL CIDER CLOAK CLOCK CLOUD CLOVE COCOA COUCH
CREAM CRISP CRUMB CRUST DAILY DAISY DOUGH DREAM DENSE EAGLE EARTH EMBER EVENT
FAIRY FEAST FENCE FERNS FIELD FLAME FLOUR FLUTE FROST FRUIT GLOVE GRAPE GRASS
HAVEN HAZEL HEART HERBS HERON HONEY HOUSE IVORY JELLY KNOLL LEMON LIGHT LILAC
LINEN LODGE MAPLE MARCH MARSH MELON MERRY MOSSY MOUSE MUSIC NORTH NOVEL OCEAN
OLIVE ONION OTTER OASIS PANSY PAPER PATIO PEACH PEARL PEONY PETAL PIANO PLANT
PLATE PORCH POPPY QUIET QUILT RADIO RAISE RAVEN RHYME RIVER ROAST ROBIN SALAD
SCARF SCENT SCONE SEEDS SHADE SHAWL SHEEP SHELF SKATE SLEEP SLEET SMILE SMOKE
SNAIL SPICE SPOON STONE STORM STOVE STRAW SUGAR SWEET SYRUP TABLE TEPID THYME
TOAST TODAY TRAIN TREAT TULIP TWINE UNCLE VISIT WATER WHEAT WINDY WOODS WOVEN
YEAST TEDDY ENTER ERASE EASEL ELDER EXTRA IDEAL INNER ISSUE NIECE NIGHT NURSE
OPERA ORDER RELAX RURAL TASTE THREE TOWEL TRACE YIELD YOUNG ABOVE ADAPT ADORE
AGILE AGREE AISLE ALARM ALBUM ALERT ALIVE ALLOW ALONE ALOUD AMAZE AMPLE ANGLE
APART ARENA ARISE ARROW ASIDE ATTIC AWAKE AWARE BADGE BALSA BASIN BATON BEARD
BEGIN BELOW BENCH BLAZE BLEND BOARD BONUS BOOTH BRAID BRAVE BRIDE BRING BROOK
CABLE CAMEL CANAL CANOE CARGO CARVE CEASE CHALK CHARM CHASE CHEER CHEST CHIME
CLEAN CLEAR CLIMB COAST COMET CORAL COVER CRANE CRATE CREEK CREPE CROWN CURVE
DANCE DATES DECOR DELAY DEPOT DINER DRIFT EAGER EARLY EATEN EIGHT ELATE ELBOW
ELITE EMPTY ENJOY EQUAL EVADE EVERY EXACT EXTOL FABLE FEVER FIBRE FINAL FLASK
FLOAT FOCUS FRAME FRESH GIANT GLASS GLOBE GRACE GRAIN GRAND GREEN GUEST GUIDE
HABIT HAPPY HASTE HEDGE HELLO HINGE HOBBY HORSE HOTEL IDEAS IMAGE IRATE IRONS
JEWEL JUICE KNEAD LABEL LAPEL LARGE LATER LATTE LAYER LEARN LEASE LEAVE LEVEL
LILTS LIVER LOCAL LUNAR LUNCH MAGIC MANOR MEDAL MERIT METAL METER MINER MINOR
MODEL MOTEL MOTOR NAVAL NEVER NOBLE NOTED OATEN OFTEN OPENS ORBIT OTHER OUTER
OVENS PANEL PARTY PASTA PASTE PAUSE PEDAL PERCH PHONE PILOT PLAID PLAIN PLANE
PLAZA PLEAT POINT PRESS PRIDE PRIZE PROSE PUREE RAPID REACH READY REINS RELAY
RENEW RESIN RIDER RINSE RIPEN ROUND ROUTE ROYAL SALSA SALTY SATIN SAUCE SAVED
SCALE SCENE SEVEN SHARE SHINE SHIRE SHORE SHEAR SIREN SLATE SLICE SLIDE SLOPE
SNACK SOLAR SOLID SONAR SOUTH SPARE SPARK SPEAR SPELL SPIRE SPREE STAGE STAIR
STALE STAND STARE START STEAL STEAM STEEL STEEP STERN STILL STOLE STOOL STORE
STORY STRAP SWEEP SWING TALES TALON TAPER TEASE TENOR TENSE TENTS THEME THERE
THESE THORN TIDAL TIGER TILES TIMER TITLE TOKEN TONIC TOPAZ TOTAL TOUCH TRADE
TRAIL TRIBE TRUST TUNIC TWEED ULTRA UNITE UPPER UPSET USUAL UTTER VALET VALUE
VAPOR VERSE VIDEO VIOLA VISTA VOICE WAGON WAIST WALTZ WEAVE WHALE WHITE WHOLE
WIDER WOMEN WORLD WRITE YODEL ZEBRA ADDED AIDED ARTSY ASSET CADET CARED CATER
DARED DATED DELTA EATER EDGES EERIE ERROR ESSAY ETHER FATED GATES HATER LADEN
LASER LATHE MATED OASES PALER PARED RATED RATIO REEDS RESET ROSES SENSE SPADE
SPEED STEAD STEER TAMED TESTS TEETH TREES TREND
''';

void main() {
  final list = [
    ...threes.split(RegExp(r'\s+')),
    ...fives.split(RegExp(r'\s+')),
    ...File('assets/puzzles/words4.txt')
        .readAsStringSync()
        .split(RegExp(r'\s+')),
  ].where((w) => w.isNotEmpty).toSet().toList();
  patterns.forEach((name, rows) {
    print('$name  ${rows.join(' ')}');
    final seen = <String>{};
    final clock = Stopwatch()..start();
    for (var seed = 1;
        seen.length < 7 && clock.elapsedMilliseconds < 5000;
        seed++) {
      final filled = fill(rows, [...list]..shuffle(Random(seed)));
      if (filled != null && seen.add(filled)) print('  $filled');
    }
  });
}

/// Fills [rows] with distinct words, or gives up after a fixed effort.
String? fill(List<String> rows, List<String> words) {
  final slots = <List<int>>[];
  void scan(int Function(int, int) at) {
    for (var i = 0; i < 5; i++) {
      var run = <int>[];
      for (var j = 0; j <= 5; j++) {
        if (j < 5 && rows[at(i, j) ~/ 5][at(i, j) % 5] == '.') {
          run.add(at(i, j));
        } else {
          if (run.length > 1) slots.add(run);
          run = [];
        }
      }
    }
  }

  scan((i, j) => i * 5 + j);
  scan((i, j) => j * 5 + i);
  final board = List<String?>.filled(25, null);
  final used = <String>{};
  var effort = 0;

  List<String> options(List<int> slot) => [
        for (final w in words)
          if (w.length == slot.length &&
              !used.contains(w) &&
              Iterable<int>.generate(w.length).every(
                  (i) => board[slot[i]] == null || board[slot[i]] == w[i]))
            w
      ];

  bool place(List<List<int>> left) {
    if (left.isEmpty) return true;
    if (++effort > 400) return false;
    // Fill the most constrained slot first.
    List<int>? best;
    List<String>? choices;
    for (final slot in left) {
      final o = options(slot);
      if (o.isEmpty) return false;
      if (choices == null || o.length < choices.length) {
        best = slot;
        choices = o;
      }
    }
    final rest = left.where((s) => s != best).toList();
    for (final w in choices!) {
      final before = [for (final i in best!) board[i]];
      for (var i = 0; i < w.length; i++) {
        board[best[i]] = w[i];
      }
      used.add(w);
      if (place(rest)) return true;
      used.remove(w);
      for (var i = 0; i < w.length; i++) {
        board[best[i]] = before[i];
      }
    }
    return false;
  }

  if (!place(slots)) return null;
  return [
    for (var r = 0; r < 5; r++)
      [for (var c = 0; c < 5; c++) board[r * 5 + c] ?? '#'].join()
  ].join(' ');
}
