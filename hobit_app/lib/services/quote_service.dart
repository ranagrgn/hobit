import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/quote.dart';

/// Thrown when the quote API answers with something we cannot use.
class QuoteException implements Exception {
  const QuoteException(this.message);

  final String message;

  @override
  String toString() => 'QuoteException: $message';
}

/// Fetches the "quote of the day" over HTTP (Fetch -> Parse -> Display).
///
/// Everyone gets the same quote on the same day: the day number picks one
/// position in the API's list (`limit=1&skip=<position>`).
class QuoteService {
  QuoteService({http.Client? client, DateTime Function()? now})
      : _client = client ?? http.Client(),
        _now = now ?? DateTime.now;

  static const _endpoint = 'https://dummyjson.com/quotes';

  /// The API holds well over 1000 quotes, so any position below this exists.
  static const _pool = 1000;

  static const timeout = Duration(seconds: 8);

  /// Offline fallbacks, written for hobit (no real person is quoted).
  static const _fallbacks = [
    Quote(text: 'Small steps, every day.', author: 'hobit'),
    Quote(text: 'Done is better than perfect.', author: 'hobit'),
    Quote(text: 'Show up today, that is the whole habit.', author: 'hobit'),
    Quote(text: 'One check mark at a time.', author: 'hobit'),
    Quote(text: 'A calm routine beats a big burst.', author: 'hobit'),
    Quote(text: 'Start small. Make it yours.', author: 'hobit'),
    Quote(text: 'Progress, not perfection.', author: 'hobit'),
  ];

  /// Remembers today's quote so rotating the phone or switching tabs does not
  /// call the network again.
  static final Map<int, Quote> _cache = {};

  @visibleForTesting
  static void resetCache() => _cache.clear();

  final http.Client _client;
  final DateTime Function() _now;

  /// Days since 1970-01-01 for the current calendar day.
  int get dayNumber {
    final n = _now();
    return DateTime.utc(n.year, n.month, n.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  Future<Quote> fetchToday() async {
    final day = dayNumber;
    final cached = _cache[day];
    if (cached != null) return cached;

    final uri = Uri.parse('$_endpoint?limit=1&skip=${day % _pool}');
    final response = await _client.get(uri).timeout(timeout);
    if (response.statusCode != 200) {
      throw QuoteException('Server answered ${response.statusCode}');
    }
    final quote = parseResponse(response.body);
    _cache[day] = quote;
    return quote;
  }

  /// Reads `{"quotes": [ {...} ], "total": n, "skip": n, "limit": n}`.
  static Quote parseResponse(String body) {
    final decoded = jsonDecode(body);
    final list = decoded is Map<String, dynamic> ? decoded['quotes'] : null;
    if (list is! List || list.isEmpty) {
      throw const QuoteException('No quote in the response');
    }
    final first = list.first;
    if (first is! Map<String, dynamic>) {
      throw const QuoteException('Unexpected quote format');
    }
    return Quote.fromJson(first);
  }

  /// A built-in quote for when the network is not available.
  Quote fallback() => _fallbacks[dayNumber % _fallbacks.length];
}
