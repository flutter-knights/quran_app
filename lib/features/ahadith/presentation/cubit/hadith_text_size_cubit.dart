import 'package:hydrated_bloc/hydrated_bloc.dart';

enum HadithTextSize {
  smallest(19),
  small(21),
  medium(23),
  large(27),
  largest(32);

  const HadithTextSize(this.pixels);

  final double pixels;

  double get factor => pixels / medium.pixels;
}

class HadithTextSizeCubit extends HydratedCubit<HadithTextSize> {
  HadithTextSizeCubit() : super(HadithTextSize.medium);

  void choose(HadithTextSize size) => emit(size);

  @override
  HadithTextSize? fromJson(Map<String, dynamic> json) =>
      HadithTextSize.values.asNameMap()[json['size']];

  @override
  Map<String, dynamic> toJson(HadithTextSize state) => {'size': state.name};
}
