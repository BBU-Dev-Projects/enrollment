import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';
import '../providers/language_provider.dart';
import 'flag_icon.dart';

/// Language names stay in their own script so either reader can find theirs.
const _languages = [
  (code: 'km', short: 'ខ្មែរ', name: 'ខ្មែរ', english: 'Khmer'),
  (code: 'en', short: 'EN', name: 'English', english: 'English'),
];

String currentLanguageName(BuildContext context) {
  final code = Localizations.localeOf(context).languageCode;
  return _languages.firstWhere((l) => l.code == code).name;
}

/// Flag of the language the app is showing now.
class CurrentLanguageFlag extends StatelessWidget {
  final double width;

  const CurrentLanguageFlag({super.key, this.width = 20});

  @override
  Widget build(BuildContext context) => FlagIcon(
    language: Localizations.localeOf(context).languageCode,
    width: width,
  );
}

/// Khmer / English flag toggle for page headers. One tap switches.
///
/// Narrow phones and enlarged text get a single flag button instead, so the
/// user's name keeps room in the header.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final current = Localizations.localeOf(context).languageCode;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    if (MediaQuery.sizeOf(context).width < 360 * scale) {
      final next = _languages.firstWhere((l) => l.code != current);
      return IconButton(
        key: const ValueKey('language-switch'),
        tooltip: '${context.tr('Change language')} · ${next.name}',
        onPressed: () =>
            context.read<LanguageProvider>().setLanguage(next.code),
        icon: FlagIcon(language: current, width: 26),
      );
    }
    return Tooltip(
      message: context.tr('Change language'),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: Container(
          key: const ValueKey('language-switch'),
          height: 36,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final language in _languages)
                _Segment(
                  key: ValueKey('language-${language.code}'),
                  code: language.code,
                  semanticsLabel: language.name,
                  selected: language.code == current,
                  onTap: () => context.read<LanguageProvider>().setLanguage(
                    language.code,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String code;
  final String semanticsLabel;
  final bool selected;
  final VoidCallback onTap;

  const _Segment({
    super.key,
    required this.code,
    required this.semanticsLabel,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: semanticsLabel,
    excludeSemantics: true,
    child: Material(
      color: selected ? Colors.white : Colors.transparent,
      elevation: selected ? 1 : 0,
      shadowColor: const Color(0x33000000),
      shape: StadiumBorder(
        side: BorderSide(color: selected ? AppColors.line : Colors.transparent),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: selected ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Center(
            widthFactor: 1,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: selected ? 1 : 0.45,
              child: FlagIcon(language: code, width: 22),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Bottom sheet used from the profile page.
Future<void> showLanguageSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  backgroundColor: Colors.white,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (sheetContext) {
    final current = Localizations.localeOf(sheetContext).languageCode;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                child: Text(
                  sheetContext.tr('Choose language'),
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final language in _languages) ...[
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: language.code == current
                          ? AppColors.ink
                          : AppColors.line,
                    ),
                  ),
                  tileColor: language.code == current
                      ? AppColors.selected
                      : Colors.white,
                  leading: FlagIcon(language: language.code, width: 36),
                  title: Text(
                    language.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: language.name == language.english
                      ? null
                      : Text(language.english),
                  trailing: language.code == current
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.ink,
                        )
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.read<LanguageProvider>().setLanguage(language.code);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  },
);
