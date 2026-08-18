import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/constants.dart';
import '../lock/app_lock.dart';
import '../lock/lock_setup.dart';
import '../musicplayer/music_player_app.dart';
import '../providers/database_providers.dart';
import '../repositories/settings_repository.dart';
import '../widgets/form_sheet.dart';
import 'subscription.dart';
import 'support_me.dart';

const _primary = Color(0xFF2036BD);
const _background = Color(0xFFF8F9FA);
const _text = Color(0xFF191C1D);
const _muted = Color(0xFF60616D);

class SettingsHeader extends StatelessWidget {
  const SettingsHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 72,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor:
          Theme.of(context).appBarTheme.backgroundColor ??
          Colors.white.withValues(alpha: 0.94),
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFE8EBFF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.settings_rounded,
              color: _primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Settings',
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : _primary,
              fontSize: 22,
              height: 28 / 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({
    super.key,
    required this.userName,
    required this.userEmail,
  });

  final String userName;
  final String userEmail;

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _musicPlayerOn = false;

  @override
  void initState() {
    super.initState();
    AppLock.instance.addListener(_onLockChanged);
  }

  @override
  void dispose() {
    AppLock.instance.removeListener(_onLockChanged);
    super.dispose();
  }

  void _onLockChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _updateSettings(SettingsData Function(SettingsData) update) async {
    final current = ref.read(settingsDataProvider).maybeWhen(
          data: (value) => value,
          orElse: () => null,
        );
    if (current == null) return;
    await ref.read(settingsRepositoryProvider).updateSettings(update(current));
  }

  Future<void> _editProfile() async {
    final saved = await showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditProfileSheet(
        initialName: widget.userName,
        initialEmail: widget.userEmail,
      ),
    );

