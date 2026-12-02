import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../models/anime.dart';

class AnimePage {
  final List<Anime> items;
  final bool hasNext;
  final int? total;

  const AnimePage({required this.items, required this.hasNext, this.total});
}

class AnimeService {
  AnimeService._();

  /// 20 is the maximum Kitsu allows.
  static const int pageSize = 20;

  /// Only what the cards and the details sheet show.
  static const String _fields =
      'canonicalTitle,averageRating,posterImage,episodeCount,description';

  /// For testing A1: set to 'upcoming' to load filter[status]=upcoming.
  static const String? statusFilter = null;

  static Future<AnimePage> getPage({int offset = 0, String search = ''}) async {
    final body = await _get({
      'page[limit]': pageSize,
      'page[offset]': offset,
      'fields[anime]': _fields,
      if (search.trim().isNotEmpty) 'filter[text]': search.trim(),
      if (statusFilter != null) 'filter[status]': statusFilter,
    });
    return AnimePage(
      items: _parseList(body['data']),
      hasNext: _hasNext(body),
      total: _total(body),
    );
  }

  /// Favourites: GET /anime?filter[id]=1,5,11 (one request for up to 20 ids).
  /// Kitsu never returns more than 20 per page, so with MORE than 20
  /// favourites we follow the pages. The ids are never sent one by one.
  static Future<List<Anime>> getByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final result = <Anime>[];
    var offset = 0;
    var hasNext = true;
    while (hasNext && offset < ids.length) {
      final body = await _get({
        'filter[id]': ids.join(','),
        'page[limit]': pageSize,
        'page[offset]': offset,
        'fields[anime]': _fields,
      });
      result.addAll(_parseList(body['data']));
      hasNext = _hasNext(body);
      offset += pageSize;
    }
    return result;
  }

  static Future<Map<String, dynamic>> _get(Map<String, dynamic> query) async {
    try {
      final response = await ApiClient.dio.get('/anime', queryParameters: query);
      final raw = response.data;
      final data = raw is String ? jsonDecode(raw) : raw;
      if (data is! Map) {
        throw const ApiException('Unexpected response from the server.');
      }
      return Map<String, dynamic>.from(data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Failed to read data from the server.');
    }
  }

  /// One broken item is skipped, it never breaks the whole page.
  static List<Anime> _parseList(Object? raw) {
    final animes = <Anime>[];
    if (raw is! List) return animes;
    for (final item in raw) {
      try {
        if (item is Map) {
          animes.add(Anime.fromJson(Map<String, dynamic>.from(item)));
        }
      } catch (_) {
        // skip this item
      }
    }
    return animes;
  }

  static bool _hasNext(Map<String, dynamic> body) {
    final links = body['links'];
    return links is Map && links['next'] != null;
  }

  static int? _total(Map<String, dynamic> body) {
    final meta = body['meta'];
    final count = meta is Map ? meta['count'] : null;
    return count is num ? count.toInt() : null;
  }
}
