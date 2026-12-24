import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/design/action_buttons_row.dart';
import '../../../../../generated/l10n.dart';
import '../../../domain/entities/dhikr.dart';
import '../../cubit/adhkar_prefs_cubit.dart';
import '../../utils/adhkar_labels.dart';

class DhikrActions extends StatefulWidget {
  const DhikrActions({super.key, required this.dhikr, this.withSave = false});

  final Dhikr dhikr;
  final bool withSave;

  @override
  State<DhikrActions> createState() => _DhikrActionsState();
}

class _DhikrActionsState extends State<DhikrActions> {
  bool _copied = false;

  @override
  void didUpdateWidget(DhikrActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dhikr.id != widget.dhikr.id) _copied = false;
  }

  Future<void> _copy() async {
    await Clipboard.setData(
      ClipboardData(text: dhikrShareText(context, widget.dhikr)),
    );
    if (mounted) setState(() => _copied = true);
  }

  Future<void> _share() async {
    try {
      await SharePlus.instance.share(
        ShareParams(text: dhikrShareText(context, widget.dhikr)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context).share_failed, style: TS.regular14),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final saved =
        widget.withSave &&
        context.select(
          (AdhkarPrefsCubit c) => c.state.favourites.contains(widget.dhikr.id),
        );
    return ActionButtonsRow(
      children: [
        if (widget.withSave)
          Semantics(
            selected: saved,
            child: ActionBtn(
              icon: HugeIcon(
                icon: saved
                    ? HugeIcons.strokeRoundedHeartCheck
                    : HugeIcons.strokeRoundedFavourite,
                size: 18,
              ),
              label: saved ? s.adhkar_saved : s.adhkar_save,
              onPressed: () => context.read<AdhkarPrefsCubit>().toggleFavourite(
                widget.dhikr.id,
              ),
            ),
          ),
        ActionBtn(
          icon: const HugeIcon(icon: HugeIcons.strokeRoundedShare08, size: 18),
          label: S.of(context).share,
          onPressed: _share,
        ),
        ActionBtn(
          icon: HugeIcon(
            icon: _copied
                ? HugeIcons.strokeRoundedTick02
                : HugeIcons.strokeRoundedCopy01,
            size: 18,
          ),
          label: _copied ? s.adhkar_copied : s.adhkar_copy,
          onPressed: _copy,
        ),
      ],
    );
  }
}
