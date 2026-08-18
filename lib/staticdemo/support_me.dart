import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_svg/flutter_svg.dart';

const supportMeBackground = Color(0xFF1A202C);
const _onDark = Color(0xFFF4F6F8);
const _muted = Color(0xFFA8B0BB);
const _esewaGreen = Color(0xFF60BB46);

class SupportMe {
  static const _seenKey = 'support_me_first_prompt_seen';
  static const _storage = FlutterSecureStorage();

  static Future<void> open(
    BuildContext context, {
    String? feature,
    bool firstLaunch = false,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Support me',
      barrierColor: const Color(0x99000000),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) {
        return SupportMePage(feature: feature, firstLaunch: firstLaunch);
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static Future<void> maybeShowFirstLaunch(BuildContext context) async {
    try {
      final seen = await _storage.read(key: _seenKey);
      if (seen == '1' || !context.mounted) return;
      await _storage.write(key: _seenKey, value: '1');
      if (!context.mounted) return;
      await open(context, firstLaunch: true);
    } catch (_) {}
  }
}

class SupportMePage extends StatelessWidget {
  const SupportMePage({super.key, this.feature, this.firstLaunch = false});

  final String? feature;
  final bool firstLaunch;

  @override
  Widget build(BuildContext context) {
    final fromPlus = feature != null && feature!.isNotEmpty;

    return Material(
      color: supportMeBackground,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  const SizedBox(width: 48),
                  const Expanded(
                    child: Text(
                      'Support me',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _onDark,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: _muted,
                    ),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                children: [
                  SvgPicture.asset(
                    'Assets/about-our-team.svg',
                    height: 168,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFFE7ECF2),
                      BlendMode.srcIn,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    "Hey, I'm the developer of this app",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _onDark,
                      fontSize: 24,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    fromPlus
                        ? '$feature is a Plus extra. Would be nice if you support me — it helps me keep building this.'
                        : 'Would be nice if you support me. A small eSewa scan goes a long way.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Image(
                    image: AssetImage('Assets/esewa-qr.png'),
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Scan with eSewa',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _esewaGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Abhiyan Mabo  ·  9819206058',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 48,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: _muted,
                        minimumSize: const Size(48, 48),
                      ),
                      child: Text(
                        firstLaunch ? 'Maybe later' : 'Close',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
