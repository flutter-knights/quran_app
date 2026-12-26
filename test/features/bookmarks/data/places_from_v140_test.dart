import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/features/bookmarks/data/datasources/local/place_migration.dart';
import 'package:quran_app/features/bookmarks/data/datasources/local/places_local_data_source.dart';
import 'package:quran_app/features/bookmarks/data/models/place_record_model.dart';
import 'package:quran_app/features/bookmarks/data/repositories/places_repository_impl.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/repositories/places_repository.dart';
import 'package:quran_app/features/bookmarks/domain/usecases/get_places.dart';
import 'package:quran_app/features/bookmarks/domain/usecases/remove_place.dart';
import 'package:quran_app/features/bookmarks/domain/usecases/save_place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/services/quran_page_service.dart';

class _DoneMigration extends Mock implements PlaceMigration {}

class V140 {
  const V140(this.fields);

  final List<Object?> fields;
}

class V140Adapter extends TypeAdapter<V140> {
  @override
  final typeId = 6;

  @override
  V140 read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = List<Object?>.filled(count, null);
    for (var i = 0; i < count; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return V140(fields);
  }

  @override
  void write(BinaryWriter writer, V140 obj) {
    writer.writeByte(9);
    for (final (i, field) in obj.fields.indexed) {
      writer
        ..writeByte(i)
        ..write(field);
    }
  }
}

void main() {
  final placed = DateTime(2026, 11, 2, 5, 40);
  final moved = DateTime(2026, 12, 20, 21, 5);

  late Directory dir;
  late PlacesRepository repo;

  Future<void> openNow() async {
    Hive.registerAdapter(PlaceRecordModelAdapter(), override: true);
    repo = PlacesRepositoryImpl(
      dataSource: PlacesLocalDataSource(
        box: await Hive.openBox<PlaceRecordModel>('places'),
      ),
      migration: _DoneMigration(),
    );
  }

  Future<FasilCubit> fawasil() async {
    final cubit = FasilCubit(
      getPlaces: GetPlaces(repo),
      savePlace: SavePlace(repo),
      removePlace: RemovePlace(repo),
      pageService: QuranPageServiceImpl(),
    );
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('places_v140_');
    Hive
      ..init(dir.path)
      ..registerAdapter(V140Adapter(), override: true);
    final old = await Hive.openBox<V140>('places');
    await old.putAll({
      'w': V140(['w', 18, 10, 294, 0, null, placed, moved, false]),
      'h': V140(['h', 67, 5, 562, 1, 'حفظ رمضان', placed, placed, false]),
      's': V140(['s', 2, 255, 42, null, null, placed, placed, false]),
      'm': V140(['m', 36, 1, 440, null, null, placed, placed, true]),
    });
    await Hive.close();
    await openNow();
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('every فاصل of v1.4.0 is where it was, with its name', () async {
    final state = (await fawasil()).state;
    final wird = state.slots[FasilSlot.wird]!;
    expect(wird.ayah, const AyahIdentifier(surah: 18, ayah: 10));
    expect(wird.page, 294);
    expect(wird.createdAt, placed);
    expect(wird.updatedAt, moved);
    expect(state.nameOf(FasilSlot.wird), isNull);
    expect(state.slots[FasilSlot.hifz]!.page, 562);
    expect(state.nameOf(FasilSlot.hifz), 'حفظ رمضان');
    expect(state.slots.containsKey(FasilSlot.muraja), isFalse);
  });

  test('every saved ayah of v1.4.0 is there', () async {
    final cubit = SavedAyatCubit(
      getPlaces: GetPlaces(repo),
      savePlace: SavePlace(repo),
      removePlace: RemovePlace(repo),
      pageService: QuranPageServiceImpl(),
    );
    addTearDown(cubit.close);
    await pumpEventQueue();
    expect(
      cubit.state.items.map((p) => (p.ayah.surah, p.ayah.ayah, p.migrated)),
      unorderedEquals([(2, 255, false), (36, 1, true)]),
    );
  });

  test('clearing and naming keep the other records and the format', () async {
    var cubit = await fawasil();
    await cubit.clear(FasilSlot.hifz);
    await cubit.rename(FasilSlot.muraja, 'سبع');
    await Hive.close();
    await openNow();
    cubit = await fawasil();
    expect(cubit.state.slots.keys, [FasilSlot.wird]);
    expect(cubit.state.nameOf(FasilSlot.hifz), 'حفظ رمضان');
    expect(cubit.state.nameOf(FasilSlot.muraja), 'سبع');
    await Hive.close();

    Hive.registerAdapter(V140Adapter(), override: true);
    final old = await Hive.openBox<V140>('places');
    expect(old.length, 5);
    expect(old.get('w')!.fields, [
      'w',
      18,
      10,
      294,
      0,
      null,
      placed,
      moved,
      false,
    ]);
    expect(old.get('s')!.fields, [
      's',
      2,
      255,
      42,
      null,
      null,
      placed,
      placed,
      false,
    ]);
  });
}
