import 'dart:ui';



import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:google_fonts/google_fonts.dart';

import 'package:audio_service/audio_service.dart';

import 'database/app_database.dart';
import 'lock/lock_gate.dart';
import 'musicplayer/notification_handler.dart';
import 'models/transaction.dart';
import 'providers/database_providers.dart';
import 'staticdemo/report.dart';
import 'staticdemo/settings.dart';
import 'staticdemo/support_me.dart';
import 'staticdemo/todo.dart';
import 'staticdemo/wallet.dart';
import 'utils/formatters.dart';
import 'widgets/app_logo.dart';
import 'widgets/empty_activity.dart';

Future<void> main() async {

  WidgetsFlutterBinding.ensureInitialized();

  await AudioService.init(
    builder: () => PlayerNotificationHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.finance_tracker.audio',
      androidNotificationChannelName: 'Music playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      rewindInterval: Duration(seconds: 10),
      fastForwardInterval: Duration(seconds: 10),
    ),
  );

  final db = await createAppDatabase();

  runApp(

    ProviderScope(

      overrides: [databaseProvider.overrideWithValue(db)],

      child: const FinanceTrackerApp(),

    ),

  );

}



class AppColors {

  static const primary = Color(0xFF2036BD);

  static const secondary = Color(0xFF006C49);

  static const secondaryLight = Color(0xFF6FFBBE);

  static const error = Color(0xFFBA1A1A);

  static const background = Color(0xFFF8F9FA);

  static const text = Color(0xFF191C1D);

  static const textMuted = Color(0xFF60616D);

}



class FinanceTrackerApp extends StatelessWidget {

  const FinanceTrackerApp({super.key});



  ThemeData _lightTheme() => ThemeData(

        useMaterial3: true,

        brightness: Brightness.light,

        scaffoldBackgroundColor: AppColors.background,

        colorScheme: ColorScheme.fromSeed(

          seedColor: AppColors.primary,

          primary: AppColors.primary,

          secondary: AppColors.secondary,

          surface: Colors.white,

        ),

        textTheme: GoogleFonts.interTextTheme().apply(

          bodyColor: AppColors.text,

          displayColor: AppColors.text,

        ),

      );



  @override

  Widget build(BuildContext context) {

    return MaterialApp(

      debugShowCheckedModeBanner: false,

      title: 'E wallet',

      theme: _lightTheme(),
      themeMode: ThemeMode.light,
      builder: (context, child) => AppLockGate(
        child: child ?? const SizedBox.shrink(),
      ),
      home: const DashboardScreen(),

    );

  }

}



class DashboardScreen extends ConsumerStatefulWidget {

  const DashboardScreen({super.key});



  @override

  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();

}



class _DashboardScreenState extends ConsumerState<DashboardScreen> {

  int _selectedIndex = 0;

