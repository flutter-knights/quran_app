import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/router/app_router.dart';
import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/di/dependency_injection.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/design/directional_icons.dart';
import '../../../../ahadith/domain/usecases/get_hadith_by_number.dart';
import '../../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../../../surah/presentation/utils/mushaf_args.dart';
import '../../../domain/entities/dhikr.dart';
import '../../utils/adhkar_labels.dart';
import 'dhikr_actions.dart';

class SourceSheet extends StatelessWidget {
  const SourceSheet({super.key, required this.dhikr});

  final Dhikr dhikr;

  static Future<void> show(BuildContext context, Dhikr dhikr) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.colorScheme.surface,
        builder: (_) => SourceSheet(dhikr: dhikr),
      );

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(s.adhkar_source, style: TS.bold20),
            ),
            const SizedBox(height: 8),
            for (final passage in dhikr.passages)
              _SourceRow(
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
            const SizedBox(height: 16),
            DhikrActions(dhikr: dhikr),
          ],
        ),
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
    final missing = PendingS.of(context).adhkar_hadithMissing;
    setState(() {
      _loading = false;
      _error = result.fold(
        (failure) => failure.message,
        (hadith) => hadith == null ? missing : null,
      );
    });
    result.fold((_) {}, (hadith) {
      if (hadith == null) return;
      context.push(
        AppRouter.hadithPath,
        extra: (hadith: hadith, bookSlug: bookSlug),
      );
    });
  }

  @override
  Widget build(BuildContext context) => _SourceRow(
    role: widget.role,
    label: hadithLabel(context, widget.ref),
    loading: _loading,
    error: _error,
    onTap: _open,
  );
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.role,
    required this.label,
    required this.onTap,
    this.loading = false,
    this.error,
  });

  final String role;
  final String label;
  final VoidCallback onTap;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role,
                        style: TS.regular12.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        label,
                        style: TS.semi16.copyWith(color: scheme.onSurface),
                      ),
                      if (error case final error?)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
                            style: TS.regular14.copyWith(color: scheme.error),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (loading)
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.secondary,
                  ),
                )
              else
                HugeIcon(
                  icon: error == null
                      ? forwardArrowIcon(context)
                      : HugeIcons.strokeRoundedRefresh,
                  color: scheme.onSurfaceVariant,
                  size: 18,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
