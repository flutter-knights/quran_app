---
name: new-cubit
description: Create a new Cubit + State for an existing feature
user-invocable: true
argument-hint: "<cubit-name>"
---

# Add Cubit

Place cubit files at: `lib/features/<feature>/presentation/cubit/`

## Cubit Class

```dart
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part '<name>_state.dart';

class ExampleCubit extends Cubit<ExampleState> {
  ExampleCubit({required this.getExamples}) : super(const ExampleLoading());

  final GetExamples getExamples;

  Future<void> load() async {
    emit(const ExampleLoading());
    final result = await getExamples();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => ExampleFailed(failure.message),
        (items) => ExampleLoaded(items),
      ),
    );
  }
}
```

## State file

```dart
part of '<name>_cubit.dart';

sealed class ExampleState extends Equatable {
  const ExampleState();

  @override
  List<Object?> get props => const [];
}

final class ExampleLoading extends ExampleState {
  const ExampleLoading();
}

final class ExampleLoaded extends ExampleState {
  const ExampleLoaded(this.items);

  final List<Example> items;

  @override
  List<Object?> get props => [items];
}

final class ExampleFailed extends ExampleState {
  const ExampleFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
```

## DI Registration
Cubits are **Factory**, unless two screens must see the same instance (see `architecture.md`):
```dart
sl.registerFactory(() => ExampleCubit(getExamples: sl()));
```
An app-wide cubit is a lazy singleton provided once in `AppScope` (`main.dart`).

## Rules
- Always check `if (isClosed) return;` before an `emit` that follows an `await`, and first in a stream's `listen`.
- `sealed class` for the base state, `final class` for each variant, every field in `props`.
- One screen that evolves in place may use a single state class with `copyWith` instead.
- State that must survive a restart: extend `HydratedCubit` and write `fromJson` / `toJson`.
- No `BuildContext`; a string a cubit must produce comes from `PendingS.current`.
