import 'package:flutter/material.dart';

const _primary = Color(0xFF2036BD);
const _gold = Color(0xFFD4A017);
const _text = Color(0xFF191C1D);
const _muted = Color(0xFF60616D);

/// Premium plan name used across the app demo.
const premiumPlanName = 'ProFin Plus';

class SubscriptionPage extends StatelessWidget {
  const SubscriptionPage({super.key, this.feature});

  /// Optional feature the user tried to access before landing here.
  final String? feature;

  static Future<void> open(BuildContext context, {String? feature}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SubscriptionPage(feature: feature),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? const Color(0xFF121316)
        : const Color(0xFFF8F9FA);

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: isDark ? Colors.white : _text,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      premiumPlanName,
                      style: TextStyle(
                        color: isDark ? Colors.white : _primary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD54F), Color(0xFFD4A017)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'PREMIUM',
                      style: TextStyle(
                        color: Color(0xFF3E2E00),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  if (feature != null) ...[
                    _LockedFeatureBanner(feature: feature!, isDark: isDark),
                    const SizedBox(height: 18),
                  ],
                  const _HeroCard(),
                  const SizedBox(height: 22),
                  Text(
                    'Everything in $premiumPlanName',
                    style: TextStyle(
                      color: isDark ? Colors.white : _text,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._premiumFeatures.map(
                    (item) => _FeatureRow(item: item, isDark: isDark),
                  ),
                  const SizedBox(height: 24),
                  _PricingCard(isDark: isDark),
                  const SizedBox(height: 24),
                  const _QrCheckoutCard(),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Demo: $premiumPlanName checkout is not live yet.',
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: _primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Start 7-day free trial',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Cancel anytime. Demo QR code below is for presentation only.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? const Color(0xFF9EA0AB) : _muted,
                      fontSize: 12,
                      height: 18 / 12,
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

class _LockedFeatureBanner extends StatelessWidget {
  const _LockedFeatureBanner({required this.feature, required this.isDark});

  final String feature;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF252830) : const Color(0xFFE8EBFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _primary.withValues(alpha: isDark ? 0.35 : 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_rounded, color: _primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$feature is premium',
                  style: TextStyle(
                    color: isDark ? Colors.white : _text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Upgrade to $premiumPlanName to unlock this feature.',
                  style: TextStyle(
                    color: isDark ? const Color(0xFF9EA0AB) : _muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3F52DD), Color(0xFF2536A8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x333B4FD2),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: _gold,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      premiumPlanName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Smarter money. Less stress.',
                      style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Unlock advanced tools for budgeting, reporting, and keeping your finances organized across devices.',
            style: TextStyle(
              color: Color(0xE6FFFFFF),
              fontSize: 14,
              height: 21 / 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.item, required this.isDark});

  final _PremiumFeature item;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2024) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: isDark
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, color: item.color, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      color: isDark ? Colors.white : _text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle,
                    style: TextStyle(
                      color: isDark ? const Color(0xFF9EA0AB) : _muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.check_circle_rounded, color: _primary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _PricingCard extends StatelessWidget {
  const _PricingCard({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2024) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _gold.withValues(alpha: 0.45)),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0D000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly plan',
                  style: TextStyle(
                    color: isDark ? const Color(0xFF9EA0AB) : _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      color: isDark ? Colors.white : _text,
                      fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                    ),
                    children: const [
                      TextSpan(
                        text: '\$4.99',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      TextSpan(
                        text: ' / month',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3CD),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Best value',
              style: TextStyle(
                color: Color(0xFF7A5A00),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QrCheckoutCard extends StatelessWidget {
  const _QrCheckoutCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2024) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0D000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        children: [
          Text(
            'Demo checkout QR',
            style: TextStyle(
              color: isDark ? Colors.white : _text,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Scan with your banking app to preview $premiumPlanName payment.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDark ? const Color(0xFF9EA0AB) : _muted,
              fontSize: 12,
              height: 18 / 12,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE1E3E4)),
            ),
            child: Column(
              children: [
                CustomPaint(
                  size: const Size(160, 160),
                  painter: const _DemoQrPainter(),
                ),
                const SizedBox(height: 10),
                Text(
                  'PROFIN-DEMO-QR-2026',
                  style: TextStyle(
                    color: isDark ? _muted : const Color(0xFF454654),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoQrPainter extends CustomPainter {
  const _DemoQrPainter();

  static const _size = 21;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _size;
    final dark = Paint()..color = const Color(0xFF191C1D);
    final light = Paint()..color = Colors.white;

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), light);

    for (var row = 0; row < _size; row++) {
      for (var col = 0; col < _size; col++) {
        if (_isFinder(col, row) || _isFilled(col, row)) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell, cell),
            dark,
          );
        }
      }
    }

    _drawFinder(canvas, cell, 1, 1);
    _drawFinder(canvas, cell, _size - 8, 1);
    _drawFinder(canvas, cell, 1, _size - 8);
  }

  bool _isFinder(int col, int row) {
    return (col < 8 && row < 8) ||
        (col >= _size - 8 && row < 8) ||
        (col < 8 && row >= _size - 8);
  }

  bool _isFilled(int col, int row) {
    if (_isFinder(col, row)) return false;
    final hash = (col * 17 + row * 31 + col * row) % 5;
    return hash == 0 || hash == 2;
  }

  void _drawFinder(Canvas canvas, double cell, int startCol, int startRow) {
    final outer = Paint()..color = const Color(0xFF191C1D);
    final inner = Paint()..color = Colors.white;
    final core = Paint()..color = const Color(0xFF2036BD);

    for (var r = 0; r < 7; r++) {
      for (var c = 0; c < 7; c++) {
        final paint = (r == 0 || r == 6 || c == 0 || c == 6)
            ? outer
            : (r >= 2 && r <= 4 && c >= 2 && c <= 4)
            ? core
            : inner;
        canvas.drawRect(
          Rect.fromLTWH(
            (startCol + c) * cell,
            (startRow + r) * cell,
            cell,
            cell,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PremiumFeature {
  const _PremiumFeature(this.title, this.subtitle, this.icon, this.color);

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
}

const _premiumFeatures = [
  _PremiumFeature(
    'Manage categories',
    'Create and edit custom spending groups',
    Icons.category_rounded,
    Color(0xFFC65B2E),
  ),
  _PremiumFeature(
    'Weekly report',
    'Automated summary every Sunday',
    Icons.insights_rounded,
    Color(0xFF8A3DB8),
  ),
  _PremiumFeature(
    'Export data',
    'Download CSV of all transactions',
    Icons.file_download_outlined,
    Color(0xFF2036BD),
  ),
  _PremiumFeature(
    'Backup & sync',
    'Secure cloud backup across devices',
    Icons.cloud_upload_outlined,
    Color(0xFF00639A),
  ),
  _PremiumFeature(
    'Advanced insights',
    'Deeper trends and smart recommendations',
    Icons.auto_graph_rounded,
    Color(0xFF007A55),
  ),
];
