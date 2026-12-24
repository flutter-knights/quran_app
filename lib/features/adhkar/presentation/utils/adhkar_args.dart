import '../../domain/entities/adhkar_category.dart';
import '../../domain/entities/adhkar_moment.dart';

class AdhkarReadingArgs {
  const AdhkarReadingArgs({required this.ids, required this.index});

  final List<String> ids;
  final int index;
}

class AdhkarSessionArgs {
  const AdhkarSessionArgs({
    required this.id,
    this.moment,
    this.fromHub = false,
  });

  final AdhkarCategoryId id;
  final AdhkarMoment? moment;
  final bool fromHub;
}
