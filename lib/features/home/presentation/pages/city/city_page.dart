import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/search_field.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/domain/entities/city_country.dart';
import 'package:quran_app/features/home/domain/usecases/search_cities.dart';
import 'package:quran_app/features/home/presentation/cubit/city_list_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';

class CityPage extends StatelessWidget {
  const CityPage({super.key});

  @override
  Widget build(BuildContext context) {
    void load(CityListCubit cubit) => cubit.load(
      enCountry: context.read<LocationCubit>().state.saved?.enCountry,
      region: View.of(context).platformDispatcher.locale.countryCode,
    );
    return BlocProvider(
      create: (_) {
        final cubit = sl<CityListCubit>();
        load(cubit);
        return cubit;
      },
      child: _CityView(onLoad: load),
    );
  }
}

class _CityView extends StatefulWidget {
  const _CityView({required this.onLoad});

  final ValueChanged<CityListCubit> onLoad;

  @override
  State<_CityView> createState() => _CityViewState();
}

class _CityViewState extends State<_CityView> {
  final _query = TextEditingController();
  Timer? _announce;
  bool _pickingCountry = false;

  @override
  void dispose() {
    _announce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _search(String text) {
    context.read<CityListCubit>().search(text);
    _announce?.cancel();
    if (text.trim().isEmpty) return;
    _announce = Timer(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      final found = context.read<CityListCubit>().state.matches.length;
      SemanticsService.sendAnnouncement(
        View.of(context),
        found == 0
            ? PendingS.of(context).city_none
            : Counted.city.of(context, found),
        Directionality.of(context),
      );
    });
  }

  Future<void> _choose(CityCountry country, City city) async {
    final saved = await context.read<LocationCubit>().chooseCity(
      country.locationOf(city),
    );
    if (!mounted) return;
    if (!saved) {
      showAppSnack(context, PendingS.of(context).city_failed);
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final state = context.watch<CityListCubit>().state;
    final timesWait = context.select(
      (PrayerDayCubit c) => c.state.waitsForConnection,
    );
    return PopScope(
      canPop: !_pickingCountry,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _pickingCountry = false);
      },
      child: AppPage(
        title: _pickingCountry ? s.city_country : s.place_choose,
        child: state.failed
            ? StateView(
                icon: AppIcons.error,
                title: s.failure_unexpected,
                action: AppButton(
                  s.common_retry,
                  onPressed: () => widget.onLoad(context.read<CityListCubit>()),
                ),
              )
            : _pickingCountry
            ? _Countries(
                countries: state.countries,
                chosen: state.country,
                onPick: (country) {
                  context.read<CityListCubit>().pickCountry(country);
                  setState(() => _pickingCountry = false);
                },
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      0,
                      AppSpace.gutter,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        SearchField(
                          controller: _query,
                          hint: s.city_search,
                          onChanged: _search,
                        ),
                        if (timesWait)
                          AppText(s.city_timesWait, role: TextRole.caption),
                        AppText(
                          s.city_privacy,
                          role: TextRole.caption,
                          color: context.furqan.ink2,
                        ),
                      ],
                    ),
                  ),
                  if (state.query.isEmpty) ...[
                    ColoredBox(
                      color: context.furqan.sunken,
                      child: AppRow(
                        title: s.city_country,
                        value: state.country?.name.inLanguage(context),
                        chevron: true,
                        onTap: state.countries.isEmpty
                            ? null
                            : () => setState(() => _pickingCountry = true),
                      ),
                    ),
                    const RowDivider(),
                  ],
                  Expanded(
                    child: state.countries.isEmpty
                        ? const SkeletonRows(height: 56)
                        : _Cities(state: state, onPick: _choose),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Cities extends StatelessWidget {
  const _Cities({required this.state, required this.onPick});

  final CityListState state;
  final void Function(CityCountry country, City city) onPick;

  static String _key(String name) =>
      SearchCities.fold(name).replaceAll(' ', '');

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final saved = context.select((LocationCubit c) => c.state.saved);
    final searching = state.query.isNotEmpty;
    final country = state.country;
    final rows = searching
        ? state.matches
        : [
            if (country != null)
              for (final city in country.cities) (city: city, country: country),
          ];
    if (rows.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.gutter),
          child: AppText(s.city_none, color: context.furqan.ink2),
        ),
      );
    }
    return ListView.separated(
      primary: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const RowDivider(),
      itemBuilder: (context, index) {
        final (:city, :country) = rows[index];
        final name = city.name.inLanguage(context)!;
        final region = city.region?.inLanguage(context);
        final chosen =
            saved?.byHand == true &&
            saved!.latitude == city.latitude &&
            saved.longitude == city.longitude;
        final twin = rows.any(
          (other) =>
              other.city != city && other.city.name.inLanguage(context) == name,
        );
        final note = searching
            ? joined(context, [
                if (twin) region,
                country.name.inLanguage(context),
              ])
            : region != null && !_key(region).contains(_key(name))
            ? region
            : null;
        return AppRow(
          title: name,
          value: note,
          selected: chosen,
          semanticsLabel: joined(context, [
            name,
            note,
            if (chosen) s.city_current,
          ]),
          trailing: chosen ? const AppIcon(AppIcons.check) : null,
          onTap: () => onPick(country, city),
        );
      },
    );
  }
}

class _Countries extends StatelessWidget {
  const _Countries({
    required this.countries,
    required this.chosen,
    required this.onPick,
  });

  final List<CityCountry> countries;
  final CityCountry? chosen;
  final ValueChanged<CityCountry> onPick;

  @override
  Widget build(BuildContext context) {
    final sorted = [...countries]
      ..sort(
        (a, b) =>
            a.name.inLanguage(context)!.compareTo(b.name.inLanguage(context)!),
      );
    return ListView.separated(
      primary: true,
      itemCount: sorted.length,
      separatorBuilder: (_, _) => const RowDivider(),
      itemBuilder: (context, index) {
        final country = sorted[index];
        return AppRow(
          title: country.name.inLanguage(context)!,
          selected: country == chosen,
          trailing: country == chosen ? const AppIcon(AppIcons.check) : null,
          onTap: () => onPick(country),
        );
      },
    );
  }
}
