import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';
import 'package:quran_app/features/home/presentation/utils/location_actions.dart';
import 'package:quran_app/features/home/presentation/utils/method_wording.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';

Future<void> showLocationSheet(BuildContext context) => showAppSheet(
  context,
  builder: (_) => LocationSheet(
    onChooseCity: () => context.push(AppRouter.cityPath),
    onMethod: () => context.push(AppRouter.methodPath),
  ),
);

class LocationSheet extends StatefulWidget {
  const LocationSheet({
    super.key,
    required this.onChooseCity,
    required this.onMethod,
  });

  final VoidCallback onChooseCity;
  final VoidCallback onMethod;

  @override
  State<LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<LocationSheet> {
  bool _busy = false;
  LocationRequestResult? _result;

  Future<void> _update() async {
    setState(() {
      _busy = true;
      _result = null;
    });
    final result = await context.read<LocationCubit>().requestAndRefresh();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  void _leave(VoidCallback then) {
    Navigator.of(context).pop();
    then();
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final LocationState(:saved, :issue) = context.watch<LocationCubit>().state;
    final cause = locationIssueTitle(s, issue);
    final blocking =
        issue == LocationIssue.blocked || issue == LocationIssue.serviceOff;
    return AppSheet(
      title: s.place_title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              AppSpace.s4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  saved?.fullName(context) ?? s.place_none,
                  role: TextRole.title,
                ),
                AppText(
                  saved == null
                      ? s.times_needLocationBody
                      : [
                          if (saved.byHand) s.place_byHand,
                          s.place_uses,
                        ].join(' · '),
                  role: TextRole.caption,
                  color: c.ink2,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                if (_result == LocationRequestResult.failed ||
                    issue == LocationIssue.unavailable)
                  Notice(
                    title: saved == null
                        ? s.place_notFound
                        : s.place_notFoundKept,
                    tone: NoticeTone.warning,
                  )
                else if (cause != null &&
                    (saved?.byHand != true ||
                        blocking ||
                        _result == LocationRequestResult.notAllowed))
                  Notice(
                    title: cause,
                    icon: AppIcons.location,
                    live: _result == LocationRequestResult.notAllowed,
                  )
                else if (_result == LocationRequestResult.refreshed)
                  Notice(
                    title: s.location_updated,
                    tone: NoticeTone.working,
                    live: true,
                  ),
                AppButton(
                  _busy
                      ? s.place_finding
                      : blocking
                      ? s.place_openSettings
                      : issue == LocationIssue.denied
                      ? s.place_enable
                      : saved == null
                      ? s.place_find
                      : s.place_update,
                  icon: AppIcons.location,
                  expand: true,
                  loading: _busy,
                  onPressed: _update,
                ),
                AppButton(
                  s.place_choose,
                  icon: AppIcons.search,
                  kind: AppButtonKind.outline,
                  expand: true,
                  onPressed: () => _leave(widget.onChooseCity),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const RowDivider(),
          AppRow(
            title: s.place_method,
            subtitle: methodName(context, markAutomatic: true),
            chevron: true,
            onTap: () => _leave(widget.onMethod),
          ),
          const RowDivider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              12,
              AppSpace.gutter,
              6,
            ),
            child: AppText(
              s.place_privacy,
              role: TextRole.caption,
              color: c.ink2,
            ),
          ),
        ],
      ),
    );
  }
}
