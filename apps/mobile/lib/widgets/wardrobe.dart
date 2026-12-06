import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../game/outfits.dart';
import '../providers/app_provider.dart';
import 'monkey.dart';
import 'pressable.dart';

/// ลอว์ลิง's wardrobe: buy outfits with bananas, tap one you own to put it on.
Future<void> showWardrobe(BuildContext context) => showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => Consumer<AppProvider>(
        builder: (ctx, app, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Expanded(
                  child: Text('ตู้เสื้อผ้าลอว์ลิง', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Brand.ink)),
                ),
                const BananaIcon(size: 22),
                const SizedBox(width: 4),
                Text('${app.coins} กล้วย', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 4),
              const Text('เก็บกล้วยจากบทเรียนและภารกิจ แล้วแต่งตัวให้ลอว์ลิง', style: TextStyle(color: Brand.muted)),
              const SizedBox(height: 12),
              Flexible(
                child: GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.78,
                  children: [for (final o in kOutfits) _OutfitTile(outfit: o)],
                ),
              ),
            ]),
          ),
        ),
      ),
    );

class _OutfitTile extends StatelessWidget {
  final Outfit outfit;
  const _OutfitTile({required this.outfit});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final owned = app.outfits.contains(outfit.id);
    final wearing = app.outfit == outfit.id;
    final affordable = app.coins >= outfit.price;
    Widget action;
    if (wearing) {
      action = const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.check_rounded, size: 18, color: Brand.green),
        SizedBox(width: 4),
        Text('ใส่อยู่', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.green)),
      ]);
    } else if (owned) {
      action = Pressable(
        key: Key('wear-${outfit.id}'),
        color: Colors.white,
        shade: Brand.ink,
        borderWidth: 1.2,
        height: 38,
        onTap: () => app.wearOutfit(outfit.id),
        semanticLabel: 'ใส่${outfit.name}',
        child: const Text('ใส่ชุดนี้', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.ink)),
      );
    } else {
      action = Pressable(
        key: Key('buy-${outfit.id}'),
        color: affordable ? Brand.ink : Brand.disabled,
        shade: affordable ? Brand.ink : Brand.disabled,
        height: 38,
        onTap: affordable
            ? () async {
                final ok = await app.buyOutfit(outfit.id);
                if (ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ลอว์ลิงใส่${outfit.name}แล้ว · ${outfit.line}')));
                }
              }
            : null,
        semanticLabel: 'ซื้อ${outfit.name} ${outfit.price} กล้วย',
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const BananaIcon(size: 16),
          const SizedBox(width: 4),
          Text('${outfit.price} กล้วย',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: affordable ? Colors.white : Brand.disabledText)),
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: wearing ? Brand.pearl : Colors.white,
        borderRadius: BorderRadius.circular(Brand.radius),
        border: Border.all(color: wearing ? Brand.ink : Brand.line, width: wearing ? 1.6 : 1),
      ),
      child: Column(children: [
        Expanded(child: LawlingMonkey(outfit: outfit.id, size: 110)),
        Text(outfit.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.ink)),
        const SizedBox(height: 6),
        action,
      ]),
    );
  }
}
