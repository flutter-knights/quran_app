import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/dhikr.dart';
import 'adhkar_labels.dart';

Future<void> copyDhikr(BuildContext context, Dhikr dhikr) async =>
    Clipboard.setData(
      ClipboardData(text: await dhikrShareText(context, dhikr)),
    );

Future<bool> shareDhikr(BuildContext context, Dhikr dhikr) async {
  try {
    await SharePlus.instance.share(
      ShareParams(text: await dhikrShareText(context, dhikr)),
    );
    return true;
  } catch (_) {
    return false;
  }
}
