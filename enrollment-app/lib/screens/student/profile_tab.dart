import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/language_switch.dart';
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

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final hasPhone = user.phone?.trim().isNotEmpty == true;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.line),
                ),
                child: UserAvatar(
                  name: user.name,
                  url: user.profileImageUrl,
                  radius: 44,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              user.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall?.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 28),
            _heading(context.tr('Account')),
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
                    value: hasPhone
                        ? user.phone!.trim()
                        : context.tr('Not added'),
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
                    icon: Icons.person_outline_rounded,
                    label: context.tr('Edit profile'),
                    onTap: () => _editProfile(context),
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
            OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text(context.tr('Log out')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                backgroundColor: AppColors.error.withValues(alpha: 0.03),
                side: BorderSide(
                  color: AppColors.error.withValues(alpha: 0.15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String label) => Text(
    label,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.muted,
    ),
  );

  Widget _icon(IconData icon) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, size: 20, color: AppColors.ink),
  );

  Widget _detail({
    required IconData icon,
    required String label,
    required String value,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    leading: _icon(icon),
    title: Text(
      label,
      style: const TextStyle(fontSize: 12, color: AppColors.muted),
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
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
  }) => ListTile(
    key: key,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    leading: _icon(icon),
    title: Text(
      label,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (valueLeading != null) ...[valueLeading, const SizedBox(width: 8)],
        if (value != null) ...[
          Text(
            value,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(width: 4),
        ],
        const Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: AppColors.muted,
        ),
      ],
    ),
    onTap: onTap,
  );
}