    if (saved == null || !mounted) return;
    await ref.read(settingsRepositoryProvider).updateProfile(
          displayName: saved.$1,
          email: saved.$2.isEmpty ? null : saved.$2,
        );
  }

  Future<void> _pickCurrency(String currentCode) async {
    const options = ['USD (\$)', 'EUR (€)', 'GBP (£)', 'NPR (Rs)'];
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _OptionSheet(
        title: 'Currency',
        options: options,
        selected: currencyDisplayFromCode(currentCode),
      ),
    );

    if (selected != null && mounted) {
      await _updateSettings(
        (settings) => settings.copyWith(
          currencyCode: currencyCodeFromDisplay(selected),
        ),
      );
    }
  }

  Future<void> _onMusicPlayerChanged(bool enabled) async {
    if (!enabled) {
      setState(() => _musicPlayerOn = false);
      return;
    }

    setState(() => _musicPlayerOn = true);
    await MusicPlayerApp.open(context);
    if (mounted) setState(() => _musicPlayerOn = false);
  }

  void _openPremium(String feature) {
    SupportMe.open(context, feature: feature);
  }

  void _onWeeklyReportChanged(bool enabled, SettingsData settings) {
    if (enabled) {
      _openPremium('Weekly report');
      return;
    }
    _updateSettings((current) => current.copyWith(weeklyReport: false));
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsDataProvider);
    final settings = settingsAsync.maybeWhen(
      data: (value) => value,
      orElse: () => const SettingsData(
        darkMode: false,
        budgetAlerts: true,
        transactionReminders: true,
        weeklyReport: false,
        currencyCode: 'USD',
      ),
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF1E2024) : Colors.white;

    return ColoredBox(
      color: isDark ? const Color(0xFF121316) : _background,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 112),
          children: [
            _ProfileCard(
              name: widget.userName,
              email: widget.userEmail,
              onEdit: _editProfile,
            ),
            const SizedBox(height: 22),
            _SettingsSection(
              title: 'Apps',
              surface: surface,
              children: [
                _SettingsToggle(
                  icon: Icons.library_music_rounded,
                  iconColor: const Color(0xFFFF8A4C),
                  title: 'Music player',
                  subtitle: 'Open the music player as a separate app',
                  value: _musicPlayerOn,
                  onChanged: _onMusicPlayerChanged,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'Notifications',
              surface: surface,
              children: [
                _SettingsToggle(
                  icon: Icons.notifications_active_rounded,
                  iconColor: const Color(0xFF007A55),
                  title: 'Budget alerts',
                  subtitle: 'Warn when you are close to your limit',
                  value: settings.budgetAlerts,
                  onChanged: (v) => _updateSettings(
                    (current) => current.copyWith(budgetAlerts: v),
                  ),
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsToggle(
                  icon: Icons.receipt_long_rounded,
                  iconColor: _primary,
                  title: 'Transaction reminders',
                  subtitle: 'Nudge you to log daily spending',
                  value: settings.transactionReminders,
                  onChanged: (v) => _updateSettings(
                    (current) => current.copyWith(transactionReminders: v),
                  ),
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsToggle(
                  icon: Icons.insights_rounded,
                  iconColor: const Color(0xFF8A3DB8),
                  title: 'Weekly report',
                  subtitle: 'Summary email every Sunday',
                  value: settings.weeklyReport,
                  isPremium: true,
                  onChanged: (v) => _onWeeklyReportChanged(v, settings),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'Preferences',
              surface: surface,
              children: [
                _SettingsLink(
                  icon: Icons.attach_money_rounded,
                  iconColor: const Color(0xFF007A55),
                  title: 'Currency',
                  subtitle: currencyDisplayFromCode(settings.currencyCode),
                  onTap: () => _pickCurrency(settings.currencyCode),
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsLink(
                  icon: Icons.category_rounded,
                  iconColor: const Color(0xFFC65B2E),
                  title: 'Manage categories',
                  subtitle: 'Food, bills, fun, and more',
                  isPremium: true,
                  onTap: () => _openPremium('Manage categories'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'Security',
              surface: surface,
              children: [
                _SettingsToggle(
                  icon: Icons.lock_rounded,
                  iconColor: const Color(0xFF2036BD),
                  title: 'App lock',
                  subtitle: AppLock.instance.isEnabled
                      ? 'PIN, pattern, or biometrics required after leaving'
                      : 'Set a PIN or pattern to lock the app',
                  value: AppLock.instance.isEnabled,
                  onChanged: _onAppLockChanged,
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsToggle(
                  icon: Icons.fingerprint_rounded,
                  iconColor: const Color(0xFF2036BD),
                  title: 'Biometric unlock',
                  subtitle: 'Use fingerprint or face already on this phone',
                  value: AppLock.instance.biometricEnabled,
                  onChanged: _onBiometricChanged,
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsLink(
                  icon: Icons.pin_rounded,
                  iconColor: const Color(0xFF60616D),
                  title: AppLock.instance.pinSet ? 'Change PIN' : 'Set PIN',
                  subtitle: '4-digit passcode',
                  onTap: _changePin,
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsLink(
                  icon: Icons.pattern_rounded,
                  iconColor: const Color(0xFF60616D),
                  title: AppLock.instance.patternSet
                      ? 'Change pattern'
                      : 'Set pattern',
                  subtitle: 'Draw a lock pattern',
                  onTap: _changePattern,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'Data & support',
              surface: surface,
              children: [
                _SettingsLink(
                  icon: Icons.file_download_outlined,
                  iconColor: _primary,
                  title: 'Export data',
                  subtitle: 'Download CSV of transactions',
                  isPremium: true,
                  onTap: () => _openPremium('Export data'),
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsLink(
                  icon: Icons.cloud_upload_outlined,
                  iconColor: const Color(0xFF00639A),
                  title: 'Backup & sync',
                  subtitle: 'Keep data safe across devices',
                  isPremium: true,
                  onTap: () => _openPremium('Backup & sync'),
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsLink(
                  icon: Icons.help_outline_rounded,
                  iconColor: const Color(0xFF60616D),
                  title: 'Help center',
                  subtitle: 'FAQs and contact support',
                  onTap: () => _showSnack('Help center coming soon'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'About',
              surface: surface,
              children: [
                _SettingsLink(
                  icon: Icons.favorite_outline_rounded,
                  iconColor: const Color(0xFF60BB46),
                  title: 'Support me',
                  subtitle: 'Buy the developer a coffee via eSewa',
                  onTap: () => SupportMe.open(context),
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsLink(
                  icon: Icons.info_outline_rounded,
                  iconColor: _muted,
                  title: 'App version',
                  subtitle: '1.0.0',
                  showChevron: false,
                  onTap: () {},
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsLink(
                  icon: Icons.privacy_tip_outlined,
                  iconColor: _muted,
                  title: 'Privacy policy',
                  onTap: () => _showSnack('Privacy policy coming soon'),
                ),
                _SettingsDivider(isDark: isDark),
                _SettingsLink(
                  icon: Icons.description_outlined,
                  iconColor: _muted,
                  title: 'Terms of service',
                  onTap: () => _showSnack('Terms coming soon'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => _showSnack('Signed out'),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text(
                  'Sign out',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFBA1A1A),
                  side: const BorderSide(color: Color(0xFFFFDAD6)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onAppLockChanged(bool enabled) async {
    if (enabled) {
      await LockSetup.enable(context);
      return;
    }
    final verified = await LockSetup.verify(context);
    if (verified) await AppLock.instance.disable();
  }

  Future<void> _onBiometricChanged(bool enabled) async {
    if (!enabled) {
      await AppLock.instance.setBiometric(false);
      return;
    }
    if (!AppLock.instance.isEnabled) {
      final setup = await LockSetup.enable(context);
      if (!setup) return;
    }
    if (!await AppLock.instance.canUseBiometrics()) {
      if (mounted) {
        _showSnack('No fingerprint or face unlock is set up on this phone.');
      }
      return;
    }
    final ok = await AppLock.instance.authenticateBiometric(
      reason: 'Enable biometric unlock',
    );
    if (ok) await AppLock.instance.setBiometric(true);
  }

  Future<void> _changePin() async {
    if (AppLock.instance.isEnabled) {
      final verified = await LockSetup.verify(context);
      if (!verified) return;
    }
    if (!mounted) return;
    await LockSetup.setPin(context);
  }

  Future<void> _changePattern() async {
    if (AppLock.instance.isEnabled) {
      final verified = await LockSetup.verify(context);
      if (!verified) return;
    }
    if (!mounted) return;
    await LockSetup.setPattern(context);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.email,
    required this.onEdit,
  });

  final String name;
  final String email;
  final VoidCallback onEdit;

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
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 64,
                height: 64,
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
                  size: 34,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: _primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name.isNotEmpty)
                  Text(
                    name,
                    style: TextStyle(
                      color: isDark ? Colors.white : _text,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (email.isNotEmpty) ...[
                  if (name.isNotEmpty) const SizedBox(height: 3),
                  Text(
                    email,
                    style: TextStyle(
                      color: isDark ? const Color(0xFF9EA0AB) : _muted,
                      fontSize: 13,
                    ),
                  ),
                ],
                if (name.isEmpty && email.isEmpty)
                  Text(
                    'Add your name',
                    style: TextStyle(
                      color: isDark ? const Color(0xFF9EA0AB) : _muted,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: Icon(
              Icons.edit_outlined,
              color: isDark ? const Color(0xFFBBC3FF) : _primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.surface,
    required this.children,
  });

  final String title;
  final Color surface;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              color: isDark ? const Color(0xFF9EA0AB) : _muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isDark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsToggle extends StatelessWidget {
  const _SettingsToggle({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.isPremium = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SwitchListTile.adaptive(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      secondary: _SettingsIcon(icon: icon, color: iconColor),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: isDark ? Colors.white : _text,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isPremium) const _PremiumBadge(),
        ],
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: isDark ? const Color(0xFF9EA0AB) : _muted,
          fontSize: 12,
        ),
      ),
      value: value,
      activeTrackColor: _primary.withValues(alpha: 0.45),
      activeThumbColor: _primary,
      onChanged: onChanged,
    );
  }
}

class _SettingsLink extends StatelessWidget {
  const _SettingsLink({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.showChevron = true,
    this.isPremium = false,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final bool showChevron;
  final bool isPremium;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      minTileHeight: 56,
      leading: _SettingsIcon(icon: icon, color: iconColor),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: isDark ? Colors.white : _text,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isPremium) const _PremiumBadge(),
        ],
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(
                color: isDark ? const Color(0xFF9EA0AB) : _muted,
                fontSize: 12,
              ),
            ),
      trailing: showChevron
          ? Icon(
              Icons.chevron_right_rounded,
              color: isDark ? const Color(0xFF9EA0AB) : _muted,
            )
          : null,
      onTap: onTap,
    );
  }
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

class _PremiumBadge extends StatelessWidget {
  const _PremiumBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFD54F), Color(0xFFD4A017)],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'PLUS',
        style: TextStyle(
          color: Color(0xFF3E2E00),
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 66),
      child: Divider(
        height: 1,
        color: isDark ? const Color(0xFF2E3136) : const Color(0xFFE9EAEB),
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.initialName,
    required this.initialEmail,
  });

  final String initialName;
  final String initialEmail;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormSheetShell(
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FormSheetHandle(),
              const SizedBox(height: 20),
              const Text(
                'Edit profile',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration('Display name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                decoration: _fieldDecoration('Email'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    (
                      _nameController.text.trim(),
                      _emailController.text.trim(),
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Save changes',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF3F4F5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _primary, width: 1.5),
      ),
    );
  }
}

class _OptionSheet extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<String> options;
  final String selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 30),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD9DADB),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            ...options.map(
              (option) => ListTile(
                minTileHeight: 52,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                title: Text(option),
                trailing: option == selected
                    ? const Icon(Icons.check_rounded, color: _primary)
                    : null,
                onTap: () => Navigator.pop(context, option),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
