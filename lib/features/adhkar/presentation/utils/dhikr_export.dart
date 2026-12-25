import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/widgets/feedback/app_snack.dart';
import '../../../../generated/l10n.dart';
import '../../domain/entities/dhikr.dart';
import 'adhkar_labels.dart';

Future<void> copyDhikr(BuildContext context, Dhikr dhikr) =>
    Clipboard.setData(ClipboardData(text: dhikrShareText(context, dhikr)));

Future<void> shareDhikr(BuildContext context, Dhikr dhikr) async {
  try {
    await SharePlus.instance.share(
      ShareParams(text: dhikrShareText(context, dhikr)),
    );
  } catch (_) {
    if (context.mounted) showAppSnack(context, S.of(context).share_failed);
  }
}
