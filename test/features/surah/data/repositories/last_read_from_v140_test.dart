import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/data/datasources/last_read_local_data_source.dart';
import 'package:quran_app/features/surah/data/models/last_read_hive_model.dart';
import 'package:quran_app/features/surah/data/repositories/last_read_repository_impl.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';

class V140 {
  const V140(this.fields);

  final List<Object?> fields;
}

class V140Adapter extends TypeAdapter<V140> {
  @override
  final typeId = 5;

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
    writer.writeByte(obj.fields.length);
    for (final (i, field) in obj.fields.indexed) {
      writer
        ..writeByte(i)
        ..write(field);
    }
  }
}

void main() {
  final at = DateTime(2026, 12, 20, 21, 5);
  late Directory dir;

  Future<LastReadRepositoryImpl> openNow() async {
    Hive.registerAdapter(LastReadHiveModelAdapter(), override: true);
    return LastReadRepositoryImpl(
      local: LastReadLocalDataSource(
        box: await Hive.openBox<LastReadHiveModel>('last_read'),
      ),
    );
  }

  Future<void> write(List<Object?> fields) async {
    Hive.registerAdapter(V140Adapter(), override: true);
    final old = await Hive.openBox<V140>('last_read');
    await old.put('current', V140(fields));
    await Hive.close();
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('last_read_v140_');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('the page, ayah and time of v1.4.0 are read', () async {
    await write([294, 18, 10, at]);
    final repo = await openNow();
    expect(
      await repo.get(),
      LastRead(
        page: 294,
        ayah: const AyahIdentifier(surah: 18, ayah: 10),
        updatedAt: at,
      ),
    );
  });

  test(
    'a page without an ayah is read, and v1.4.0 reads what we save',
    () async {
      await write([42, null, null, at]);
      final repo = await openNow();
      expect(await repo.get(), LastRead(page: 42, updatedAt: at));
      await repo.save(
        LastRead(
          page: 50,
          ayah: const AyahIdentifier(surah: 3, ayah: 4),
          updatedAt: at,
        ),
      );
      await Hive.close();
      Hive.registerAdapter(V140Adapter(), override: true);
      final old = await Hive.openBox<V140>('last_read');
      expect(old.get('current')!.fields, [50, 3, 4, at]);
    },
  );
}
