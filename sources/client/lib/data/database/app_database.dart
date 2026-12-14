import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:media_archiver/data/database/tables/media_items.dart';
import 'package:media_archiver/domain/media/media_type.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// The app's local SQLite database.
@DriftDatabase(tables: [MediaItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'media_archive',
              native: const DriftNativeOptions(
                databaseDirectory: getApplicationSupportDirectory,
              ),
            ),
      );

  @override
  int get schemaVersion => 1;
}
