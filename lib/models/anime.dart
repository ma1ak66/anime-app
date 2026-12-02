/// One anime. Every field is read defensively: a real API sends nulls,
/// missing keys and surprising types.
class Anime {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;

  /// Kitsu sends averageRating as a STRING, for example "82.28" (or null).
  final String? rating;

  /// episodeCount is a NUMBER (or null).
  final int? episodeCount;

  const Anime({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.rating,
    required this.episodeCount,
  });

  String get ratingText {
    final value = double.tryParse(rating ?? '');
    return value == null ? 'N/A' : value.toStringAsFixed(1);
  }

  String get episodesText =>
      episodeCount == null ? 'N/A eps' : '$episodeCount eps';

  /// Throws a FormatException only when the item has no id at all.
  /// The service skips such items, so one broken anime never breaks the page.
  factory Anime.fromJson(Map<String, dynamic> json) {
    final id = _text(json['id']);
    if (id == null) throw const FormatException('Anime without an id');

    final attributes = _map(json['attributes']);
    final poster = _map(attributes['posterImage']);

    return Anime(
      id: id,
      title: _text(attributes['canonicalTitle']) ??
          _text(attributes['slug']) ??
          'Untitled',
      description: _text(attributes['description']) ?? 'No description',
      imageUrl: _text(poster['medium']) ??
          _text(poster['small']) ??
          _text(poster['original']) ??
          _text(poster['tiny']),
      rating: _text(attributes['averageRating']),
      episodeCount: _int(attributes['episodeCount']),
    );
  }

  static Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static String? _text(Object? value) {
    String? text;
    if (value is String) {
      text = value;
    } else if (value is num) {
      text = value.toString();
    }
    text = text?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  static int? _int(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
