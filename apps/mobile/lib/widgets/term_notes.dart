import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../game/card_notes.dart';

/// "Terms to tell apart": each term, what it means, and the section it comes from.
/// Static, hand-checked text, so it is labelled as coming from the statute, not from AI.
class TermNotes extends StatelessWidget {
  final List<TermNote> terms;
  final String? answer;
  final String title;
  const TermNotes({super.key, required this.terms, this.answer, this.title = 'คำอธิบายตัวเลือก'});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title),
        const SizedBox(height: 4),
        for (final t in terms)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 92,
                child: Text(t.term,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.term == answer ? Brand.green : Brand.ink)),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    if (t.term == answer) const TextSpan(text: '✓ คำตอบ · ', style: TextStyle(color: Brand.green, fontWeight: FontWeight.w700)),
                    TextSpan(text: t.meaning),
                    TextSpan(text: '  ${t.ref}', style: const TextStyle(color: Brand.brass, fontWeight: FontWeight.w700)),
                  ]),
                  style: const TextStyle(fontSize: 14, color: Brand.text, height: 1.45),
                ),
              ),
            ]),
          ),
        const SizedBox(height: 6),
        const Text('จากตัวบท ป.พ.พ. ไม่ได้มาจาก AI', style: TextStyle(fontSize: 12, color: Brand.muted)),
      ],
    );
  }
}
