import 'package:flutter/material.dart';

/// A flat, ruled button in the official-document style: a face colour, a thin
/// edge in [shade], and a slight darkening while pressed. [depth] is kept for
/// older call sites and no longer draws a raised edge.
class Pressable extends StatefulWidget {
  final Widget child;
  final Color color;
  final Color shade;
  final double depth;
  final double borderWidth;
  final BorderRadius radius;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final EdgeInsets padding;
  final double? width;
  final double? height;

  const Pressable({
    super.key,
    required this.child,
    required this.color,
    required this.shade,
    this.depth = 0,
    this.borderWidth = 1,
    this.radius = const BorderRadius.all(Radius.circular(6)),
    this.onTap,
    this.semanticLabel,
    this.padding = EdgeInsets.zero,
    this.width,
    this.height,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final face = _down ? Color.lerp(widget.color, widget.shade, 0.25)! : widget.color;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          height: widget.height,
          width: widget.width,
          padding: widget.padding,
          decoration: BoxDecoration(
            color: face,
            borderRadius: widget.radius,
            border: widget.borderWidth > 0 ? Border.all(color: widget.shade, width: widget.borderWidth) : null,
          ),
          alignment: Alignment.center,
          child: widget.child,
        ),
      ),
    );
  }
}
