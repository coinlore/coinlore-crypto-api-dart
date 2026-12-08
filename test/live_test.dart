// Calls the real API. Run with: COINLORE_LIVE=1 dart test test/live_test.dart
@Tags(['live'])
library;

import 'dart:io';

import 'package:coinlore_crypto_api/coinlore_crypto_api.dart';
import 'package:test/test.dart';

void main() {
  final skip = Platform.environment['COINLORE_LIVE'] == '1' ? false : 'Set COINLORE_LIVE=1 to call the real API.';
  late CoinLore c;
  setUp(() => c = CoinLore(baseUrl: Platform.environment['COINLORE_BASE_URL'] ?? defaultBaseUrl));
  tearDown(() => c.close());

  test('quotes', () async {
    final q = (await c.ticker([90])).data.single;
    expect([q.symbol, q.rank], ['BTC', 1]);
    expect(q.priceUsd, greaterThan(0));
    final page = await c.tickers(limit: 2);
    expect(page.data, hasLength(2));
    expect(page.meta.nextStart, 2);
    final btc = (await c.price(['btc'], vs: ['usd', 'eur'], include: ['market_cap'])).data['btc']!;
    expect(btc.prices['EUR'], greaterThan(0));
    expect(btc.marketCap!['USD'], greaterThan(0));
  }, skip: skip);

  test('every route', () async {
    expect((await c.search('bitcoin', includeMarket: true)).data, isNotEmpty);
    expect((await c.assets()).data.length, greaterThan(1000));
    expect((await c.coinInfo(90)).data.symbol, 'BTC');
    expect((await c.ohlcv(90, limit: 2)).data.first.time, isNotNull);
    expect((await c.history(90, limit: 2)).data, hasLength(2));
    expect((await c.sparklines(['bitcoin'], period: '24h')).series['bitcoin']!.prices.length, greaterThan(10));
    expect((await c.markets(90)).data, isNotEmpty);
    expect((await c.technicals(90)).data.rating, isNotNull);
    expect((await c.forecast(90)).data.tomorrow, greaterThan(0));
    expect((await c.liquidity(90)).data.rating, isNotNull);
    expect((await c.performance(90)).data.returns, isNotEmpty);
    expect((await c.socialStats(90)).data, isA<Map<String, dynamic>>());
    expect((await c.compare([90, 80], days: 30)).data['coins'], isNotEmpty);
    expect((await c.currencies()).data.map((x) => x.code), contains('EUR'));
    expect((await c.convert('bitcoin', 'EUR', amount: 0.5)).data.convertedAmount, greaterThan(0));
    expect((await c.globalMarket()).data.coinsCount, greaterThan(0));
    expect((await c.fearAndGreed()).data.value, inInclusiveRange(0, 100));
    expect((await c.movers()).data.winners, isNotEmpty);
    expect((await c.screener(const ScreenerOptions(minMarketCap: 1e9, limit: 5))).data, isNotEmpty);
  }, skip: skip);

  test('sectors, exchanges, CSV and errors', () async {
    final sector = (await c.sectors()).data.first.id;
    expect((await c.sector(sector, limit: 2)).meta.sector, isNotNull);
    final exchange = (await c.exchanges()).data.first.id;
    expect((await c.exchange(exchange)).data, isNotEmpty);
    final csv = await c.getCsv('coin/ohlcv', {'coin': 90, 'limit': 2});
    expect(csv, startsWith('time,'));
    expect(csv.trim().split('\n'), hasLength(3));
    await expectLater(
        c.coinInfo(999999999), throwsA(isA<NotFoundException>().having((e) => e.errorCode, 'code', 'coin_not_found')));
    await expectLater(c.ticker(['abc']), throwsA(isA<InvalidParameterException>()));
  }, skip: skip);
}
