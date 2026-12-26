import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';

class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final bool autofocus;

  static const _longest = 300;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Semantics(
      label: s.common_search,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        autocorrect: false,
        inputFormatters: [LengthLimitingTextInputFormatter(_longest)],
        style: AppType.body.copyWith(color: context.furqan.ink),
        decoration: InputDecoration(
          hintText: hint,
          hintMaxLines: 1,
          constraints: const BoxConstraints(minHeight: 52),
          prefixIcon: const Padding(
            padding: EdgeInsetsDirectional.only(start: 14, end: 10),
            child: AppIcon(AppIcons.search),
          ),
          prefixIconConstraints: const BoxConstraints(minHeight: 48),
          suffixIcon: ListenableBuilder(
            listenable: controller,
            builder: (_, _) => controller.text.isEmpty
                ? const SizedBox(width: 6)
                : AppIconButton(
                    AppIcons.close,
                    label: s.common_clear,
                    onPressed: () {
                      controller.clear();
                      onChanged?.call('');
                    },
                  ),
          ),
          suffixIconConstraints: const BoxConstraints(minHeight: 48),
        ),
      ),
    );
  }
}