  final _walletKey = GlobalKey<WalletPageState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;
      await SupportMe.maybeShowFirstLaunch(context);
    });
  }



  static const _navItems = [

    (Icons.home_rounded, 'Home'),

    (Icons.account_balance_wallet_rounded, 'Wallet'),

    (Icons.check_circle_rounded, 'Todos'),

    (Icons.bar_chart_rounded, 'Reports'),

    (Icons.settings_rounded, 'Settings'),

  ];



  void _showAddTransaction() {

    setState(() => _selectedIndex = 1);

    WidgetsBinding.instance.addPostFrameCallback((_) {

      _walletKey.currentState?.showAddTransaction();

    });

  }



  @override

  Widget build(BuildContext context) {

    final isWalletPage = _selectedIndex == 1;

    final isTodoPage = _selectedIndex == 2;

    final isReportPage = _selectedIndex == 3;

    final isSettingsPage = _selectedIndex == 4;



    final profileAsync = ref.watch(userProfileProvider);

    final userName = profileAsync.maybeWhen(

      data: (profile) => profile.displayName,

      orElse: () => '',

    );

    final userEmail = profileAsync.maybeWhen(

      data: (profile) => profile.email ?? '',

      orElse: () => '',

    );



    return Scaffold(

      extendBody: true,

      appBar: PreferredSize(

        preferredSize: const Size.fromHeight(72),

        child: isWalletPage

            ? WalletHeader(

                onAdd: () => _walletKey.currentState?.showAddTransaction(),

              )

            : isTodoPage

                ? const TodoHeader()

                : isReportPage

                    ? const ReportHeader()

                    : isSettingsPage

                        ? const SettingsHeader()

                        : _DashboardHeader(

                            userName: userName,

                            onAdd: _showAddTransaction,

                          ),

      ),

      body: isWalletPage

          ? WalletPage(key: _walletKey)

          : isTodoPage

              ? const TodoPage()

              : isReportPage

                  ? const ReportPage()

                  : isSettingsPage

                      ? SettingsPage(

                          userName: userName,

                          userEmail: userEmail,

                        )

                      : SafeArea(

                          top: false,

                          child: Center(

                            child: ConstrainedBox(

                              constraints: const BoxConstraints(maxWidth: 560),

                              child: ListView(

                                padding:

                                    const EdgeInsets.fromLTRB(20, 24, 20, 112),

                                children: const [

                                  Row(

                                    children: [

                                      AppLogo(size: 44),

                                      SizedBox(width: 10),

                                      Text(

                                        'E wallet',

                                        style: TextStyle(

                                          fontSize: 24,

                                          height: 32 / 24,

                                          fontWeight: FontWeight.w600,

                                          letterSpacing: -0.24,

                                        ),

                                      ),

                                    ],

                                  ),

                                  SizedBox(height: 12),

                                  _BalanceCard(),

                                  SizedBox(height: 28),

                                  _RecentActivity(),

                                ],

                              ),

                            ),

                          ),

                        ),

      bottomNavigationBar: ClipRect(

        child: BackdropFilter(

          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),

          child: Container(

            decoration: BoxDecoration(

              color: Colors.white.withValues(alpha: 0.88),

              boxShadow: const [

                BoxShadow(

                  color: Color(0x10000000),

                  blurRadius: 16,

                  offset: Offset(0, -2),

                ),

              ],

            ),

            child: SafeArea(

              top: false,

              child: SizedBox(

                height: 70,

                child: Row(

                  children: List.generate(_navItems.length, (index) {

                    final item = _navItems[index];

                    final selected = index == _selectedIndex;

                    return Expanded(

                      child: InkWell(

                        onTap: () => setState(() => _selectedIndex = index),

                        child: Semantics(

                          selected: selected,

                          label: item.$2,

                          child: SizedBox.expand(

                            child: Column(

                              mainAxisAlignment: MainAxisAlignment.center,

                              children: [

                                AnimatedScale(

                                  scale: selected ? 1 : 0.92,

                                  duration: const Duration(milliseconds: 180),

                                  curve: Curves.easeOutCubic,

                                  child: Icon(

                                    item.$1,

                                    size: 24,

                                    color: selected

                                        ? AppColors.primary

                                        : AppColors.textMuted,

                                  ),

                                ),

                                const SizedBox(height: 3),

                                Text(

                                  item.$2,

                                  style: TextStyle(

                                    fontSize: 11,

                                    height: 16 / 11,

                                    fontWeight: FontWeight.w600,

                                    color: selected

                                        ? AppColors.primary

                                        : AppColors.textMuted,

                                  ),

                                ),

                              ],

                            ),

                          ),

                        ),

                      ),

                    );

                  }),

                ),

              ),

            ),

          ),

        ),

      ),

    );

  }

}



class _DashboardHeader extends StatelessWidget {

  const _DashboardHeader({required this.userName, required this.onAdd});



  final String userName;

  final VoidCallback onAdd;



  @override

