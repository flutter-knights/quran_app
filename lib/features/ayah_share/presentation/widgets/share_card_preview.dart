import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';

const _emptyAspect = 350 / 190;

double _pngAspectRatio(Uint8List png) {
  final header = ByteData.sublistView(png);
  return header.getUint32(16) / header.getUint32(20);
}

class ShareCardPreview extends StatefulWidget {
  const ShareCardPreview({
    super.key,
    required this.bytes,
    required this.paper,
    required this.semanticLabel,
  });

  final Uint8List? bytes;
  final MushafPaper paper;
  final String semanticLabel;

  @override
  State<ShareCardPreview> createState() => _ShareCardPreviewState();
}

class _ShareCardPreviewState extends State<ShareCardPreview> {
  int? _cacheWidth;

  void _evict(Uint8List? bytes) {
    final width = _cacheWidth;
    if (bytes == null || width == null) return;
    ResizeImage(MemoryImage(bytes), width: width).evict();
  }

  @override
  void didUpdateWidget(ShareCardPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bytes != widget.bytes) _evict(oldWidget.bytes);
  }

  @override
  void dispose() {
    _evict(widget.bytes);
    super.dispose();
  }

  Widget _image(Uint8List bytes) => LayoutBuilder(
    builder: (context, constraints) {
      final cacheWidth =
          (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
              .round();
      _cacheWidth = cacheWidth;
      return Image.memory(
        bytes,
        key: const ValueKey('share-preview-image'),
        gaplessPlayback: true,
        fit: BoxFit.fill,
        cacheWidth: cacheWidth,
        semanticLabel: widget.semanticLabel,
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final bytes = widget.bytes;
    return AspectRatio(
      aspectRatio: bytes == null ? _emptyAspect : _pngAspectRatio(bytes),
      child: Container(
        color: widget.paper.colors.background,
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: context.furqan.lineStrong),
        ),
        child: bytes == null ? const _Empty() : _image(bytes),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => const AppSkeleton(
    child: Padding(
      padding: EdgeInsets.all(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FractionallySizedBox(
            widthFactor: .4,
            alignment: AlignmentDirectional.centerStart,
            child: Bone(height: 16),
          ),
          Column(spacing: 12, children: [Bone(height: 16), Bone(height: 16)]),
          FractionallySizedBox(
            widthFactor: .3,
            alignment: AlignmentDirectional.centerStart,
            child: Bone(height: 12),
          ),
        ],
      ),
    ),
  );
}
