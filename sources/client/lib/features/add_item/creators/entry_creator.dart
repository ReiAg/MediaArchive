import 'dart:collection';

import 'package:material_ui/material_ui.dart';

/// User-facing media category metadata shown when adding an entry.
///
/// Intentionally separate from the internal `MediaType` metatypes (book,
/// movie, show, game), which are never exposed directly to the user.
final class EntryType {
  const EntryType({
    required this.label,
    required this.icon,
    required this.color,
    this.background,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Widget? background;
}

/// Contract for a media-specific entry creation flow.
///
/// Implementations supply the user-facing [EntryType] shown in Step 1 and own
/// the creation widget rendered once selected.
abstract interface class EntryCreatorService {
  /// Returns the user-facing entry type represented by this creator.
  EntryType getEntryType();

  /// Builds the widget that handles the creation process for this entry type.
  Widget buildCreationWidget(BuildContext context);
}

/// Registry holding all available [EntryCreatorService] implementations.
class EntryCreatorRegistry {
  EntryCreatorRegistry([Iterable<EntryCreatorService> initial = const []]) {
    for (final creator in initial) {
      register(creator);
    }
  }

  final List<EntryCreatorService> _creators = [];

  /// Registers a creator implementation for use in the Add Entry flow.
  void register(EntryCreatorService creator) {
    _creators.add(creator);
  }

  /// Returns an unmodifiable view of all registered creator implementations.
  List<EntryCreatorService> getAll() => UnmodifiableListView(_creators);
}
