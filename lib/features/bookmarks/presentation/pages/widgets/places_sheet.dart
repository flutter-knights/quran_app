import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/ayah_share_sheet.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/places_view.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/rename_field.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/enum_localization.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_actions.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';

class PlacesSheet extends StatefulWidget {
  const PlacesSheet({super.key, required this.onOpen, this.onBack});

  final ValueChanged<Place> onOpen;
  final VoidCallback? onBack;

  static Future<Place?> show(BuildContext context) => showAppSheet(
    context,
    builder: (context) =>
        PlacesSheet(onOpen: (place) => Navigator.pop(context, place)),
  );

  @override
  State<PlacesSheet> createState() => _PlacesSheetState();
}

class _PlacesSheetState extends State<PlacesSheet> {
  static const _noticeTime = Duration(seconds: 8);

  ({String title, List<PlaceOption> options})? _menu;
  FasilSlot? _renaming;
  ({String message, String action, VoidCallback onAction})? _notice;
  final _name = TextEditingController();
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _name.dispose();
    super.dispose();
  }

  void _say(String message, String action, VoidCallback onAction) {
    if (!mounted) return;
    _timer?.cancel();
    setState(
      () => _notice = (
        message: message,
        action: action,
        onAction: () {
          _hush();
          onAction();
        },
      ),
    );
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _timer = Timer(_noticeTime, _hush);
    }
  }

  void _hush() {
    _timer?.cancel();
    if (mounted) setState(() => _notice = null);
  }

  PlaceVoice get _voice {
    final s = PendingS.of(context);
    return (
      done: (message, undo) => _say(message, s.common_undo, undo),
      failed: (retry, {undoing = false}) => _say(
        undoing ? s.places_notUndone : s.places_notSaved,
        s.common_retry,
        retry,
      ),
    );
  }

  void _list([VoidCallback? then]) {
    setState(() {
      _menu = null;
      _renaming = null;
    });
    then?.call();
  }

  void _apply(String name) {
    final slot = _renaming!;
    _list(() => renameMarker(context, slot, name, _voice));
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final menu = _menu;
    final renaming = _renaming;
    final notice = _notice;
    final (title, body) = renaming != null
        ? (
            s.places_renameNamed(renaming.localized(context)),
            Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      RenameField(
                        controller: _name,
                        slot: renaming,
                        onDone: _apply,
                      ),
                      AppButton(
                        s.places_apply,
                        key: const ValueKey('rename-apply'),
                        onPressed: () => _apply(_name.text),
                      ),
                    ],
                  ),
                )
                as Widget,
          )
        : menu != null
        ? (
            menu.title,
            RowGroup(
                  children: [
                    for (final option in menu.options)
                      AppRow(
                        key: ValueKey('place-${option.key}'),
                        title: option.label,
                        icon: option.icon,
                        onTap: option.onTap,
                      ),
                  ],
                )
                as Widget,
          )
        : (s.menu_places, _places(context));
    final inner = menu != null || renaming != null;
    final onBack = inner ? _list : widget.onBack;
    final sheet = AppSheet(
      title: title,
      scrolls: inner,
      onBack: onBack,
      footer: notice == null
          ? null
          : Semantics(
              liveRegion: true,
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: AppText(notice.message, role: TextRole.caption),
                  ),
                  AppButton(
                    notice.action,
                    key: const ValueKey('places-undo'),
                    kind: AppButtonKind.text,
                    small: true,
                    onPressed: notice.onAction,
                  ),
                ],
              ),
            ),
      child: body,
    );
    return BackButtonListener(
      onBackButtonPressed: () async {
        onBack?.call();
        return onBack != null;
      },
      child: sheet,
    );
  }

  Widget _places(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .7 - 80,
    child: PlacesView(
      onOpen: widget.onOpen,
      onOptions: (title, options) =>
          setState(() => _menu = (title: title, options: options)),
      markerOptions: (slot, place) => markerOptions(
        context,
        place: place,
        onOpen: widget.onOpen,
        onRename: () => setState(() {
          _menu = null;
          _renaming = slot;
          _name.text = markerName(
            context,
            context.read<FasilCubit>().state,
            slot,
          );
        }),
        onRemove: () => _list(() => clearMarker(context, slot, _voice)),
      ),
      savedOptions: (place) => savedOptions(
        context,
        onShare: () {
          final navigator = Navigator.of(context)..pop();
          AyahShareSheet.show(navigator.context, ayah: place.ayah);
        },
        onRemove: () => _list(() => removeSaved(context, place, _voice)),
      ),
    ),
  );
}

List<PlaceOption> markerOptions(
  BuildContext context, {
  required Place? place,
  required ValueChanged<Place> onOpen,
  required VoidCallback onRename,
  required VoidCallback onRemove,
}) {
  final s = PendingS.of(context);
  return [
    if (place != null)
      (
        label: s.menu_go,
        icon: AppIcons.forward,
        onTap: () => onOpen(place),
        key: 'go',
      ),
    (
      label: s.places_rename,
      icon: AppIcons.edit,
      onTap: onRename,
      key: 'rename',
    ),
    if (place != null)
      (
        label: s.places_remove,
        icon: AppIcons.delete,
        onTap: onRemove,
        key: 'remove',
      ),
  ];
}

List<PlaceOption> savedOptions(
  BuildContext context, {
  required VoidCallback onShare,
  required VoidCallback onRemove,
}) {
  final s = PendingS.of(context);
  return [
    (label: s.reader_share, icon: AppIcons.share, onTap: onShare, key: 'share'),
    (
      label: s.places_remove,
      icon: AppIcons.delete,
      onTap: onRemove,
      key: 'remove',
    ),
  ];
}
