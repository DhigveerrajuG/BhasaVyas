import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/motion.dart';

/// Tactile press wrapper providing subtle scale feedback and optional haptics,
/// while automatically disabling scale animation when reduced motion is enabled.
class ScaleTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;

  const ScaleTap({
    super.key,
    required this.child,
    this.onTap,
    this.haptic = false,
  });

  @override
  State<ScaleTap> createState() => _ScaleTapState();
}

class _ScaleTapState extends State<ScaleTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MotionSpec.reduceMotion(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap?.call();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (_pressed && !reduce) ? 0.97 : 1.0,
        duration: MotionSpec.duration(
          context,
          const Duration(milliseconds: 110),
        ),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
