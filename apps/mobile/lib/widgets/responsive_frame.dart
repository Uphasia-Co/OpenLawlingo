import 'package:flutter/material.dart';

/// Wraps the whole app so it stays usable on tablets and laptops.
///
/// The patient screens are designed mobile-first and size themselves from
/// `MediaQuery.size` (e.g. `width * 0.8`, `height * 0.4`). On a large viewport
/// those multipliers inflate every element and the layout overflows. To avoid
/// rewriting every screen, on large screens we render the app inside a centered
/// "phone frame" and override the MediaQuery the children see, so all of their
/// size math is computed against the frame — not the desktop window.
///
/// Behaviour by form factor:
///   * Phone (iPhone / Android, width < [_phoneBreakpoint]) -> full-bleed, unchanged.
///   * Tablet (iPad) and laptop/desktop web -> centered phone frame on a backdrop.
class ResponsiveFrame extends StatelessWidget {
  final Widget child;
  const ResponsiveFrame({super.key, required this.child});

  /// Logical width of the phone frame shown on large screens.
  static const double _frameWidth = 430;

  /// Widest the logical layout may grow on a tall tablet before it is scaled.
  static const double _maxLogicalWidth = 520;

  /// Logical phone height the screens are designed for.
  static const double _frameMaxHeight = 932;

  /// At or below this width we treat the device as a real phone and render full-bleed.
  static const double _phoneBreakpoint = 600;

  /// The logical size the screens lay out against, and the scale it is drawn at.
  ///
  /// Short windows (laptops) keep the old 430 x height phone frame at scale 1.
  /// Tall screens (iPad portrait and landscape, big monitors) keep the phone
  /// layout but draw it scaled up to the full height, so an iPad shows a
  /// full-height app rather than a small phone in the middle (App Store 4.0).
  @visibleForTesting
  static ({double width, double height, double scale}) layoutFor(Size size) {
    if (size.height <= _frameMaxHeight) {
      return (width: _frameWidth, height: size.height, scale: 1.0);
    }
    final scale = size.height / _frameMaxHeight;
    final logicalWidth = (size.width / scale).clamp(_frameWidth, _maxLogicalWidth).toDouble();
    return (width: logicalWidth, height: _frameMaxHeight, scale: scale);
  }

  /// How much of the framed layout the keyboard covers, in the frame's
  /// logical units. The frame is centred, so the keyboard first eats the
  /// empty margin below it and only then the frame itself.
  @visibleForTesting
  static double keyboardInsetFor(Size size, double keyboard) {
    if (keyboard <= 0) return 0;
    final l = layoutFor(size);
    final double shownHeight = l.height * l.scale;
    final double gapBelow = ((size.height - shownHeight) / 2).clamp(0, size.height).toDouble();
    final double covered = (keyboard - gapBelow).clamp(0, shownHeight).toDouble();
    return covered / l.scale;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;

    // Real phone (or a narrow window): render exactly as before.
    if (size.width < _phoneBreakpoint) {
      return child;
    }

    final l = layoutFor(size);
    final Widget framedChild = MediaQuery(
      data: mq.copyWith(
        size: Size(l.width, l.height),
        padding: EdgeInsets.zero,
        viewPadding: EdgeInsets.zero,
        // Pass the on-screen keyboard through, converted into the frame's own
        // scaled units. Zeroing it meant no screen ever moved out of the
        // keyboard's way on iPad, so buttons ended up hidden behind it.
        viewInsets: EdgeInsets.only(bottom: keyboardInsetFor(size, mq.viewInsets.bottom)),
      ),
      child: child,
    );

    final double shownWidth = (l.width * l.scale).clamp(0, size.width).toDouble();
    final double shownHeight = l.height * l.scale;
    final bool isFullHeight = shownHeight >= size.height - 0.5;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF7F5F0), Color(0xFFE6E1D6)],
        ),
      ),
      child: Center(
        child: Container(
          width: shownWidth,
          height: shownHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(isFullHeight ? 0 : 32),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 40,
                spreadRadius: 2,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(width: l.width, height: l.height, child: framedChild),
          ),
        ),
      ),
    );
  }
}
