import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

class AdhkarPrefs extends Equatable {
  const AdhkarPrefs({
    this.favourites = const [],
    this.textStep = defaultTextStep,
    this.autoAdvance = true,
  });

  static const textScales = [0.85, 1.0, 1.2, 1.4, 1.6];
  static const defaultTextStep = 1;

  final List<String> favourites;
  final int textStep;
  final bool autoAdvance;

  double get textScale => textScales[textStep];

  AdhkarPrefs copyWith({
    List<String>? favourites,
    int? textStep,
    bool? autoAdvance,
  }) => AdhkarPrefs(
    favourites: favourites ?? this.favourites,
    textStep: textStep ?? this.textStep,
    autoAdvance: autoAdvance ?? this.autoAdvance,
  );

  @override
  List<Object?> get props => [favourites, textStep, autoAdvance];
}

class AdhkarPrefsCubit extends HydratedCubit<AdhkarPrefs> {
  AdhkarPrefsCubit() : super(const AdhkarPrefs());

  void toggleFavourite(String dhikrId) => emit(
    state.copyWith(
      favourites: state.favourites.contains(dhikrId)
          ? [
              for (final id in state.favourites)
                if (id != dhikrId) id,
            ]
          : [dhikrId, ...state.favourites],
    ),
  );

  void restoreFavourite(String dhikrId, int index) {
    if (state.favourites.contains(dhikrId)) return;
    emit(
      state.copyWith(
        favourites: [...state.favourites]
          ..insert(index.clamp(0, state.favourites.length), dhikrId),
      ),
    );
  }

  void setTextStep(int step) => emit(state.copyWith(textStep: step));

  void setAutoAdvance(bool value) => emit(state.copyWith(autoAdvance: value));

  @override
  AdhkarPrefs fromJson(Map<String, dynamic> json) {
    final favourites = json['favourites'];
    final textStep = json['textStep'];
    final autoAdvance = json['autoAdvance'];
    return AdhkarPrefs(
      favourites: [if (favourites is List) ...favourites.whereType<String>()],
      textStep:
          textStep is int &&
              textStep >= 0 &&
              textStep < AdhkarPrefs.textScales.length
          ? textStep
          : AdhkarPrefs.defaultTextStep,
      autoAdvance: autoAdvance is bool ? autoAdvance : true,
    );
  }

  @override
  Map<String, dynamic> toJson(AdhkarPrefs state) => {
    'favourites': state.favourites,
    'textStep': state.textStep,
    'autoAdvance': state.autoAdvance,
  };
}
