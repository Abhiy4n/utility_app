import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Rounded bottom sheet that stays in the visible area above the keyboard
/// and clips children to its corners.
class FormSheetShell extends StatelessWidget {
  const FormSheetShell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
    this.maxHeightFraction = 0.9,
    this.backgroundColor = Colors.white,
    this.borderRadius = const BorderRadius.vertical(top: Radius.circular(24)),
    this.scrollable = true,
  });

  final Widget child;
  final EdgeInsets padding;
  final double maxHeightFraction;
  final Color backgroundColor;
  final BorderRadius borderRadius;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final maxHeight = math.max(240.0, media.size.height * maxHeightFraction);

    Widget content = scrollable
        ? SingleChildScrollView(
            padding: padding,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: child,
          )
        : Padding(padding: padding, child: child);

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Material(
            color: backgroundColor,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(borderRadius: borderRadius),
            child: SafeArea(top: false, child: content),
          ),
        ),
      ),
    );
  }
}

class FormSheetHandle extends StatelessWidget {
  const FormSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: const Color(0xFFD9DADB),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
