import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/adhkar_category.dart';
import '../../domain/usecases/get_adhkar.dart';
import '../../domain/usecases/search_adhkar.dart';

part 'adhkar_catalog_state.dart';

class AdhkarCatalogCubit extends Cubit<AdhkarCatalogState> {
  AdhkarCatalogCubit(this._getAdhkar) : super(const AdhkarCatalogLoading());

  final GetAdhkar _getAdhkar;

  Future<void> load() async {
    if (state is AdhkarCatalogLoaded) return;
    emit(const AdhkarCatalogLoading());
    final result = await _getAdhkar();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => AdhkarCatalogFailed(failure.message),
        AdhkarCatalogLoaded.new,
      ),
    );
  }
}
