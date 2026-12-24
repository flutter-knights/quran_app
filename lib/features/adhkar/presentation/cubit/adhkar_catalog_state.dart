part of 'adhkar_catalog_cubit.dart';

sealed class AdhkarCatalogState {
  const AdhkarCatalogState();
}

final class AdhkarCatalogLoading extends AdhkarCatalogState {
  const AdhkarCatalogLoading();
}

final class AdhkarCatalogLoaded extends AdhkarCatalogState {
  AdhkarCatalogLoaded(this.categories);

  final List<AdhkarCategory> categories;

  late final _byId = {for (final category in categories) category.id: category};
  late final _hits = {
    for (final category in categories)
      for (final dhikr in category.items)
        dhikr.id: (category: category, dhikr: dhikr),
  };

  AdhkarCategory category(AdhkarCategoryId id) => _byId[id]!;

  DhikrHit? find(String dhikrId) => _hits[dhikrId];
}

final class AdhkarCatalogFailed extends AdhkarCatalogState {
  const AdhkarCatalogFailed(this.message);

  final String message;
}
