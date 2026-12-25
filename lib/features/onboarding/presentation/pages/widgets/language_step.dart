import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/setup_parts.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/setup_step.dart';

class LanguageStep extends SetupStep {
  const LanguageStep({
    super.key,
    required this.arabic,
    required this.onChoose,
    required this.onContinue,
    required this.onSkip,
  });

  final bool arabic;
  final ValueChanged<bool> onChoose;
  final VoidCallback onContinue;
  final VoidCallback onSkip;

  static const _names = {'ar': 'العربية', 'en': 'English'};

  static String nameOf({required bool arabic}) => _names[arabic ? 'ar' : 'en']!;

  @override
  String lead(PendingS s) => s.setup_languageLead;

  @override
  Widget footer(PendingS s) => SetupActions(
    main: (s.setup_continue, onContinue),
    skip: (s.setup_skip, onSkip),
  );

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final phone = View.of(context).platformDispatcher.locale.languageCode;
    return Semantics(
      label: s.setup_language,
      explicitChildNodes: true,
      child: SetupRows(
        note: s.setup_languageNote,
        children: [
          for (final MapEntry(key: code, value: name) in _names.entries)
            Localizations(
              locale: Locale(code),
              delegates: GlobalMaterialLocalizations.delegates,
              child: Directionality(
                textDirection: Directionality.of(context),
                child: RadioRow(
                  title: name,
                  subtitle: code == phone
                      ? PendingS.forLanguage(code).setup_deviceLanguage
                      : PendingS.forLanguage(code).setup_languageMenus,
                  selected: arabic == (code == 'ar'),
                  onTap: () => onChoose(code == 'ar'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
