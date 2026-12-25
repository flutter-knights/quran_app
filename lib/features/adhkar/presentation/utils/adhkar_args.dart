import '../../domain/entities/adhkar_category.dart';

class AdhkarReadingArgs {
  const AdhkarReadingArgs({required this.ids, required this.index});

  final List<String> ids;
  final int index;
}

class AdhkarSessionArgs {
  const AdhkarSessionArgs({
    required this.id,
    this.dhikrId,
    this.fromHub = false,
  });

  final AdhkarCategoryId id;
  final String? dhikrId;
  final bool fromHub;
}
