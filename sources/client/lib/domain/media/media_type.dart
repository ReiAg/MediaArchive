/// The kind of media an item represents: a medium with its own data shape.
///
/// Subcultures and formats (anime, manga, …) are genres/tags, not types.
/// Comics of any origin are books. See
/// `docs/decisions/media-type-taxonomy.md`.
/// Stored in the database by [name], so values can be reordered freely, but
/// renaming one requires a migration.
enum MediaType { book, movie, show, game }
