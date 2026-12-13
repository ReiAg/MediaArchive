import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/data/repositories/media_repository.dart';
import 'package:media_archiver/domain/media/media_item.dart';

/// Builds a page from the stored items and rebuilds it whenever they change.
///
/// Keeps pages free of the database: they take a plain list, so previews can
/// pass sample data instead.
class StoredMediaItems extends StatefulWidget {
  const StoredMediaItems({required this.builder, super.key});

  final Widget Function(BuildContext context, List<MediaItem> items) builder;

  @override
  State<StoredMediaItems> createState() => _StoredMediaItemsState();
}

class _StoredMediaItemsState extends State<StoredMediaItems> {
  // Subscribed once, not on every build.
  late final Stream<List<MediaItem>> _items = context
      .read<MediaRepository>()
      .watchAll();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _items,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('[DATABASE ERROR] ${snapshot.error}'));
        }
        // Blank for the moment before the first read, rather than briefly
        // showing an "empty" state that isn't true.
        if (!snapshot.hasData) return const SizedBox.shrink();
        return widget.builder(context, snapshot.requireData);
      },
    );
  }
}
