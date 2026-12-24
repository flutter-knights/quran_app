import 'dart:convert';
import 'dart:io';

import 'package:quran_app/features/adhkar/data/models/adhkar_category_model.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/entities/dhikr.dart';

final allAdhkar = [
  for (final category
      in (jsonDecode(File('assets/json/adhkar.json').readAsStringSync())
              as Map<String, dynamic>)['categories']
          as List)
    AdhkarCategoryModel.fromJson(category as Map<String, dynamic>),
];

AdhkarCategory adhkarCategory(AdhkarCategoryId id) =>
    allAdhkar.singleWhere((category) => category.id == id);

Dhikr dhikr(String id) => allAdhkar
    .expand((category) => category.items)
    .singleWhere((dhikr) => dhikr.id == id);