  Widget build(BuildContext context) {

    return ClipRect(

      child: BackdropFilter(

        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),

        child: AppBar(

          toolbarHeight: 72,

          elevation: 0,

          scrolledUnderElevation: 0,

          backgroundColor: AppColors.background.withValues(alpha: 0.88),

          titleSpacing: 20,

          title: Row(

            children: [

              Container(

                width: 42,

                height: 42,

                decoration: const BoxDecoration(

                  shape: BoxShape.circle,

                  gradient: LinearGradient(

                    colors: [Color(0xFFFFD3C7), Color(0xFFBBC3FF)],

                    begin: Alignment.topLeft,

                    end: Alignment.bottomRight,

                  ),

                  boxShadow: [

                    BoxShadow(

                      color: Color(0x1A000000),

                      blurRadius: 0,

                      spreadRadius: 1,

                    ),

                  ],

                ),

                child: const Icon(

                  Icons.person_rounded,

                  color: Color(0xFF5B3A42),

                  size: 25,

                ),

              ),

              const SizedBox(width: 14),

              Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                mainAxisSize: MainAxisSize.min,

                children: [

                  const Text(

                    'Welcome back 👋',

                    style: TextStyle(

                      color: AppColors.textMuted,

                      fontSize: 12,

                      height: 16 / 12,

                      fontWeight: FontWeight.w500,

                    ),

                  ),

                  if (userName.isNotEmpty)
                    Text(

                      userName,

                      style: const TextStyle(

                        color: AppColors.text,

                        fontSize: 20,

                        height: 26 / 20,

                        fontWeight: FontWeight.w600,

                      ),

                    ),

                ],

              ),

            ],

          ),

          actions: [

            Padding(

              padding: const EdgeInsets.only(right: 20),

              child: _ScaleButton(

                onTap: onAdd,

                child: Container(

                  width: 44,

                  height: 44,

                  decoration: const BoxDecoration(

                    color: AppColors.primary,

                    shape: BoxShape.circle,

                    boxShadow: [

                      BoxShadow(

                        color: Color(0x332036BD),

                        blurRadius: 12,

                        offset: Offset(0, 5),

                      ),

                    ],

                  ),

                  child: const Icon(Icons.add_rounded, color: Colors.white),

                ),

              ),

            ),

          ],

        ),

      ),

    );

  }

}



class _BalanceCard extends ConsumerWidget {

  const _BalanceCard();



  @override

  Widget build(BuildContext context, WidgetRef ref) {

    final summaryAsync = ref.watch(walletSummaryProvider);

    final summary = summaryAsync.valueOrNull ?? WalletSummary.empty;
    final currencyCode = ref.watch(currencyCodeProvider);



    return Container(

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(

        color: const Color(0xFF1A1A1A),

        borderRadius: BorderRadius.circular(20),

        boxShadow: const [

          BoxShadow(

            color: Color(0x26000000),

            blurRadius: 24,

            offset: Offset(0, 12),

          ),

          BoxShadow(

            color: Color(0x0D000000),

            blurRadius: 4,

            offset: Offset(0, 2),

          ),

        ],

      ),

      child: Column(

        children: [

          Row(

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              Expanded(

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    const Text(

                      'Total Balance',

                      style: TextStyle(

                        color: Color(0x99FFFFFF),

                        fontSize: 12,

                        height: 16 / 12,

                        fontWeight: FontWeight.w500,

                      ),

                    ),

                    const SizedBox(height: 4),

                    FittedBox(

                      fit: BoxFit.scaleDown,

                      alignment: Alignment.centerLeft,

                      child: Text(

                        formatMoney(summary.balance, currencyCode: currencyCode),

                        style: const TextStyle(

                          color: Colors.white,

                          fontSize: 32,

                          height: 40 / 32,

                          fontWeight: FontWeight.w700,

                          letterSpacing: -0.64,

                          fontFeatures: [FontFeature.tabularFigures()],

                        ),

                      ),

                    ),

                  ],

                ),

              ),

              const SizedBox(width: 12),

              Column(

                crossAxisAlignment: CrossAxisAlignment.end,

                children: [

                  _BalanceFlow(

                    icon: Icons.arrow_upward_rounded,

                    color: AppColors.secondaryLight,

                    amount: formatMoney(summary.income, currencyCode: currencyCode),

                  ),

                  const SizedBox(height: 5),

                  _BalanceFlow(

                    icon: Icons.arrow_downward_rounded,

                    color: Color(0xFFFF8A80),

                    amount: formatMoney(summary.spent, currencyCode: currencyCode),

                  ),

                ],

              ),

            ],

          ),

          const SizedBox(height: 22),

          Container(

            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),

            decoration: BoxDecoration(

              color: Colors.white,

              borderRadius: BorderRadius.circular(12),

            ),

            child: IntrinsicHeight(

              child: Row(

                children: [

                  Expanded(

                    child: _SummaryItem(

                      icon: Icons.arrow_downward_rounded,

                      iconColor: AppColors.error,

                      iconBackground: Color(0xFFFFE8E5),

                      label: 'EXPENSE',

                      amount: formatMoney(
                        -summary.spent,
                        signed: true,
                        currencyCode: currencyCode,
                      ),

                    ),

                  ),

                  const VerticalDivider(

                    width: 28,

                    thickness: 1,

                    color: Color(0xFFE1E3E4),

                  ),

                  Expanded(

                    child: _SummaryItem(

                      icon: Icons.arrow_upward_rounded,

                      iconColor: AppColors.secondary,

                      iconBackground: Color(0xFFE0F8ED),

                      label: 'INCOME',

                      amount: formatMoney(
                        summary.income,
                        signed: true,
                        currencyCode: currencyCode,
                      ),

                    ),

                  ),

                ],

              ),

            ),

          ),

        ],

      ),

    );

  }

}



