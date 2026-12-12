import 'package:drift/drift.dart';
import 'package:media_archiver/data/database/app_database.dart';
import 'package:media_archiver/data/database/mappers/media_item_mapper.dart';
import 'package:media_archiver/data/database/tables/media_items.dart';
import 'package:media_archiver/domain/media/media_item.dart';

/// Reads and writes [MediaItem]s, hiding the database from the rest of the app.
class MediaRepository {
  MediaRepository(this._db);

  final AppDatabase _db;

  /// Saves a new item. The repository supplies its `id` and timestamps:
  ///
  /// ```dart
  /// final movie = await repo.add(
  ///   (id, now) => Movie(id: id, title: 'Alien', createdAt: now, updatedAt: now),
  /// );
  /// ```
  Future<T> add<T extends MediaItem>(
    T Function(String id, DateTime now) create,
  ) async {
    final item = create(generateUuid(), DateTime.now());
    await _db.into(_db.mediaItems).insert(item.toRecord());
    return item;
  }

  /// All items, newest first. Emits again whenever items change.
  Stream<List<MediaItem>> watchAll() {
    final query = _db.select(_db.mediaItems)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query.watch().map(
      (records) => [for (final record in records) record.toDomain()],
    );
  }

  /// Closes the database. Call once, when the app shuts down.
  Future<void> close() => _db.close();
}
