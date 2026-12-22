// Unit tests for the quote feature (no network, no Firebase):  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hobit/services/quote_service.dart';
import 'package:hobit/viewmodels/quote_viewmodel.dart';

const _goodBody =
    '{"quotes":[{"id":5,"quote":"Keep going.","author":"Ann"}],"total":1454,"skip":4,"limit":1}';

QuoteService _service(MockClient client) =>
    QuoteService(client: client, now: () => DateTime(2026, 12, 23, 9));

void main() {
  setUp(QuoteService.resetCache);

  test('parseResponse reads the first quote', () {
    final q = QuoteService.parseResponse(_goodBody);
    expect(q.text, 'Keep going.');
    expect(q.author, 'Ann');
  });

  test('parseResponse rejects an empty list', () {
    expect(
      () => QuoteService.parseResponse('{"quotes":[],"total":0}'),
      throwsA(isA<QuoteException>()),
    );
  });

  test('parseResponse rejects invalid JSON', () {
    expect(() => QuoteService.parseResponse('not json'), throwsFormatException);
  });

  test('fetchToday asks for one quote at a day-based position', () async {
    late Uri requested;
    final service = _service(MockClient((request) async {
      requested = request.url;
      return http.Response(_goodBody, 200);
    }));

    final quote = await service.fetchToday();

    expect(quote.text, 'Keep going.');
    expect(requested.queryParameters['limit'], '1');
    expect(requested.queryParameters['skip'], '${service.dayNumber % 1000}');
  });

  test('fetchToday reuses the cached quote for the same day', () async {
    var calls = 0;
    final service = _service(MockClient((_) async {
      calls++;
      return http.Response(_goodBody, 200);
    }));

    await service.fetchToday();
    await service.fetchToday();

    expect(calls, 1);
  });

  test('fetchToday throws on a server error', () {
    final service = _service(MockClient((_) async => http.Response('oops', 500)));
    expect(service.fetchToday, throwsA(isA<QuoteException>()));
  });

  test('view model shows the API quote when the request works', () async {
    final vm = QuoteViewModel(_service(MockClient((_) async => http.Response(_goodBody, 200))));
    await vm.load();
    expect(vm.status, QuoteStatus.ready);
    expect(vm.quote.text, 'Keep going.');
  });

  test('view model falls back to a built-in quote when offline', () async {
    final vm = QuoteViewModel(_service(MockClient((_) async => http.Response('oops', 500))));
    await vm.load();
    expect(vm.status, QuoteStatus.offline);
    expect(vm.quote.author, 'hobit');
  });
}
