import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class BottomAnchored extends StatelessWidget {
  const BottomAnchored({
    super.key,
    required this.top,
    required this.bottom,
    required this.footer,
  });

  final Widget top;
  final Widget bottom;
  final Widget footer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: LayoutBuilder(
          builder: (_, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [top, bottom],
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          12,
          AppSpace.gutter,
          AppSpace.s1,
        ),
        child: footer,
      ),
    ],
  );
}
