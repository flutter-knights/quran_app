import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/ayah_share_sheet.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/places_sheet.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/places_view.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/rename_field.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_actions.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/widgets/continue_block.dart';

class PlacesTab extends StatelessWidget {
  const PlacesTab({super.key, this.now = DateTime.now});

  final DateTime Function() now;

  void _open(BuildContext context, Place place) =>
      context.push(AppRouter.mushafPath, extra: MushafArgs.focus(place.ayah));

  Future<void> _rename(BuildContext context, FasilSlot slot) async {
    final voice = snackVoice(context);
    final name = await showRenameDialog(
      context,
      slot: slot,
      name: markerName(context, context.read<FasilCubit>().state, slot),
    );
    if (name != null && context.mounted) {
      await renameMarker(context, slot, name, voice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final failed =
        context.select((FasilCubit c) => c.state.loadFailed) ||
        context.select((SavedAyatCubit c) => c.state.loadFailed);
    return PlacesView(
      key: const PageStorageKey('places-tab'),
      primary: true,
      now: now,
      header: ContinueBlock(lines: false, showTime: true, quiet: failed),
      onOpen: (place) => _open(context, place),
      markerOptions: (slot, place) => markerOptions(
        context,
        place: place,
        onOpen: (place) => _open(context, place),
        onRename: () => _rename(context, slot),
        onRemove: () => clearMarker(context, slot, snackVoice(context)),
      ),
      savedOptions: (place) => savedOptions(
        context,
        onShare: () => AyahShareSheet.show(context, ayah: place.ayah),
        onRemove: () => removeSaved(context, place, snackVoice(context)),
      ),
    );
  }
}
