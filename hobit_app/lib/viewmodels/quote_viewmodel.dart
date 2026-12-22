import 'package:flutter/foundation.dart';

import '../models/quote.dart';
import '../services/quote_service.dart';

enum QuoteStatus { loading, ready, offline }

/// Loading / data / error states for the quote card.
/// When the request fails the card still shows a built-in quote (`offline`).
class QuoteViewModel extends ChangeNotifier {
  QuoteViewModel(this._service);

  final QuoteService _service;

  QuoteStatus _status = QuoteStatus.loading;
  Quote? _quote;
  bool _disposed = false;

  QuoteStatus get status => _status;

  Quote get quote => _quote ?? _service.fallback();

  Future<void> load() async {
    if (_status != QuoteStatus.loading) {
      _status = QuoteStatus.loading;
      notifyListeners();
    }
    try {
      _quote = await _service.fetchToday();
      _status = QuoteStatus.ready;
    } catch (_) {
      _quote = _service.fallback();
      _status = QuoteStatus.offline;
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
