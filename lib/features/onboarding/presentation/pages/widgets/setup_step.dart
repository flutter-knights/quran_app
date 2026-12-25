import 'package:flutter/widgets.dart';
import 'package:quran_app/core/localization/pending_s.dart';

abstract class SetupStep extends StatelessWidget {
  const SetupStep({super.key});

  String lead(PendingS s);

  Widget footer(PendingS s);
}
