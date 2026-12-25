import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../config/router/app_router.dart';
import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/di/service_locator.dart';
import '../../../../../core/errors/failure.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/controls/app_button.dart';
import '../../../../../core/widgets/controls/app_row.dart';
import '../../../../../core/widgets/icons/app_icon.dart';
import '../../../../../core/widgets/layout/app_sheet.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../../../../generated/l10n.dart';
import '../../../../ahadith/domain/usecases/get_hadith_by_number.dart';
import '../../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../../../surah/presentation/utils/mushaf_args.dart';
import '../../../domain/entities/dhikr.dart';
import '../../utils/adhkar_labels.dart';
import '../../utils/dhikr_export.dart';
import 'role_row.dart';

class SourceSheet extends StatefulWidget {
  const SourceSheet({super.key, required this.dhikr});

  final Dhikr dhikr;

  static Future<void> show(BuildContext context, Dhikr dhikr) =>
      showAppSheet<void>(context, builder: (_) => SourceSheet(dhikr: dhikr));

  @override
  State<SourceSheet> createState() => _SourceSheetState();
}

class _SourceSheetState extends State<SourceSheet> {
  bool _copied = false;
  bool _shareFailed = false;

  Future<void> _copy() async {
    await copyDhikr(context, widget.dhikr);
    if (mounted) setState(() => _copied = true);
  }

  Future<void> _share() async {
    if (_shareFailed) setState(() => _shareFailed = false);
    final opened = await shareDhikr(context, widget.dhikr);
    if (mounted && !opened) setState(() => _shareFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final dhikr = widget.dhikr;
    final rows = [
      for (final passage in dhikr.passages)
        RoleRow(
          role: s.adhkar_roleVerse,
          label: passageLabel(context, passage),
          onTap: () => context.push(
            AppRouter.mushafPath,
            extra: MushafArgs.focus(
              AyahIdentifier(
                surah: passage.first.surah,
                ayah: passage.first.ayah,
              ),
            ),
          ),
        ),
      for (final (role, ref) in [
        (s.adhkar_roleHadith, dhikr.source),
        (s.adhkar_roleWording, dhikr.wording),
        (s.adhkar_roleVirtue, dhikr.virtue?.source),
      ])
        if (ref != null) _HadithRow(role: role, ref: ref),
    ];
    final buttons = [
      AppButton(
        _copied ? s.adhkar_copied : s.adhkar_copyDhikr,
        small: true,
        expand: true,
        kind: AppButtonKind.tonal,
        icon: _copied ? AppIcons.check : AppIcons.copy,
        onPressed: _copy,
      ),
      AppButton(
        S.of(context).share,
        small: true,
        expand: true,
        kind: AppButtonKind.tonal,
        icon: AppIcons.share,
        onPressed: _share,
      ),
    ];
    return AppSheet(
      title: s.adhkar_source,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              10,
            ),
            child: AppText(
              dhikr.title.of(context.langCode),
              color: context.furqan.ink2,
            ),
          ),
          const RowDivider(),
          RowGroup(children: rows),
          const RowDivider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              14,
              AppSpace.gutter,
              8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                if (rows.length > dhikr.passages.length)
                  AppText(
                    s.adhkar_needsInternet,
                    role: TextRole.caption,
                    color: context.furqan.ink2,
                  ),
                if (context.largeText)
                  Column(spacing: 8, children: buttons)
                else
                  Row(
                    spacing: 8,
                    children: [
                      for (final button in buttons) Expanded(child: button),
                    ],
                  ),
                if (_shareFailed)
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: AppText(
                      S.of(context).share_failed,
                      role: TextRole.caption,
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

class _HadithRow extends StatefulWidget {
  const _HadithRow({required this.role, required this.ref});

  final String role;
  final HadithRef ref;

  @override
  State<_HadithRow> createState() => _HadithRowState();
}

class _HadithRowState extends State<_HadithRow> {
  bool _loading = false;
  String? _error;

  Future<void> _open() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final HadithRef(:bookSlug, :number) = widget.ref;
    final result = await sl<GetHadithByNumber>()(
      bookSlug: bookSlug,
      hadithNumber: number,
    );
    if (!mounted) return;
    final s = PendingS.of(context);
    setState(() {
      _loading = false;
      _error = result.fold(
        (failure) => failure is NetworkFailure
            ? s.adhkar_hadithOffline
            : failure.message,
        (hadith) => hadith == null ? s.adhkar_hadithMissing : null,
      );
    });
    if (ModalRoute.of(context)?.isCurrent != true) return;
    result.fold((_) {}, (hadith) {
      if (hadith == null) return;
      context.push(
        AppRouter.hadithPath,
        extra: (hadith: hadith, bookSlug: bookSlug),
      );
    });
  }

  @override
  Widget build(BuildContext context) => RoleRow(
    role: widget.role,
    label: hadithLabel(context, widget.ref),
    loading: _loading,
    error: _error,
    onTap: _open,
  );
}
