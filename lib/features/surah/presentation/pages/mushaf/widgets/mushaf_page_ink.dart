import 'package:flutter/material.dart';
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_paper_colors.dart';
import 'package:skeletonizer/skeletonizer.dart';

class MushafPageInk extends StatefulWidget {
  const MushafPageInk({
    super.key,
    required this.page,
    required this.colors,
    this.imageFor = AssetImage.new,
  });

  final int page;
  final MushafPaperColors colors;
  final ImageProvider Function(String path) imageFor;

  @override
  State<MushafPageInk> createState() => _MushafPageInkState();
}

class _MushafPageInkState extends State<MushafPageInk> {
  final _listeners = <(ImageStream, ImageStreamListener)>[];
  final _settled = <int>{};
  List<ImageProvider> _images = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_images.isEmpty) _resolve();
  }

  @override
  void didUpdateWidget(MushafPageInk oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) _resolve();
  }

  void _resolve() {
    _release();
    _images = [
      widget.imageFor(AssetsDir.mushafPage(widget.page)),
      widget.imageFor(AssetsDir.mushafPageAccent(widget.page)),
    ];
    for (final (i, image) in _images.indexed) {
      final stream = image.resolve(createLocalImageConfiguration(context));
      final listener = ImageStreamListener((info, synchronous) {
        info.dispose();
        _settle(i, synchronous);
      }, onError: (_, _) => _settle(i, false));
      _listeners.add((stream, listener));
      stream.addListener(listener);
    }
  }

  void _settle(int index, bool synchronous) {
    if (_settled.add(index) && !synchronous && mounted) setState(() {});
  }

  void _release() {
    for (final (stream, listener) in _listeners) {
      stream.removeListener(listener);
    }
    _listeners.clear();
    _settled.clear();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_settled.length < _images.length) {
      return _PageSkeleton(colors: widget.colors);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final (image, color) in [
          (_images[0], widget.colors.ink),
          (_images[1], widget.colors.accent),
        ])
          Image(
            image: image,
            color: color,
            colorBlendMode: BlendMode.srcIn,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            fit: BoxFit.fill,
          ),
      ],
    );
  }
}

class _PageSkeleton extends StatelessWidget {
  const _PageSkeleton({required this.colors});

  final MushafPaperColors colors;

  @override
  Widget build(BuildContext context) => Skeletonizer(
    key: const ValueKey('page-skeleton'),
    effect: SolidColorEffect(color: colors.ink.withValues(alpha: 0.08)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var line = 0; line < 15; line++)
            FractionallySizedBox(
              widthFactor: 1,
              child: Bone(height: 14, borderRadius: BorderRadius.circular(7)),
            ),
        ],
      ),
    ),
  );
}
