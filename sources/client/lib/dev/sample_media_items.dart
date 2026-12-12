import 'package:media_archiver/domain/media/media_item.dart';

/// Hard-coded items for trying out UI before real data is wired in.
final List<MediaItem> sampleMediaItems = [
  Book(
    id: 'sample-dune',
    title: 'Dune',
    description:
        'On the desert planet Arrakis, young Paul Atreides is drawn into a '
        'struggle over the most valuable substance in the universe.',
    coverImage: 'https://covers.openlibrary.org/b/isbn/9780441172719-L.jpg',
    releaseYear: 1965,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
  Book(
    id: 'sample-no-cover',
    title: 'A Book Without a Cover',
    description: 'Shows the placeholder cover.',
    releaseYear: 2001,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
  Book(
    id: 'sample-broken-cover',
    title: 'Broken Cover Link',
    description: 'The cover URL fails to load, so the placeholder is shown.',
    coverImage: 'https://invalid.example/cover.jpg',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
  Book(
    id: 'sample-long',
    title:
        'An Exceptionally Long Title That Keeps Going to Test How the Card '
        'Truncates It',
    description:
        'A long description as well, so we can see it clamp to a few lines '
        'with an ellipsis instead of stretching the card. Lorem ipsum dolor '
        'sit amet, consectetur adipiscing elit, sed do eiusmod tempor.',
    releaseYear: 2024,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
  Book(
    id: 'sample-title-only',
    title: 'Title Only',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
];
