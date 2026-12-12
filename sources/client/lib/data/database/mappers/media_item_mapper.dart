import 'package:drift/drift.dart';
import 'package:media_archiver/data/database/app_database.dart';
import 'package:media_archiver/domain/media/media_item.dart';
import 'package:media_archiver/domain/media/media_type.dart';

/// Database row → domain model. The only place that branches on `type`.
extension MediaItemRecordMapper on MediaItemRecord {
  MediaItem toDomain() => switch (type) {
    MediaType.book => Book(
      id: id,
      title: title,
      description: description,
      coverImage: coverImage,
      releaseYear: releaseYear,
      createdAt: createdAt,
      updatedAt: updatedAt,
      pageCount: pageCount,
      chapterCount: chapterCount,
      volumeCount: volumeCount,
    ),
    MediaType.movie => Movie(
      id: id,
      title: title,
      description: description,
      coverImage: coverImage,
      releaseYear: releaseYear,
      createdAt: createdAt,
      updatedAt: updatedAt,
    ),
    MediaType.show => Show(
      id: id,
      title: title,
      description: description,
      coverImage: coverImage,
      releaseYear: releaseYear,
      createdAt: createdAt,
      updatedAt: updatedAt,
    ),
    MediaType.game => Game(
      id: id,
      title: title,
      description: description,
      coverImage: coverImage,
      releaseYear: releaseYear,
      createdAt: createdAt,
      updatedAt: updatedAt,
    ),
  };
}

/// Domain model → database row. Columns of other types are left `null`.
extension MediaItemToRecord on MediaItem {
  MediaItemRecord toRecord() {
    final base = MediaItemRecord(
      id: id,
      type: type,
      title: title,
      description: description,
      coverImage: coverImage,
      releaseYear: releaseYear,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );

    return switch (this) {
      Book b => base.copyWith(
        pageCount: Value(b.pageCount),
        chapterCount: Value(b.chapterCount),
        volumeCount: Value(b.volumeCount),
      ),
      // No type-specific columns yet.
      Movie() || Show() || Game() => base,
    };
  }
}
