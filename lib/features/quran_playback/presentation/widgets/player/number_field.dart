import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/features/quran_playback/domain/services/playback_range_validator.dart';

class NumberField extends StatefulWidget {
  const NumberField({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final int value;
  final String label;
  final ValueChanged<int> onChanged;

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_focus.hasFocus) _show();
  }

  @override
  void didUpdateWidget(NumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus) _show();
  }

  void _show() => _text.text = widget.value.toLocalized(context);

  void _onFocus() {
    setState(() {});
    if (_focus.hasFocus) {
      _text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.text.length,
      );
      return;
    }
    final typed = PlaybackRangeValidator.parseCounter(_text.text);
    if (typed != null && typed != widget.value) widget.onChanged(typed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_focus.hasFocus) _show();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: TextRole.screenTitle.maxScale);
    return Semantics(
      label: widget.label,
      child: Container(
        constraints: BoxConstraints(
          minWidth: scaler.scale(AppSpace.target + 4),
          maxWidth: scaler.scale(AppSpace.target + 4),
          minHeight: AppSpace.target,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.sunken,
          borderRadius: BorderRadius.circular(AppRadius.r2),
          border: Border.all(
            color: _focus.hasFocus ? c.ink : c.lineStrong,
            width: _focus.hasFocus ? 2 : 1.5,
          ),
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: TextRole.screenTitle.maxScale,
          child: TextField(
            controller: _text,
            focusNode: _focus,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹]')),
              LengthLimitingTextInputFormatter(3),
            ],
            style: TextRole.screenTitle.style.copyWith(color: c.ink),
            onTapOutside: (_) => _focus.unfocus(),
            decoration: const InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ),
    );
  }
}
