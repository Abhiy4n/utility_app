import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class EmptyActivityState extends StatelessWidget {
  const EmptyActivityState({
    super.key,
    this.message = 'No recent activity',
  });

  final String message;

  static const assetPath = 'Assets/Layer 1.svg';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
      child: Column(
        children: [
          SvgPicture.asset(
            assetPath,
            height: 168,
            fit: BoxFit.contain,
            semanticsLabel: message,
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : const Color(0xFF60616D),
              fontSize: 15,
              height: 20 / 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
