import 'package:drift/drift.dart';
import 'package:media_archiver/domain/media/media_type.dart';
import 'package:uuid/uuid.dart';

/// Generates a time-ordered v7 UUID for new rows.
String generateUuid() => const Uuid().v7();

/// Single table for every media item, regardless of [type].
///
/// Type-specific fields are added here as nullable columns; the Dart model
/// layer decides which of them apply to each [type].
@DataClassName('MediaItemRecord')
class MediaItems extends Table {
  /// UUID v7: time-ordered and globally unique, so it also works for sync.
  TextColumn get id => text().clientDefault(generateUuid)();
  TextColumn get type => textEnum<MediaType>()();
  TextColumn get title => text().withLength(min: 1)();
  TextColumn get description => text().nullable()();

  /// Local file path or remote URL of the cover image.
  TextColumn get coverImage => text().nullable()();
  IntColumn get releaseYear => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  // --- Book ---
  IntColumn get pageCount => integer().nullable()();
  IntColumn get chapterCount => integer().nullable()();
  IntColumn get volumeCount => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
