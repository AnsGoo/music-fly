/// A compact hint pill used by the confirm-exit back gesture.
///
/// Kept as a pure, parameterised widget (no model dependency) so its look can
/// be verified in isolation and reused anywhere a transient hint is needed.
library;

import 'package:flutter/material.dart';

import 'theme.dart';

class MfExitHint extends StatelessWidget {
  const MfExitHint({
    super.key,
    required this.visible,
    required this.label,
  });

  final bool visible;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: MfMotion.of(context, MfMotion.quick),
      switchInCurve: MfMotion.enter,
      switchOutCurve: MfMotion.exit,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: visible
          ? _pill(label)
          : const SizedBox.shrink(key: ValueKey('mf-exit-hint-hidden')),
    );
  }

  Widget _pill(String label) {
    return Container(
      key: const ValueKey('mf-exit-hint-pill'),
      padding: const EdgeInsets.symmetric(
        horizontal: MfSpace.x4,
        vertical: MfSpace.x3,
      ),
      decoration: BoxDecoration(
        color: Mf.raised,
        borderRadius: BorderRadius.circular(MfRadius.pill),
        border: Border.all(color: Mf.border),
        boxShadow: const [
          BoxShadow(color: Mf.scrim, blurRadius: 20, offset: Offset(0, 6)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.exit_to_app, size: 16, color: Mf.accent),
          const SizedBox(width: MfSpace.x2),
          Text(
            label,
            style: const TextStyle(
              color: Mf.text,
              fontSize: MfType.body,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
