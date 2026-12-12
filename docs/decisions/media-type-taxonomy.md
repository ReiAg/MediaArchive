# Decision: What is a media type, and what is a tag?

## Current State
- **Decision:** a type is a *medium*, defined by its data shape. Types: **book, movie, show, game**. Everything else is a tag: origin and format (manga, manhwa, manhua, light novel, anime, …), genre, etc. Music is out of scope for now.
- **Scope / boundaries:** `MediaType` enum, `MediaItem` subclasses, `media_items.type` column, card type icon.
- **Business rules (explicit):**
  - "Subcultures and formats (anime, manga, …) are genres/tags, not types." (`lib/domain/media/media_type.dart`)
  - Comics of any origin (manga, manhwa, manhua, Western comics, webtoons) are books; tags say which. An item can carry several (e.g. a co-production).
  - The card shows only the type icon, no type name.
- **Implicit contracts preserved:**
  - One `MediaType` = one `MediaItem` subclass = one data shape; the mapper is the only place that branches on type.
  - Types are stored by enum name: adding is free, renaming/removing needs a data migration.
  - `Book` already has `chapterCount`/`volumeCount`, which fits manga and light novels.
- **Accepted breakage:** none yet. No persisted user data (DB isn't instantiated anywhere) and no tests, as of 2026-11-22.
- **Likely-to-change rules (isolated in `lib/widgets/media_type_visuals.dart`):** icon and colour per type; a card label derived from tags, if ever wanted.
- **Status:** done. Movie, show and game exist with the shared fields only; their own fields wait for the per-type fields discussion (focus is on books first).

## Glossary
- **Type** — medium with its own data shape (book, movie, show, game).
- **Tag** — anything else describing an item: origin, format, genre.

## Open Questions / Contradictions
- [x] ~~Music as a fifth type?~~ → out of scope for now; adding it later is just a new enum value (2026-11-22).
- [x] ~~Manga etc. as types vs tags~~ → tags (2026-11-22).
- [x] ~~Separate `Comic` type?~~ → no, comics are books (2026-11-22).

## Timeline
- **2026-11-22** — Raised while designing the media card's type badge. Options compared: do nothing (card says "Book" for manga); one type per format (contradicts the rule, type list grows with every regional variant, turning one back into a tag later needs a data migration); a typed `format` field (new column, duplicates tags); label derived from tags (no schema change, waits for the tags table).
- **2026-11-22** — Card badge shows only the type icon (no type name), which sidesteps the label question.
- **2026-11-22** — Decided: manga/manhwa/manhua/light novel etc. are tags; comics are books (same data shape: chapters, volumes, pages; the writer/artist split belongs in credits with roles, not a separate type). Proposed types: book, movie, show, game. Rejected: separate `Comic` type.
- **2026-11-22** — Music left out: streaming services already track listening; easy to add later. Added `movie`, `show`, `game` to `MediaType` with `Movie`/`Show`/`Game` subclasses (shared fields only), mapper branches, icons and colours. No DB migration needed (type stored by name).
