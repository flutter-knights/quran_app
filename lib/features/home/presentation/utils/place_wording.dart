import 'package:flutter/widgets.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';

extension PlaceNameWording on PlaceName {
  static final _governorate = RegExp(r'^محافظة | Governorate$');

  String? inLanguage(BuildContext context) =>
      (Localizations.localeOf(context).languageCode == 'ar'
              ? ar ?? en
              : en ?? ar)
          ?.replaceFirst(_governorate, '');
}

extension LocationWording on Location {
  String? cityIn(BuildContext context) =>
      (ar: city, en: enCity).inLanguage(context);

  String? countryIn(BuildContext context) =>
      (ar: country, en: enCountry).inLanguage(context);

  String shortName(BuildContext context) =>
      cityIn(context) ??
      countryIn(context) ??
      PendingS.of(context).place_current;

  String fullName(BuildContext context) {
    final parts = [?cityIn(context), ?countryIn(context)];
    if (parts.isEmpty) return PendingS.of(context).place_current;
    return parts.join(
      Localizations.localeOf(context).languageCode == 'ar' ? '، ' : ', ',
    );
  }
}
