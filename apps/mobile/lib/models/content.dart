import '../game/card_notes.dart';

/// Lawlingo จำมาตรา content, as served by law.uphasia.com/api/lawlingo.
/// Field names match the site's lib/lawlingo.ts so the JSON maps 1:1.
class LawCard {
  final String k; // section number, e.g. "19" or "193/30"
  final String core; // the heart of the section, shortest correct form
  final String? key; // the phrase that must be exact
  final String? trap; // the common mix-up
  final String? blank; // sentence with ___
  final String? blankAns;

  const LawCard({required this.k, required this.core, this.key, this.trap, this.blank, this.blankAns});

  factory LawCard.fromJson(Map<String, dynamic> j) => LawCard(
        k: j['k'].toString(),
        core: j['core'] as String,
        key: j['key'] as String?,
        trap: kCardNotes[j['k'].toString()]?.trap ?? j['trap'] as String?,
        blank: j['blank'] as String?,
        blankAns: j['blankAns'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'k': k,
        'core': core,
        if (key != null) 'key': key,
        if (trap != null) 'trap': trap,
        if (blank != null) 'blank': blank,
        if (blankAns != null) 'blankAns': blankAns,
      };
}

class OrderSet {
  final String k;
  final String prompt;
  final List<String> steps;
  final bool fromText; // the statute itself lists this order
  final String? note;

  const OrderSet({required this.k, required this.prompt, required this.steps, required this.fromText, this.note});

  factory OrderSet.fromJson(Map<String, dynamic> j) {
    final fix = kOrderNotes[j['k'].toString()];
    final own = fix != null && fix.prompt == j['prompt'];
    return OrderSet(
        k: j['k'].toString(),
        prompt: j['prompt'] as String,
        steps: own ? fix.steps : (j['steps'] as List).map((e) => e.toString()).toList(),
        fromText: j['fromText'] == true,
        note: own ? fix.note : j['note'] as String?,
      );
  }
}

class Unit {
  final String id;
  final String title;
  final int tone; // 1-5 units, 6 = quiz units
  final List<LawCard> cards;

  const Unit({required this.id, required this.title, required this.tone, required this.cards});

  factory Unit.fromJson(Map<String, dynamic> j) => Unit(
        id: j['id'].toString(),
        title: j['title'] as String,
        tone: (j['tone'] as num?)?.toInt() ?? 1,
        cards: (j['cards'] as List).map((e) => LawCard.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

/// One whole payload from /api/lawlingo.
class ContentPack {
  final String version;
  final String set;
  final String law; // "ccc"
  final String slug; // "civil-commercial"
  final List<Unit> units;
  final List<OrderSet> orders;
  final String source; // "live", "cache" or "bundled"

  const ContentPack({
    required this.version,
    required this.set,
    required this.law,
    required this.slug,
    required this.units,
    required this.orders,
    required this.source,
  });

  factory ContentPack.fromJson(Map<String, dynamic> j, {required String source}) => ContentPack(
        version: j['version'].toString(),
        set: (j['set'] ?? '177102').toString(),
        law: (j['law'] ?? 'ccc').toString(),
        slug: (j['slug'] ?? 'civil-commercial').toString(),
        units: (j['units'] as List).map((e) => Unit.fromJson(e as Map<String, dynamic>)).toList(),
        orders: (j['orders'] as List).map((e) => OrderSet.fromJson(e as Map<String, dynamic>)).toList(),
        source: source,
      );

  /// Every card once; the first copy wins, like ALL_CARDS on the site.
  List<LawCard> get allCards {
    final seen = <String>{};
    final out = <LawCard>[];
    for (final u in units) {
      for (final c in u.cards) {
        if (seen.add(c.k)) out.add(c);
      }
    }
    return out;
  }

  LawCard? card(String k) {
    for (final c in allCards) {
      if (c.k == k) return c;
    }
    return null;
  }
}

/// Statute text from /api/section.
class Statute {
  final String law;
  final String section;
  final String numTh;
  final String text;
  final bool repealed;
  final String source;

  const Statute({required this.law, required this.section, required this.numTh, required this.text, required this.repealed, required this.source});

  factory Statute.fromJson(Map<String, dynamic> j) => Statute(
        law: j['law'].toString(),
        section: j['section'].toString(),
        numTh: (j['num_th'] ?? '').toString(),
        text: (j['text'] ?? '').toString(),
        repealed: j['repealed'] == true,
        source: (j['source'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() =>
      {'law': law, 'section': section, 'num_th': numTh, 'text': text, 'repealed': repealed, 'source': source};
}
