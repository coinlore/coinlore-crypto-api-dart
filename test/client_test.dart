import 'dart:async';
import 'dart:io';

import 'package:coinlore_crypto_api/coinlore_crypto_api.dart';
import 'package:coinlore_crypto_api/src/client.dart' show plainNumber, queryValue, retryDelay;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

/// Answers requests from a queue (the last reply repeats) and records each one.
class Api {
  Api(this.replies);

  final List<Object> replies;
  final List<http.Request> requests = [];

  CoinLore client(
          {int maxRetries = 2,
          String? userAgent,
          String? apiKey,
          String baseUrl = defaultBaseUrl,
          Duration? timeout}) =>
      CoinLore(
        httpClient: MockClient((request) async {
          requests.add(request);
          final reply = replies[(requests.length - 1).clamp(0, replies.length - 1)];
          if (reply is Future<http.Response> Function()) return reply();
          if (reply is Exception) throw reply;
          return reply as http.Response;
        }),
        retryBackoff: const Duration(milliseconds: 1),
        maxRetries: maxRetries,
        userAgent: userAgent,
        apiKey: apiKey,
        baseUrl: baseUrl,
        timeout: timeout ?? const Duration(seconds: 10),
      );

  Map<String, String> query(int i) => requests[i].url.queryParameters;
}

http.Response json(String body, [int status = 200, Map<String, String> headers = const {}]) =>
    http.Response(body, status, headers: {'content-type': 'application/json', ...headers});

http.Response error(int status, String code) => json('{"error":{"code":"$code","message":"Nope."}}', status);

