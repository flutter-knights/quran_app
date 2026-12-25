import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class ReadFirst extends StatefulWidget {
  const ReadFirst({super.key, required this.child});

  final Widget child;

  @override
  State<ReadFirst> createState() => _ReadFirstState();
}

class _ReadFirstState extends State<ReadFirst> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.findRenderObject()?.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
