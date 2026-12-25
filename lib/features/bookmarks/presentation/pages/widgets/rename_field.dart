import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/feedback/app_dialog.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/enum_localization.dart';

Future<String?> showRenameDialog(
  BuildContext context, {
  required FasilSlot slot,
  required String name,
}) {
  final controller = TextEditingController(text: name);
  return showDialog<String>(
    context: context,
    builder: (context) {
      final s = PendingS.of(context);
      return AppDialog(
        title: s.places_renameNamed(slot.localized(context)),
        content: RenameField(
          controller: controller,
          slot: slot,
          onDone: (name) => Navigator.pop(context, name),
        ),
        actions: [
          AppButton(
            s.common_cancel,
            kind: AppButtonKind.tonal,
            onPressed: () => Navigator.pop(context),
          ),
          AppButton(
            s.places_apply,
            key: const ValueKey('rename-apply'),
            onPressed: () => Navigator.pop(context, controller.text),
          ),
        ],
      );
    },
  );
}

class RenameField extends StatelessWidget {
  const RenameField({
    super.key,
    required this.controller,
    required this.slot,
    required this.onDone,
  });

  final TextEditingController controller;
  final FasilSlot slot;
  final ValueChanged<String> onDone;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          label: s.places_nameField,
          child: TextField(
            key: const ValueKey('rename-field'),
            controller: controller,
            autofocus: true,
            style: AppType.body.copyWith(color: context.furqan.ink),
            textInputAction: TextInputAction.done,
            onSubmitted: onDone,
            decoration: InputDecoration(
              suffixIcon: ListenableBuilder(
                listenable: controller,
                builder: (_, _) => controller.text.isEmpty
                    ? const SizedBox(width: 6)
                    : AppIconButton(
                        AppIcons.close,
                        label: s.common_clear,
                        onPressed: controller.clear,
                      ),
              ),
            ),
          ),
        ),
        AppText(
          s.places_emptyName(slot.localized(context)),
          role: TextRole.caption,
          color: context.furqan.ink2,
        ),
      ],
    );
  }
}
