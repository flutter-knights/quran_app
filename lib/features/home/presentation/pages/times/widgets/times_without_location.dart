import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/location_actions.dart';
import 'package:quran_app/features/home/presentation/widgets/day_line.dart';

class TimesWithoutLocation extends StatefulWidget {
  const TimesWithoutLocation({super.key});

  @override
  State<TimesWithoutLocation> createState() => _TimesWithoutLocationState();
}

class _TimesWithoutLocationState extends State<TimesWithoutLocation> {
  bool _busy = false;

  Future<void> _find() async {
    setState(() => _busy = true);
    await updateLocation(context);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final issue = context.select((LocationCubit c) => c.state.issue);
    return ListView(
      primary: true,
      padding: const EdgeInsets.only(top: 44, bottom: 24),
      children: [
        DayLine(day: DateTime.now()),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            22,
            AppSpace.gutter,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              AppText(
                issue == LocationIssue.unavailable
                    ? s.place_notFound
                    : s.times_needLocation,
                role: TextRole.title,
                heading: true,
              ),
              AppText(s.times_needLocationBody, color: context.furqan.ink2),
              const SizedBox(height: 6),
              AppButton(
                findLocationLabel(s, issue),
                icon: AppIcons.location,
                expand: true,
                loading: _busy,
                onPressed: _find,
              ),
              AppButton(
                s.place_choose,
                kind: AppButtonKind.outline,
                expand: true,
                onPressed: () => context.push(AppRouter.cityPath),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