void main() {
  test('ticker URL and decimals', () async {
    final api = Api([
      json('{"data":[{"id":"90","symbol":"BTC","rank":1,"price_usd":"48277.551052632","max_supply":null,'
          '"percent_change_1h":"-0.12","prices":{"EUR":"44000.1"}}],"meta":{"synced_at":"2026-12-08T10:00:00Z"}}')
    ]);
    final r = await api.client().ticker([90, 80], currencies: ['EUR', 'GBP']);
    expect(api.requests[0].url.toString(), 'https://api.coinlore.net/api/v2/ticker/?id=90,80&currencies=EUR,GBP');
    final q = r.data.single;
    expect(q.symbol, 'BTC');
    expect(q.rank, 1);
    expect(q.priceUsd, 48277.551052632);
    expect(q.raw['price_usd'], '48277.551052632');
    expect(q.percentChange1h, -0.12);
    expect(q.maxSupply, isNull);
    expect(q.prices!['EUR'], 44000.1);
    expect(r.meta.syncedAt, DateTime.utc(2026, 12, 8, 10));
  });

  group('routes and parameters', () {
    final cases = <String, (Future<Object?> Function(CoinLore), String, Map<String, String>)>{
      'price': (
        (c) => c.price(['btc', 'eth'], vs: ['usd', 'eur'], include: ['market_cap']),
        'price',
        {'ids': 'btc,eth', 'vs': 'usd,eur', 'include': 'market_cap'}
      ),
      'search': ((c) => c.search('bitcoin', includeMarket: true), 'search', {'q': 'bitcoin', 'include': 'market'}),
      'assets': ((c) => c.assets(), 'assets', {}),
      'tickers': (
        (c) => c.tickers(start: 100, limit: 50, currency: 'EUR'),
        'tickers',
        {'start': '100', 'limit': '50', 'currency': 'EUR'}
      ),
      'tickers default': ((c) => c.tickers(), 'tickers', {'start': '0', 'limit': '100'}),
      'coinInfo': ((c) => c.coinInfo(90), 'coin/info', {'id': '90'}),
      'ohlcv': ((c) => c.ohlcv(90, limit: 30), 'coin/ohlcv', {'coin': '90', 'limit': '30'}),
      'ohlcv default': ((c) => c.ohlcv('90'), 'coin/ohlcv', {'coin': '90'}),
      'history': (
        (c) => c.history(90, interval: '30m', limit: 10),
        'coin/history',
        {'id': '90', 'interval': '30m', 'limit': '10'}
      ),
      'sparklines': (
        (c) => c.sparklines(['bitcoin', 80], period: '30d'),
        'sparklines',
        {'ids': 'bitcoin,80', 'period': '30d'}
      ),
      'markets': ((c) => c.markets(90), 'coin/markets', {'id': '90'}),
      'technicals': ((c) => c.technicals(90), 'coin/technicals', {'id': '90'}),
      'forecast': ((c) => c.forecast(90), 'coin/forecast', {'id': '90'}),
      'liquidity': ((c) => c.liquidity(90), 'coin/liquidity', {'id': '90'}),
      'performance': ((c) => c.performance(90), 'performance', {'id': '90'}),
      'socialStats': ((c) => c.socialStats(90), 'coin/social_stats', {'id': '90'}),
      'compare': ((c) => c.compare([90, 'ethereum'], days: 30), 'compare', {'ids': '90,ethereum', 'days': '30'}),
      'currencies': ((c) => c.currencies(), 'currencies', {}),
      'convert': (
        (c) => c.convert('bitcoin', 'EUR', amount: 0.50),
        'convert',
        {'from': 'bitcoin', 'to': 'EUR', 'amount': '0.5'}
      ),
      'sectors': ((c) => c.sectors(), 'sectors', {}),
      'sector': (
        (c) => c.sector('defi', start: 100, limit: 50),
        'sector',
        {'id': 'defi', 'start': '100', 'limit': '50'}
      ),
      'exchanges': ((c) => c.exchanges(), 'exchanges', {}),
      'exchange': ((c) => c.exchange(5), 'exchange', {'id': '5'}),
      'global': ((c) => c.globalMarket(), 'global', {}),
      'fearAndGreed': ((c) => c.fearAndGreed(), 'fear-and-greed', {}),
      'movers': ((c) => c.movers(sort: '7d'), 'movers', {'sort': '7d'}),
      'screener': (
        (c) => c.screener(const ScreenerOptions(maxRsi: 30, rating: 'bullish')),
        'screener',
        {'max_rsi': '30', 'rating': 'bullish', 'start': '0', 'limit': '20'}
      ),
    };
    cases.forEach((name, testCase) {
      test(name, () async {
        final api = Api([json('{"data":{}}')]);
        await testCase.$1(api.client());
        expect(api.requests, hasLength(1));
        expect(api.requests[0].url.path, '/api/v2/${testCase.$2}/');
        expect(api.query(0), testCase.$3);
      });
    });
  });

  test('price, sparklines, forecast and times', () async {
    final c = Api([
      json(
          '{"data":{"btc":{"id":"90","prices":{"USD":"50000.5"},"market_cap":{"USD":"990000000000"}}},"meta":{"not_found":["nope"]}}'),
      json(
          '{"period":"24h","interval_seconds":1800,"start_at":1796641200,"currency":"usd","data":{"bitcoin":{"id":"90","prices":[1.5,null,2]}}}'),
      json(
          '{"data":{"coin_id":"90","short_term":{"tomorrow":"50000.5","7d":"51000","7d_range":{"low":"49000","high":"53000"}},'
          '"long_term":{"2030":"150000"}},"meta":{"model_version":"v3"}}'),
      json('{"data":[{"time":"2026-12-07T00:00:00Z","close":"47527.1"}]}'),
    ]).client();
    final p = await c.price(['btc', 'nope']);
    expect(p.data['btc']!.prices['USD'], 50000.5);
    expect(p.data['btc']!.marketCap!['USD'], 990000000000);
    expect(p.meta.notFound, ['nope']);

    final s = (await c.sparklines(['bitcoin'], period: '24h')).series['bitcoin']!;
    expect(s.prices, [1.5, null, 2.0]);
    expect(s.times[1].difference(s.times[0]), const Duration(minutes: 30));

    final f = await c.forecast(90);
    expect(
        [f.data.tomorrow, f.data.days7, f.data.range7dHigh, f.data.longTerm['2030']], [50000.5, 51000, 53000, 150000]);
    expect(f.meta.modelVersion, 'v3');

    expect((await c.ohlcv(90)).data.single.time, DateTime.utc(2026, 12, 7));
  });

  test('technicals and performance in either shape', () async {
    final c = Api([
      json(
          '{"id":"90","rating":"sell","signals":{"bullish":2,"neutral":null,"bearish":5},"indicators":{"rsi_14":41.5,"macd":null}}'),
      json('{"data":{"id":"90","returns":{"7d":1.25,"1y":null}}}'),
    ]).client();
    final t = (await c.technicals(90)).data;
    expect([t.rating, t.bullish, t.neutral, t.bearish], ['sell', 2, 0, 5]);
    expect(t.indicators['rsi_14'], 41.5);
    expect(t.indicators.containsKey('macd') && t.indicators['macd'] == null, isTrue);
    expect((await c.performance(90)).data.returns['7d'], 1.25);
  });

  test('numbers without exponents', () async {
    final api = Api([json('{"data":[]}')]);
    await api
        .client()
        .screener(const ScreenerOptions(minVolume: 1e21, minRsi: 0.0000001, maxRsi: 30.5, minMarketCap: -0.0));
    expect(api.query(0)['min_volume'], '1000000000000000000000');
    expect(api.query(0)['min_rsi'], '0.0000001');
    expect(api.query(0)['max_rsi'], '30.5');
    expect(api.query(0)['min_market_cap'], '0');
    expect(queryValue(double.nan), isNull);
    expect(plainNumber(123.456e-20), '0.00000000000000000123456');
  });

  test('headers and URLs', () async {
    final api = Api([json('{"data":{}}')]);
    await api.client(userAgent: 'my-bot/2', apiKey: 'secret', baseUrl: 'http://localhost:8080/').globalMarket();
    expect(api.requests[0].url.toString(), 'http://localhost:8080/api/v2/global/');
    expect(api.requests[0].headers['User-Agent'], 'coinlore-crypto-api-dart/$packageVersion my-bot/2');
    expect(api.requests[0].headers['X-API-Key'], 'secret');
    final c = CoinLore();
    expect(c.url('/search/', {'q': 'a b&c', 'x': null, 'y': ''}).toString(),
        'https://api.coinlore.net/api/v2/search/?q=a%20b%26c');
    c.close();
  });

  test('CSV and raw calls', () async {
    final api = Api([http.Response('time,open\r\n', 200), json('{"data":{"id":"90"}}')]);
    final c = api.client();
    expect(await c.getCsv('coin/ohlcv', {'coin': 90, 'limit': 2}), 'time,open\r\n');
    expect(api.query(0), {'coin': '90', 'limit': '2', 'format': 'csv'});
    expect((await c.get('coin/info', {'id': 90}))['data'], {'id': '90'});
  });

  group('errors', () {
    for (final (status, code, matcher) in [
      (400, 'invalid_parameter', isA<InvalidParameterException>()),
      (404, 'coin_not_found', isA<NotFoundException>()),
      (404, 'forecast_not_available', isA<NotFoundException>()),
      (405, 'method_not_allowed', isA<ApiException>()),
      (500, 'internal_error', isA<ServerException>()),
    ]) {
      test('$status $code', () async {
        final c = Api([error(status, code)]).client();
        await expectLater(
          c.coinInfo(1),
          throwsA(allOf(
              matcher,
              isA<CoinLoreException>(),
              predicate<ApiException>(
                  (e) => e.statusCode == status && e.errorCode == code && e.message == '$status $code: Nope.'))),
        );
      });
    }

    test('non-JSON error body', () async {
      final c = Api([http.Response('<html>Bad Gateway</html>', 502)]).client();
      await expectLater(
          c.globalMarket(),
          throwsA(isA<ServerException>()
              .having((e) => e.errorCode, 'code', isNull)
              .having((e) => e.message, 'message', '502: HTTP 502')));
    });

    test('invalid JSON on success', () async {
      final c = Api([json('not json')]).client();
      await expectLater(c.globalMarket(),
          throwsA(isA<CoinLoreException>().having((e) => e.message, 'message', contains('invalid JSON for global'))));
    });
  });

  group('retries', () {
    test('temporary failures are retried', () async {
      final api = Api([error(503, 'data_unavailable'), http.Response('', 502), json('{"data":{"coins_count":5}}')]);
      expect((await api.client().globalMarket()).data.coinsCount, 5);
      expect(api.requests, hasLength(3));
    });

    test('gives up after maxRetries', () async {
      final api = Api([error(503, 'data_unavailable')]);
      await expectLater(api.client().globalMarket(),
          throwsA(isA<DataUnavailableException>().having((e) => e, 'is server', isA<ServerException>())));
      expect(api.requests, hasLength(3));

      final once = Api([error(429, 'rate_limited')]);
      await expectLater(once.client(maxRetries: 0).globalMarket(), throwsA(isA<RateLimitException>()));
      expect(once.requests, hasLength(1));
    });

    test('client errors are not retried', () async {
      final api = Api([error(404, 'coin_not_found')]);
      await expectLater(api.client().ticker([999999]), throwsA(isA<NotFoundException>()));
      expect(api.requests, hasLength(1));
    });

    test('Retry-After and backoff', () async {
      final api = Api([
        json('{}', 429, {'retry-after': '0'}),
        json('{"data":{}}')
      ]);
      await api.client().globalMarket();
      expect(api.requests, hasLength(2));
      const backoff = Duration(milliseconds: 500);
      expect(retryDelay(0, '3', backoff), const Duration(seconds: 3));
      expect(retryDelay(0, '120', backoff), const Duration(seconds: 30));
      for (var attempt = 0; attempt < 8; attempt++) {
        final base = (500 * (1 << attempt)).clamp(0, 8000);
        final delay = retryDelay(attempt, 'Wed, 21 Oct 2026 07:28:00 GMT', backoff).inMicroseconds / 1000;
        expect(delay, inInclusiveRange(base / 2, base));
      }
    });

    test('network errors are retried, certificate errors are not', () async {
      final flaky = Api([http.ClientException('Connection refused'), json('{"data":{}}')]);
      await flaky.client().globalMarket();
      expect(flaky.requests, hasLength(2));

      final cert = Api([const HandshakeException('CERTIFICATE_VERIFY_FAILED')]);
      await expectLater(cert.client().globalMarket(),
          throwsA(isA<ConnectionException>().having((e) => e.isTimeout, 'timeout', isFalse)));
      expect(cert.requests, hasLength(1));
    });

    test('times out', () async {
      final api = Api([() => Future.delayed(const Duration(seconds: 5), () => json('{"data":{}}'))]);
      final c = api.client(maxRetries: 0, timeout: const Duration(milliseconds: 100));
      await expectLater(
          c.globalMarket(),
          throwsA(isA<ConnectionException>()
              .having((e) => e.isTimeout, 'timeout', isTrue)
              .having((e) => e.message, 'message', contains('no response within 100 ms'))));
    });

    test('a closed port is a connection error', () async {
      final c = CoinLore(baseUrl: 'http://127.0.0.1:9', maxRetries: 0, timeout: const Duration(seconds: 5));
      await expectLater(c.globalMarket(), throwsA(isA<ConnectionException>()));
      c.close();
    });
  });

  group('pagination', () {
    test('streamTickers follows next_start', () async {
      final api = Api([
        json('{"data":[{"id":"1"},{"id":"2"}],"meta":{"next_start":2}}'),
        json('{"data":[{"id":"3"}],"meta":{"next_start":null}}'),
      ]);
      expect(await api.client().streamTickers(limit: 2).map((q) => q.id).toList(), ['1', '2', '3']);
      expect(api.query(1), {'start': '2', 'limit': '2'});
    });

    test('stops when next_start does not advance, and on errors', () async {
      final api = Api([json('{"data":[{"id":"1","rsi_14":25.5,"rating":"buy"}],"meta":{"next_start":0}}')]);
      final rows = await api.client().streamScreener(const ScreenerOptions(maxRsi: 30)).toList();
      expect(rows.single.rsi14, 25.5);
      expect(rows.single.rating, 'buy');
      expect(api.requests, hasLength(1));
      expect(api.query(0)['limit'], '100');

      final failing = Api([json('{"data":[{"id":"1"}],"meta":{"next_start":1}}'), error(404, 'sector_not_found')]);
      final seen = <String>[];
      await expectLater(
          failing.client().streamSector('defi').forEach((q) => seen.add(q.id)), throwsA(isA<NotFoundException>()));
      expect(seen, ['1']);
    });
  });

  test('version matches pubspec and changelog', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(RegExp(r'^version: (\S+)', multiLine: true).firstMatch(pubspec)!.group(1), packageVersion);
    final changelog = File('CHANGELOG.md').readAsStringSync();
    expect(RegExp(r'^## (\S+)', multiLine: true).firstMatch(changelog)!.group(1), packageVersion);
  });
}
