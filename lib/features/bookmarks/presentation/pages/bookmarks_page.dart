import 'package:flutter/material.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/places_tab.dart';

class BookmarksPage extends StatelessWidget {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context) => AppPage(
    title: PendingS.of(context).menu_places,
    child: const PlacesTab(),
  );
}
