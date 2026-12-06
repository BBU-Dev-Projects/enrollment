import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/language_switch.dart';
import '../../widgets/option_sheet.dart';
import '../../widgets/user_avatar.dart';
import '../profile/change_password_screen.dart';
import '../profile/edit_profile_screen.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  void _editProfile(BuildContext context) {
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const EditProfileScreen()));
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Log out?'),
      message: tr('You can sign in again anytime.'),
      confirmLabel: tr('Log out'),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  String _appearanceName(BuildContext context, ThemeMode mode) =>
      switch (mode) {
        ThemeMode.light => context.tr('Light'),
        ThemeMode.dark => context.tr('Dark'),
        ThemeMode.system => context.tr('System'),
      };

  Future<void> _chooseAppearance(BuildContext context) async {
    final tr = context.translations.tr;
    final provider = context.read<ThemeProvider>();
    final picked = await showOptionSheet<ThemeMode>(
      context,
      title: tr('Appearance'),
      selected: provider.mode,
      options: [
        SheetOption(
          value: ThemeMode.system,
          title: tr('System'),
          leading: const Icon(Icons.brightness_auto_outlined),
        ),
        SheetOption(
          value: ThemeMode.light,
          title: tr('Light'),
          leading: const Icon(Icons.light_mode_outlined),
        ),
        SheetOption(
          value: ThemeMode.dark,
          title: tr('Dark'),
          leading: const Icon(Icons.dark_mode_outlined),
        ),
      ],
    );
    if (picked != null && context.mounted) {
      await provider.setMode(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final appearance = context.watch<ThemeProvider>().mode;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            _hero(context, user),
            const SizedBox(height: 24),
            _heading(context.tr('Account details')),
            const SizedBox(height: 10),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _detail(
                    icon: Icons.mail_outline_rounded,
                    label: context.tr('Email'),
                    value: user.email,
                  ),
                  const Divider(height: 1, indent: 68, endIndent: 16),
                  _detail(
                    icon: Icons.phone_outlined,
                    label: context.tr('Phone'),
                    value: user.phone?.trim().isNotEmpty == true
                        ? user.phone!.trim()
                        : context.tr('Not added'),
                  ),
                  const Divider(height: 1, indent: 68, endIndent: 16),
                  _detail(
                    icon: Icons.person_outline_rounded,
                    label: context.tr('Gender'),
                    value: switch (user.gender) {
                      'male' => context.tr('Male'),
                      'female' => context.tr('Female'),
                      _ => context.tr('Not specified'),
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _heading(context.tr('Settings')),
            const SizedBox(height: 10),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _setting(
                    icon: Icons.contrast_rounded,
                    label: context.tr('Appearance'),
                    value: _appearanceName(context, appearance),
                    onTap: () => _chooseAppearance(context),
                  ),
                  const Divider(height: 1, indent: 68, endIndent: 16),
                  _setting(
                    key: const ValueKey('profile-language'),
                    icon: Icons.translate_rounded,
                    label: context.tr('Language'),
                    value: currentLanguageName(context),
                    valueLeading: const CurrentLanguageFlag(width: 20),
                    onTap: () => showLanguageSheet(context),
                  ),
                  const Divider(height: 1, indent: 68, endIndent: 16),
                  _setting(
                    icon: Icons.lock_outline_rounded,
                    label: context.tr('Change password'),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => const ChangePasswordScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text(context.tr('Log out')),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                minimumSize: const Size.fromHeight(48),
                backgroundColor: AppColors.error.withValues(alpha: 0.04),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: AppColors.error.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, User user) {
    final theme = Theme.of(context);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.background],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -38,
            top: -52,
            child: Container(
              width: 156,
              height: 156,
              decoration: BoxDecoration(
                color: AppColors.ink.withValues(alpha: 0.03),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.line),
                  ),
                  child: UserAvatar(
                    name: user.name,
                    url: user.profileImageUrl,
                    role: user.role,
                    gender: user.gender,
                    radius: 44,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  user.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(fontSize: 22),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () => _editProfile(context),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  icon: const Icon(Icons.person_outline_rounded, size: 18),
                  label: Text(context.tr('Edit profile')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(String label) => Text(
    label,
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.muted,
      letterSpacing: 0.4,
    ),
  );

  Widget _icon(IconData icon) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.surface, AppColors.background],
      ),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.line),
    ),
    child: Icon(icon, size: 19, color: AppColors.ink),
  );

  Widget _detail({
    required IconData icon,
    required String label,
    required String value,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    leading: _icon(icon),
    title: Text(label, style: TextStyle(fontSize: 12, color: AppColors.muted)),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          color: AppColors.ink,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );

  Widget _setting({
    Key? key,
    required IconData icon,
    required String label,
    String? value,
    Widget? valueLeading,
    required VoidCallback onTap,
  }) => InkWell(
    key: key,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _icon(icon),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (valueLeading != null) ...[
                        valueLeading,
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.muted),
        ],
      ),
    ),
  );
}