class _BalanceFlow extends StatelessWidget {

  const _BalanceFlow({

    required this.icon,

    required this.color,

    required this.amount,

  });



  final IconData icon;

  final Color color;

  final String amount;



  @override

  Widget build(BuildContext context) {

    return Row(

      children: [

        Icon(icon, color: color, size: 16),

        const SizedBox(width: 3),

        Text(

          amount,

          style: const TextStyle(

            color: Color(0xCCFFFFFF),

            fontSize: 12,

            height: 16 / 12,

            fontWeight: FontWeight.w500,

            fontFeatures: [FontFeature.tabularFigures()],

          ),

        ),

      ],

    );

  }

}



class _SummaryItem extends StatelessWidget {

  const _SummaryItem({

    required this.icon,

    required this.iconColor,

    required this.iconBackground,

    required this.label,

    required this.amount,

  });



  final IconData icon;

  final Color iconColor;

  final Color iconBackground;

  final String label;

  final String amount;



  @override

  Widget build(BuildContext context) {

    return Row(

      children: [

        Container(

          width: 34,

          height: 34,

          decoration: BoxDecoration(

            color: iconBackground,

            shape: BoxShape.circle,

          ),

          child: Icon(icon, color: iconColor, size: 20),

        ),

        const SizedBox(width: 10),

        Flexible(

          child: Column(

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              Text(

                label,

                overflow: TextOverflow.ellipsis,

                style: const TextStyle(

                  color: AppColors.textMuted,

                  fontSize: 10,

                  height: 14 / 10,

                  fontWeight: FontWeight.w600,

                  letterSpacing: 0.8,

                ),

              ),

              Text(

                amount,

                overflow: TextOverflow.ellipsis,

                style: const TextStyle(

                  color: AppColors.text,

                  fontSize: 14,

                  height: 20 / 14,

                  fontWeight: FontWeight.w600,

                  letterSpacing: -0.14,

                  fontFeatures: [FontFeature.tabularFigures()],

                ),

              ),

            ],

          ),

        ),

      ],

    );

  }

}



class _RecentActivity extends ConsumerWidget {

  const _RecentActivity();



  @override

  Widget build(BuildContext context, WidgetRef ref) {

    final transactionsAsync = ref.watch(transactionsProvider);
    final currencyCode = ref.watch(currencyCodeProvider);

    final records = transactionsAsync.maybeWhen(

      data: (value) => value.take(3).toList(),

      orElse: () => <TransactionWithCategory>[],

    );



    return Column(

      children: [

        Row(

          mainAxisAlignment: MainAxisAlignment.spaceBetween,

          children: [

            const Expanded(

              child: Text(

                'Recent Activity',

                maxLines: 1,

                overflow: TextOverflow.ellipsis,

                style: TextStyle(

                  fontSize: 20,

                  height: 28 / 20,

                  fontWeight: FontWeight.w600,

                ),

              ),

            ),

            const SizedBox(width: 8),

            TextButton(

              onPressed: () {

                ScaffoldMessenger.of(context).showSnackBar(

                  const SnackBar(

                    content: Text('All transactions are up to date.'),

                  ),

                );

              },

              style: TextButton.styleFrom(

                minimumSize: const Size(64, 44),

                foregroundColor: AppColors.primary,

                shape: RoundedRectangleBorder(

                  borderRadius: BorderRadius.circular(10),

                ),

              ),

              child: const Text(

                'See All',

                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),

              ),

            ),

          ],

        ),

        const SizedBox(height: 8),

        if (records.isEmpty)
          const EmptyActivityState()
        else
          Container(

          decoration: BoxDecoration(

            color: Colors.white,

            borderRadius: BorderRadius.circular(16),

            boxShadow: const [

              BoxShadow(

                color: Color(0x0D000000),

                blurRadius: 18,

                offset: Offset(0, 6),

              ),

              BoxShadow(

                color: Color(0x08000000),

                blurRadius: 3,

                offset: Offset(0, 1),

              ),

            ],

          ),

          child: Column(

                  children: List.generate(records.length, (index) {

                    final record = records[index];

                    final category = walletCategoryFromSlug(record.categorySlug);

                    final icon = category?.style.icon ?? Icons.receipt_long_rounded;

                    final iconColor =

                        category?.style.color ?? AppColors.textMuted;

                    final positive = record.type != 'expense';



                    return _TransactionTile(

                      title: record.title,

                      date: formatTransactionDate(record.occurredAt),

                      amount: formatMoney(
                        positive ? record.amount : -record.amount,
                        signed: true,
                        currencyCode: currencyCode,
                      ),

                      icon: icon,

                      iconColor: positive ? AppColors.secondary : iconColor,

                      iconBackground: positive

                          ? const Color(0xFFDDF8EB)

                          : iconColor.withValues(alpha: 0.12),

                      positive: positive,

                      showDivider: index != records.length - 1,

                    );

                  }),

                ),

        ),

      ],

    );

  }

}



