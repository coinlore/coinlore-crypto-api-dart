# Free Crypto API for Dart and Flutter – CoinLore SDK

[![pub package](https://img.shields.io/pub/v/coinlore_crypto_api.svg)](https://pub.dev/packages/coinlore_crypto_api)
[![Tests](https://github.com/coinlore/coinlore-crypto-api-dart/actions/workflows/tests.yml/badge.svg)](https://github.com/coinlore/coinlore-crypto-api-dart/actions/workflows/tests.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/coinlore/coinlore-crypto-api-dart/blob/main/LICENSE)
[![API v2](https://img.shields.io/badge/API-v2-orange.svg)](https://www.coinlore.com/cryptocurrency-data-api)
[![API key: not required](https://img.shields.io/badge/API%20key-not%20required-brightgreen.svg)](https://www.coinlore.com/cryptocurrency-data-api)

**Free Crypto API for Dart and Flutter. 15,000+ cryptocurrencies. 26 endpoints. No API key or registration required for public API access.**

The official Dart SDK for the free [CoinLore Cryptocurrency API](https://www.coinlore.com/cryptocurrency-data-api) (v2). Access live cryptocurrency prices, historical market data, market capitalization, trading volume and advanced crypto analytics for 15,000+ cryptocurrencies, in Flutter apps on Android, iOS, the web and desktop, and in server-side or command-line Dart.

[API documentation](https://www.coinlore.com/cryptocurrency-data-api) · [MCP server for AI assistants](https://www.coinlore.com/crypto-mcp-server) · [CoinLore website](https://www.coinlore.com) · [Changelog](https://github.com/coinlore/coinlore-crypto-api-dart/blob/main/CHANGELOG.md) · [Report an issue](https://github.com/coinlore/coinlore-crypto-api-dart/issues)

## Installation

```bash
dart pub add coinlore_crypto_api
# or, in a Flutter app:
flutter pub add coinlore_crypto_api
```

Requires Dart 3.3 or later (Flutter 3.19 or later). Works on every platform Flutter supports, including the web.

## Quick start

```dart
import 'package:coinlore_crypto_api/coinlore_crypto_api.dart';

Future<void> main() async {
  final client = CoinLore();

  // Get Bitcoin and Ethereum prices
  final prices = await client.price(['bitcoin', 'ethereum']);
  print(prices.data['bitcoin']!.prices['USD']);   // 47945.918421053

  // Get historical Bitcoin prices: the last 30 daily candles
  final candles = await client.ohlcv(90, limit: 30);
  print(candles.data.first.close);

  // Get technical analysis
  final technicals = await client.technicals(90);
  print(technicals.data.rating);                  // sell

  client.close();
}
```

No API key or configuration required.

Every method returns the API's `data` and `meta` (sync times, pagination and sources) as typed models. Coins can be named by slug or symbol in `price`, `search`, `compare` and `convert`. Other methods take CoinLore's coin ID (Bitcoin is `90`, Ethereum `80`), which `price` and `search` return.

Prices, market caps, volumes, supplies and percentage changes arrive from the API as decimal strings and are read as `double`. Each model also keeps the API's JSON in `raw`, so the exact text is always there: `quote.raw['price_usd']`. Times are `DateTime` in UTC.

## Features

- **Live cryptocurrency prices**: Bitcoin, Ethereum, Solana and thousands of altcoins, in USD, BTC and 10+ fiat currencies.
- **Historical market data**: daily OHLCV candles, price history and sparklines.
- **Technical analysis**: RSI, indicators and daily technical ratings.
- **Price predictions**: short-term and long-term model-based forecasts.
- **Exchange data**: trading pairs, volumes, liquidity ratings and market information.
- **Crypto market analytics**: market dominance, the Fear & Greed Index, sectors, performance comparisons and cryptocurrency screening.
- **Every Flutter platform**: pure Dart, with no native code. The API sends CORS headers, so Flutter Web apps call it directly.
- **Lightweight**: one dependency, the official `http` package.
- **Decimal precision**: the API's exact decimal text is kept in each model's `raw` JSON.
- **Typed and async**: models for every response, and `Stream`s for pagination.
- **Reliable requests**: automatic retries and typed exceptions.

## Endpoint coverage

| Category | Features |
| --- | --- |
| Cryptocurrency prices | Live quotes, market caps, trading volumes, prices in 10+ fiat currencies, conversion |
| Historical data | Daily OHLCV candles, intraday prices for the last 24 hours, sparklines |
| Technical analysis | RSI, MACD, moving averages and daily technical ratings |
| Price predictions | Short-term and long-term forecasts |
| Market analytics | Fear & Greed Index, market dominance, top gainers and losers |
| Research tools | Screener, coin comparisons, performance and volatility |
| Exchange data | Trading pairs, liquidity ratings, exchange information |
| Asset discovery | Search by name, symbol or contract address, sectors, asset directory |

## Use cases

- Flutter crypto price trackers and portfolio apps
- Price charts and sparklines in mobile and web apps
- Home screen widgets and watchlists
- Cryptocurrency price alerts and market monitoring
- Dart servers and command-line tools
- Discord and Telegram crypto bots
- AI agents and cryptocurrency research applications
- Cryptocurrency screeners and market research tools

## AI assistants (MCP)

Working with an AI assistant or agent instead of code? The free [CoinLore MCP server](https://www.coinlore.com/crypto-mcp-server) connects Claude, Cursor, VS Code and other Model Context Protocol clients to the same market data, with 27 read-only tools and no API key. Add this server URL to your client:

```
https://mcp.coinlore.com/mcp
```

See the [MCP server documentation](https://www.coinlore.com/crypto-mcp-server) for setup in each client.

## Examples

```dart
// Prices by slug, symbol or ID, in several currencies
await client.price(['bitcoin', 'eth', 90], vs: ['usd', 'eur'], include: ['change_24h']);

// Full quotes: price, market cap, volume, supply and 1h/24h/7d changes
await client.ticker([90, 80]);

// Find a coin by name or token contract address
await client.search('solana');
await client.search('0xdac17f958d2ee523a2206206994597c13d831ec7');

// Every coin's quote, 100 per request
await for (final quote in client.streamTickers()) {
  print('${quote.rank} ${quote.symbol} ${quote.priceUsd}');
}

// Daily candles, newest first, and the last 24 hours of prices
await client.ohlcv(90, limit: 30);
await client.history(90, interval: '30m');

// Price series with timestamps, ready for a chart
final series = (await client.sparklines(['bitcoin'], period: '7d')).series['bitcoin']!;
// series.times[i] and series.prices[i]

// Coin details, markets, technicals, forecast and liquidity
await client.coinInfo(90);
await client.markets(90);
await client.technicals(90);   // daily rating: strong_buy ... strong_sell
await client.forecast(90);     // model projections, not guaranteed prices
await client.liquidity(90);    // rating and data quality

// Compare coins and convert amounts
await client.compare([90, 'ethereum'], days: 90);
await client.convert('bitcoin', 'EUR', amount: 0.25);

// Market overview
await client.globalMarket();
await client.fearAndGreed();
await client.movers(sort: '24h');

// Oversold large caps with a bullish rating
final oversold = await client
    .streamScreener(const ScreenerOptions(maxRsi: 30, minMarketCap: 1e9, rating: 'bullish'))
    .toList();
```

In a Flutter widget:

```dart
FutureBuilder(
  future: client.ticker([90]),
  builder: (context, snapshot) => Text(
    snapshot.hasData ? '\$${snapshot.data!.data.first.priceUsd!.toStringAsFixed(2)}' : '…',
  ),
)
```

## Methods

| Method | Route |
| --- | --- |
| `price(ids, vs:, include:)` | `/api/v2/price/` |
| `search(query, includeMarket:)` | `/api/v2/search/` |
| `assets()` | `/api/v2/assets/` |
| `ticker(ids, currency:, currencies:)` | `/api/v2/ticker/` |
| `tickers(start:, limit:, currency:, currencies:)`, `streamTickers(...)` | `/api/v2/tickers/` |
| `coinInfo(coinId)` | `/api/v2/coin/info/` |
| `ohlcv(coinId, limit:)` | `/api/v2/coin/ohlcv/` |
| `history(coinId, interval:, limit:)` | `/api/v2/coin/history/` |
| `sparklines(ids, period:)` | `/api/v2/sparklines/` |
| `markets(coinId)` | `/api/v2/coin/markets/` |
| `technicals(coinId)` | `/api/v2/coin/technicals/` |
| `forecast(coinId)` | `/api/v2/coin/forecast/` |
| `liquidity(coinId)` | `/api/v2/coin/liquidity/` |
| `performance(coinId)` | `/api/v2/performance/` |
| `socialStats(coinId)` | `/api/v2/coin/social_stats/` |
| `compare(ids, days:)` | `/api/v2/compare/` |
| `currencies()` | `/api/v2/currencies/` |
| `convert(from, to, amount:)` | `/api/v2/convert/` |
| `sectors()` | `/api/v2/sectors/` |
| `sector(sectorId, start:, limit:)`, `streamSector(sectorId)` | `/api/v2/sector/` |
| `exchanges()` | `/api/v2/exchanges/` |
| `exchange(exchangeId)` | `/api/v2/exchange/` |
| `globalMarket()` | `/api/v2/global/` |
| `fearAndGreed()` | `/api/v2/fear-and-greed/` |
| `movers(sort:)` | `/api/v2/movers/` |
| `screener(options)`, `streamScreener(options)` | `/api/v2/screener/` |

`socialStats`, `compare` and `exchange` return their data as a JSON map. `get(path, params)` calls any v2 route, including ones added after this release. `getCsv(path, params)` returns CSV text from routes that support it (`price`, `tickers`, `coin/ohlcv`, `coin/history`):

```dart
final info = await client.get('coin/info', {'id': 90});
final csv = await client.getCsv('coin/ohlcv', {'coin': 90, 'limit': 365});
```

## Errors

Every exception is a `CoinLoreException`.

```dart
try {
  await client.forecast(12345);
} on NotFoundException catch (e) {
  print(e.errorCode);   // coin_not_found or forecast_not_available
} on CoinLoreException catch (e) {
  print('Request failed: ${e.message}');
}
```

| Exception | When |
| --- | --- |
| `InvalidParameterException` | HTTP 400, a missing or invalid parameter |
| `NotFoundException` | HTTP 404: unknown coin, exchange or sector, or no data such as `technicals_not_available` |
| `RateLimitException` | HTTP 429 |
| `DataUnavailableException` | HTTP 503, data temporarily unavailable |
| `ServerException` | Other HTTP 5xx |
| `ApiException` | Base of the above; has `statusCode`, `errorCode` and `body` |
| `ConnectionException` | The API could not be reached or did not answer in time; `isTimeout` tells which |
| `CoinLoreException` | Base of every exception here |

Network errors and HTTP 429, 502, 503 and 504 responses are retried twice with backoff, following `Retry-After` when sent. Other errors are thrown at once.

## Data freshness and fair use

Prices are refreshed every few minutes, not tick by tick, and responses can be cached briefly on the way to you. Quote responses include `meta.syncedAt`, the time of the price snapshot they come from. Daily data such as OHLCV candles, technical ratings and forecasts update once a day.

The public API has no monthly request quotas. Fair-use and rate limits may apply: keep to around one request per second, cache results you reuse, and avoid polling the same route more often than the data changes. In an app with many users, refresh on a timer of a minute or more rather than on every rebuild. Requests that hit a rate limit throw `RateLimitException` after the automatic retries.

## Options

```dart
final client = CoinLore(
  baseUrl: 'https://api.coinlore.net',   // the default
  timeout: const Duration(seconds: 10),  // per attempt
  maxRetries: 2,                         // 0 disables retries
  userAgent: 'my-app/1.0',
);
```

Requests go to the official API host, `https://api.coinlore.net`. Change `baseUrl` only to route requests through your own proxy or mirror. `httpClient` accepts your own `http.Client`, such as one shared across your app; the client then leaves closing it to you. In browsers, the `User-Agent` header is left out, because browsers do not allow setting it.

## Development

```bash
dart test                                         # unit tests
COINLORE_LIVE=1 dart test                         # also calls the real API
dart analyze && dart format --set-exit-if-changed .
```

## License

MIT
