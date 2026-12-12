import 'package:equatable/equatable.dart';
import 'package:media_archiver/domain/media/media_type.dart';

/// A media item of any [MediaType].
///
/// Sealed, so a `switch` over it must handle every subtype.
sealed class MediaItem extends Equatable {
  const MediaItem({
    required this.id,
    required this.title,
    this.description,
    this.coverImage,
    this.releaseYear,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String? description;

  /// Local file path or remote URL of the cover image.
  final String? coverImage;
  final int? releaseYear;
  final DateTime createdAt;
  final DateTime updatedAt;

  MediaType get type;

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    coverImage,
    releaseYear,
    createdAt,
    updatedAt,
  ];
}

/// Anything read: novels, light novels, comics of any origin (manga,
/// manhwa, manhua, …). Tags say which.
final class Book extends MediaItem {
  const Book({
    required super.id,
    required super.title,
    super.description,
    super.coverImage,
    super.releaseYear,
    required super.createdAt,
    required super.updatedAt,
    this.pageCount,
    this.chapterCount,
    this.volumeCount,
  });

  final int? pageCount;
  final int? chapterCount;
  final int? volumeCount;

  @override
  MediaType get type => MediaType.book;

  @override
  List<Object?> get props => [
    ...super.props,
    pageCount,
    chapterCount,
    volumeCount,
  ];
}

/// A film of any length or origin (anime films included).
///
/// Only the shared fields for now; its own fields come later.
final class Movie extends MediaItem {
  const Movie({
    required super.id,
    required super.title,
    super.description,
    super.coverImage,
    super.releaseYear,
    required super.createdAt,
    required super.updatedAt,
  });

  @override
  MediaType get type => MediaType.movie;
}

/// Anything episodic: TV, anime, web series, miniseries.
///
/// Only the shared fields for now; its own fields come later.
final class Show extends MediaItem {
  const Show({
    required super.id,
    required super.title,
    super.description,
    super.coverImage,
    super.releaseYear,
    required super.createdAt,
    required super.updatedAt,
  });

  @override
  MediaType get type => MediaType.show;
}

/// Video games, visual novels included.
///
/// Only the shared fields for now; its own fields come later.
final class Game extends MediaItem {
  const Game({
    required super.id,
    required super.title,
    super.description,
    super.coverImage,
    super.releaseYear,
    required super.createdAt,
    required super.updatedAt,
  });

  @override
  MediaType get type => MediaType.game;
}
