import 'package:dartz/dartz.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/domain/repositories/places_repository.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

final _defaultAt = DateTime(2026, 11, 14, 8);

Place fasilPlace(
  FasilSlot slot,
  AyahIdentifier ayah, {
  String? name,
  DateTime? at,
}) {
  final when = at ?? _defaultAt;
  return Place(
    id: when.microsecondsSinceEpoch.toString(),
    ayah: ayah,
    page: quran.getPageNumber(ayah.surah, ayah.ayah),
    slot: slot,
    name: name,
    createdAt: when,
    updatedAt: when,
  );
}

Place savedPlace(AyahIdentifier ayah, {DateTime? at, bool migrated = false}) {
  final when = at ?? _defaultAt;
  return Place(
    id: when.microsecondsSinceEpoch.toString(),
    ayah: ayah,
    page: quran.getPageNumber(ayah.surah, ayah.ayah),
    createdAt: when,
    updatedAt: when,
    migrated: migrated,
  );
}

class InMemoryPlacesRepository implements PlacesRepository {
  InMemoryPlacesRepository([Iterable<Place> seed = const []])
    : places = {for (final p in seed) p.id: p};

  final Map<String, Place> places;
  bool failNext = false;
  Future<void>? wait;

  Either<Failure, T> _result<T>(T value) {
    if (!failNext) return Right(value);
    failNext = false;
    return const Left(CacheFailure('boom'));
  }

  @override
  Future<Either<Failure, List<Place>>> getAll() async {
    if (wait case final wait?) await wait;
    return _result(places.values.toList());
  }

  @override
  Future<Either<Failure, Unit>> save(Place place) async {
    final result = _result(unit);
    if (result.isRight()) places[place.id] = place;
    return result;
  }

  @override
  Future<Either<Failure, Unit>> remove(String id) async {
    final result = _result(unit);
    if (result.isRight()) places.remove(id);
    return result;
  }

  @override
  Future<Either<Failure, Unit>> migrate() async => const Right(unit);
}
