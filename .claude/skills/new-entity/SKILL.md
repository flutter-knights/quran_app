---
name: new-entity
description: Create a new entity + model pair
user-invocable: true
argument-hint: "<entity-name>"
---

# Add Entity + Model

## 1. Create the entity in `domain/entities/`

```dart
import 'package:equatable/equatable.dart';

class Example extends Equatable {
  final int id;
  final String name;

  const Example({
    required this.id,
    required this.name,
  });

  @override
  List<Object?> get props => [id, name];
}
```

- Use `const` constructor
- Extend `Equatable` for easy value comparisons.

## 2. Create the model in `data/models/`

If caching with Hive, name the file `<name>_hive_model.dart`; `build.yaml` generates adapters only for `*_model.dart`:
```dart
import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/<feature>/domain/entities/example.dart';

part 'example_hive_model.g.dart';

@HiveType(typeId: 10)
class ExampleHiveModel extends HiveObject {
  ExampleHiveModel({required this.id, required this.name});

  @HiveField(0)
  final int id;

  @HiveField(1)
  final String name;
}

extension ExampleHiveMapper on ExampleHiveModel {
  Example toEntity() => Example(id: id, name: name);
}

extension ExampleEntityMapper on Example {
  ExampleHiveModel toHive() => ExampleHiveModel(id: id, name: name);
}
```

- Pick a `typeId` no model uses (`grep -rn "@HiveType" lib`), and never change or reuse one.
- Run `dart run build_runner build --delete-conflicting-outputs`, then register the adapter and open the box in `lib/config/hive_config.dart`. Use `_openCacheBox` only for data the app can fetch again.
- A field added later needs a `defaultValue` or a nullable type.

If pure API Model:
```dart
class ExampleModel extends Example {
  const ExampleModel({
    required super.id,
    required super.name,
  });

  factory ExampleModel.fromJson(Map<String, dynamic> json) => ExampleModel(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
  };
}
```

## Rules
- An API model extends the entity, with `super.field` in its constructor, or maps to it with `toEntity()`.
- A Hive model is its own class and maps with `toEntity()` / `toHive()`, so Hive never reaches domain/ or presentation/.
- Handle nulls defensively in fromJson.