class _TransactionTile extends StatelessWidget {

  const _TransactionTile({

    required this.title,

    required this.date,

    required this.amount,

    required this.icon,

    required this.iconColor,

    required this.iconBackground,

    required this.showDivider,

    this.positive = false,

  });



  final String title;

  final String date;

  final String amount;

  final IconData icon;

  final Color iconColor;

  final Color iconBackground;

  final bool showDivider;

  final bool positive;



  @override

  Widget build(BuildContext context) {

    return Column(

      children: [

        Padding(

          padding: const EdgeInsets.all(16),

          child: Row(

            children: [

              Container(

                width: 42,

                height: 42,

                decoration: BoxDecoration(

                  color: iconBackground,

                  shape: BoxShape.circle,

                ),

                child: Icon(icon, size: 22, color: iconColor),

              ),

              const SizedBox(width: 14),

              Expanded(

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Text(

                      title,

                      maxLines: 1,

                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(

                        fontSize: 14,

                        height: 20 / 14,

                        fontWeight: FontWeight.w500,

                      ),

                    ),

                    const SizedBox(height: 2),

                    Text(

                      date,

                      style: const TextStyle(

                        color: AppColors.textMuted,

                        fontSize: 12,

                        height: 16 / 12,

                        fontWeight: FontWeight.w500,

                      ),

                    ),

                  ],

                ),

              ),

              const SizedBox(width: 12),

              Text(

                amount,

                style: TextStyle(

                  color: positive ? AppColors.secondary : AppColors.text,

                  fontSize: 14,

                  height: 20 / 14,

                  fontWeight: FontWeight.w600,

                  letterSpacing: -0.14,

                  fontFeatures: const [FontFeature.tabularFigures()],

                ),

              ),

            ],

          ),

        ),

        if (showDivider)

          const Padding(

            padding: EdgeInsets.only(left: 72, right: 16),

            child: Divider(height: 1, thickness: 1, color: Color(0xFFE9EAEB)),

          ),

      ],

    );

  }

}



class _ScaleButton extends StatefulWidget {

  const _ScaleButton({required this.onTap, required this.child});



  final VoidCallback onTap;

  final Widget child;



  @override

  State<_ScaleButton> createState() => _ScaleButtonState();

}



class _ScaleButtonState extends State<_ScaleButton> {

  bool _pressed = false;



  @override

  Widget build(BuildContext context) {

    return GestureDetector(

      behavior: HitTestBehavior.opaque,

      onTapDown: (_) => setState(() => _pressed = true),

      onTapCancel: () => setState(() => _pressed = false),

      onTapUp: (_) {

        setState(() => _pressed = false);

        widget.onTap();

      },

      child: AnimatedScale(

        scale: _pressed ? 0.96 : 1,

        duration: const Duration(milliseconds: 140),

        curve: Curves.easeOutCubic,

        child: widget.child,

      ),

    );

  }

}


