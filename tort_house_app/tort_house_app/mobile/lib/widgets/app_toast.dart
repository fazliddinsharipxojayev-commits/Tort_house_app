import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/motion.dart';

abstract final class AppToast {
  static OverlayEntry? _current;

  static void show(BuildContext context, String message) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    // Ketma-ket bosilganda xabarlar ustma-ust taxlanmasin.
    final previous = _current;
    if (previous != null && previous.mounted) previous.remove();

    late final OverlayEntry entry;
    var visible = false;
    entry = OverlayEntry(
      builder: (context) => Positioned(
        left: 24,
        right: 24,
        bottom: 112 + MediaQuery.viewPaddingOf(context).bottom,
        child: IgnorePointer(
          child: AnimatedSlide(
            offset: visible ? Offset.zero : const Offset(0, 0.25),
            duration: Motion.toastEnterDuration,
            curve: Motion.routeCurve,
            child: AnimatedOpacity(
              opacity: visible ? 1 : 0,
              duration: Motion.toastEnterDuration,
              curve: Motion.routeCurve,
              child: Material(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(24),
                elevation: 8,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    _current = entry;
    overlay.insert(entry);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!entry.mounted) return;
      visible = true;
      entry.markNeedsBuild();
    });
    Timer(Motion.toastVisibleDuration, () {
      if (!entry.mounted) return;
      visible = false;
      entry.markNeedsBuild();
      Timer(Motion.toastEnterDuration, () {
        if (entry.mounted) entry.remove();
        if (identical(_current, entry)) _current = null;
      });
    });
  }
}
