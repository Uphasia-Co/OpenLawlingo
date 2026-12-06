import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../game/card_notes.dart';
import '../game/paragraphs.dart';
import '../models/content.dart';
import '../providers/app_provider.dart';
import '../services/ai/ai_router.dart';
import '../widgets/term_notes.dart';

/// Real statute text (law.uphasia.com/api/section, source krisdika) plus an
/// AI explanation. Opened from the answer panel.
Future<void> showStatuteSheet(BuildContext context, String section, {LawCard? card}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => _StatuteBody(section: section, card: card, scroll: scroll),
    ),
  );
}

class _StatuteBody extends StatefulWidget {
  final String section;
  final LawCard? card;
  final ScrollController scroll;
  const _StatuteBody({required this.section, required this.card, required this.scroll});

  @override
  State<_StatuteBody> createState() => _StatuteBodyState();
}

class _StatuteBodyState extends State<_StatuteBody> {
  Statute? _st;
  bool _loading = true;
  ExplainResult? _ex;
  bool _explaining = false;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppProvider>();
    app.statutes.get(app.pack?.law ?? 'ccc', widget.section).then((s) {
      if (mounted) {
        setState(() {
          _st = s;
          _loading = false;
        });
      }
    });
  }

  Future<void> _explain() async {
    final card = widget.card ?? context.read<AppProvider>().pack?.card(widget.section);
    if (card == null) return;
    setState(() => _explaining = true);
    final r = await context.read<AppProvider>().ai.explain(card, statute: _st?.text);
    if (mounted) {
      setState(() {
        _ex = r;
        _explaining = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: widget.scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text('ป.พ.พ. มาตรา ${widget.section}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Brand.ink)),
        const SizedBox(height: 12),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_st == null)
          const Text('เปิดตัวบทไม่ได้ตอนนี้ (ออฟไลน์ หรืออยู่นอกประเทศไทย)', style: TextStyle(color: Brand.muted))
        else ...[
          SelectableText(arabic(layoutStatute(widget.section, _st!.text)), key: const Key('statute-text'), style: const TextStyle(fontSize: 17, height: 1.6)),
          const SizedBox(height: 6),
          Text('ที่มา: ${_st!.source} ผ่าน law.uphasia.com', style: const TextStyle(fontSize: 13, color: Brand.muted)),
        ],
        if ((kCardNotes[widget.section]?.terms ?? const []).isNotEmpty) ...[
          const Divider(height: 32),
          TermNotes(terms: kCardNotes[widget.section]!.terms, title: 'ศัพท์ที่ต้องแยกให้ออก'),
        ],
        const Divider(height: 32),
        if (_ex == null)
          OutlinedButton.icon(
            key: const Key('explain'),
            onPressed: _explaining ? null : _explain,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: Text(_explaining ? 'AI กำลังอธิบาย…' : 'ให้ AI อธิบายแบบจำง่าย'),
          )
        else ...[
          Text(_ex!.source.label, style: const TextStyle(fontSize: 13, color: Brand.muted)),
          const SizedBox(height: 4),
          Text(arabic(_ex!.text), key: const Key('explain-text'), style: const TextStyle(fontSize: 17, height: 1.5)),
          const SizedBox(height: 8),
          const Text('ข้อมูลเพื่อการเรียน ไม่ใช่คำปรึกษากฎหมาย ตรวจกับตัวบทเสมอ', style: TextStyle(fontSize: 13, color: Brand.muted)),
        ],
      ],
    );
  }
}
