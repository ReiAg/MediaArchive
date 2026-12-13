import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/domain/media/media_type.dart';

/// How each [MediaType] is shown in the UI. Kept out of the domain enum so
/// it stays free of Flutter.
///
/// Every getter is an exhaustive `switch`, so adding a type won't compile
/// until it has an icon, label and colour.
extension MediaTypeVisuals on MediaType {
  IconData get icon => switch (this) {
    MediaType.book => Icons.menu_book_outlined,
    MediaType.movie => Icons.movie_outlined,
    MediaType.show => Icons.live_tv_outlined,
    MediaType.game => Icons.sports_esports_outlined,
  };

  String get label => switch (this) {
    MediaType.book => 'Book',
    MediaType.movie => 'Movie',
    MediaType.show => 'Show',
    MediaType.game => 'Game',
  };

  /// Accent colour for this type, readable on dark backgrounds.
  Color get color => switch (this) {
    MediaType.book => const Color(0xFFE8B95A), // amber
    MediaType.movie => const Color(0xFFEF7A72), // coral
    MediaType.show => const Color(0xFF6CC4EE), // sky blue
    MediaType.game => const Color(0xFF86D993), // green
  };
}
