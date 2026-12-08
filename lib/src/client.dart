import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'exceptions.dart';
import 'json.dart';
import 'models.dart';

/// This library's version, sent in the User-Agent header.
const String packageVersion = '1.0.0';

/// The official API host.
const String defaultBaseUrl = 'https://api.coinlore.net';

// True when compiled to JavaScript or WebAssembly for a browser, where the
// User-Agent header cannot be set.
const bool _isWeb = bool.fromEnvironment('dart.library.js_interop');

/// Client for the CoinLore cryptocurrency API v2. Create one and share it;
/// call [close] when done.
///
/// ```dart
/// final client = CoinLore();
/// final prices = await client.price(['bitcoin', 'ethereum']);
/// print(prices.data['bitcoin']!.prices['USD']);
/// client.close();
/// ```
class CoinLore {
  /// Creates a client.
  ///
  /// [baseUrl] is the API host, default [defaultBaseUrl]; change it only to
  /// route requests through your own proxy or mirror. [timeout] limits each
  /// attempt. [maxRetries] extra attempts follow a network error or an HTTP
  /// 429, 502, 503 or 504 response; the first waits [retryBackoff], doubled for
  /// each later attempt up to 8 seconds, with jitter, unless a `Retry-After`
  /// header says otherwise (up to 30 seconds). [apiKey] is sent as `X-API-Key`;
  /// the public API needs none. [userAgent] is added to the User-Agent header.
  /// Pass your own [httpClient] to share connections or add a proxy; it is then
  /// yours to close.
  CoinLore({
    String baseUrl = defaultBaseUrl,
    this.timeout = const Duration(seconds: 10),
    this.maxRetries = 2,
    this.retryBackoff = const Duration(milliseconds: 500),
    this.apiKey,
    String? userAgent,
    http.Client? httpClient,
  })  : baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
        userAgent = userAgent == null || userAgent.isEmpty
            ? 'coinlore-crypto-api-dart/$packageVersion'
            : 'coinlore-crypto-api-dart/$packageVersion $userAgent',
        _http = httpClient ?? http.Client(),
        _ownsHttp = httpClient == null;

  /// The API host, without /api/v2.
  final String baseUrl;

  /// How long each attempt may take.
  final Duration timeout;

  /// Extra attempts after a temporary failure.
  final int maxRetries;

  /// The first retry wait.
  final Duration retryBackoff;

  /// The optional key sent as X-API-Key.
  final String? apiKey;

  /// The User-Agent header sent, except in browsers.
  final String userAgent;

  final http.Client _http;
  final bool _ownsHttp;

  /// Closes the HTTP client, if this client created it.
  void close() {
    if (_ownsHttp) _http.close();
  }

  // ---------------------------------------------------------------- coins

  /// Prices for up to 100 coins by ID, slug or symbol, keyed by each
  /// identifier as given. [vs] lists up to 10 currency codes (default USD;
  /// `btc` is supported); [include] any of `market_cap`, `volume_24h` and
  /// `change_24h`. Unknown identifiers are listed in [PriceMeta.notFound].
  Future<ApiResponse<Map<String, PriceEntry>, PriceMeta>> price(List<Object> ids,
      {List<String>? vs, List<String>? include}) async {
    final json = await _json('price', {'ids': ids, 'vs': vs, 'include': include});
    final data = {for (final e in asMap(json['data']).entries) e.key: PriceEntry.fromJson(asMap(e.value))};
    return ApiResponse(data, PriceMeta.fromJson(asMap(json['meta'])));
  }

  /// Coins matching a name, symbol, slug or token contract address, best match
  /// first (up to 20). [includeMarket] adds price_usd and percent_change_24h.
  Future<ApiResponse<List<SearchResult>, JsonMap>> search(String query, {bool includeMarket = false}) =>
      _list('search', {'q': query, 'include': includeMarket ? 'market' : null}, SearchResult.fromJson);

  /// The asset directory.
  Future<ApiResponse<List<Asset>, JsonMap>> assets() => _list('assets', {}, Asset.fromJson);

  /// Quotes for up to 100 coin IDs, in request order. [currency] (such as EUR)
  /// adds price, market_cap and volume_24h in that currency; [currencies] adds
  /// prices for up to 10. Use one or the other.
  Future<ApiResponse<List<Quote>, QuoteMeta>> ticker(List<Object> ids, {String? currency, List<String>? currencies}) =>
      _quotes('ticker', {'id': ids, 'currency': currency, 'currencies': currencies}, Quote.fromJson);

  /// One page of quotes for all coins, by rank. [QuoteMeta.nextStart] is the
  /// next page's start, or null at the end. See [streamTickers].
  Future<ApiResponse<List<Quote>, QuoteMeta>> tickers(
          {int start = 0, int limit = 100, String? currency, List<String>? currencies}) =>
      _quotes(
          'tickers', {'start': start, 'limit': limit, 'currency': currency, 'currencies': currencies}, Quote.fromJson);

  /// Every coin's quote, fetching pages of [limit] as the stream is listened to.
  ///
  /// ```dart
  /// await for (final quote in client.streamTickers()) {
  ///   print('${quote.rank} ${quote.symbol} ${quote.priceUsd}');
  /// }
  /// ```
  Stream<Quote> streamTickers({int limit = 100, String? currency, List<String>? currencies}) =>
      _pages(0, (start) => tickers(start: start, limit: limit, currency: currency, currencies: currencies));

  /// Coin details, links, supply, price milestones, sectors and contracts.
  Future<ApiResponse<CoinInfo, JsonMap>> coinInfo(Object coinId) =>
      _one('coin/info', {'id': coinId}, CoinInfo.fromJson);

  /// Daily USD candles, newest first. [limit] is 1-365, default 365.
  Future<ApiResponse<List<Candle>, JsonMap>> ohlcv(Object coinId, {int? limit}) =>
      _list('coin/ohlcv', {'coin': coinId, 'limit': limit}, Candle.fromJson);

  /// USD prices over the last 24 hours, oldest first. [interval] is `1h`
  /// (default, up to 24 points) or `30m` (up to 48).
  Future<ApiResponse<List<PricePoint>, JsonMap>> history(Object coinId, {String? interval, int? limit}) =>
      _list('coin/history', {'id': coinId, 'interval': interval, 'limit': limit}, PricePoint.fromJson);

  /// Chart-ready USD price series for up to 20 coins. [period] is `24h`, `7d`
  /// (default), `30d`, `90d` or `1y`.
  Future<Sparklines> sparklines(List<Object> ids, {String? period}) async =>
      Sparklines.fromJson(await _json('sparklines', {'ids': ids, 'period': period}));

  /// Up to 50 markets for a coin, highest USD volume first.
  Future<ApiResponse<List<Market>, JsonMap>> markets(Object coinId) =>
      _list('coin/markets', {'id': coinId}, Market.fromJson);

  /// The daily technical rating, signal counts and indicators. Throws
  /// [NotFoundException] with code `technicals_not_available` when the coin has
  /// no current data.
  Future<ApiResponse<Technicals, JsonMap>> technicals(Object coinId) =>
      _unwrapped('coin/technicals', {'id': coinId}, Technicals.fromJson);

  /// Model price projections: tomorrow, 7 days and coming years. They are
  /// model output, not guaranteed prices. Throws [NotFoundException] with code
  /// `forecast_not_available` when the coin has none.
  Future<ApiResponse<Forecast, ForecastMeta>> forecast(Object coinId) async {
    final json = await _json('coin/forecast', {'id': coinId});
    return ApiResponse(Forecast.fromJson(asMap(json['data'])), ForecastMeta.fromJson(asMap(json['meta'])));
  }

  /// Liquidity rating, active exchange and pair counts, and data quality.
  Future<ApiResponse<Liquidity, JsonMap>> liquidity(Object coinId) =>
      _one('coin/liquidity', {'id': coinId}, Liquidity.fromJson);

  /// 7d, 30d, 90d, 1y and YTD returns, ATH drawdown and 30-day volatility.
  Future<ApiResponse<Performance, JsonMap>> performance(Object coinId) =>
      _unwrapped('performance', {'id': coinId}, Performance.fromJson);

  /// Reddit and Twitter statistics.
  Future<ApiResponse<JsonMap, JsonMap>> socialStats(Object coinId) =>
      _one('coin/social_stats', {'id': coinId}, (m) => m);

  /// Compares 2 to 5 coins: returns, volatility, drawdown, correlation and a
  /// normalized chart. [days] is 7-365, default 90.
  Future<ApiResponse<JsonMap, JsonMap>> compare(List<Object> ids, {int? days}) =>
      _one('compare', {'ids': ids, 'days': days}, (m) => m);

  // ---------------------------------------------------------------- currencies

  /// Supported currency codes and their rates per USD.
  Future<ApiResponse<List<Currency>, JsonMap>> currencies() => _list('currencies', {}, Currency.fromJson);

  /// Converts [amount] (default 1) of a coin to another coin or a fiat
  /// currency. [from] is a coin ID or slug; [to] a coin ID, slug or currency
  /// code.
  Future<ApiResponse<Conversion, JsonMap>> convert(Object from, Object to, {num? amount}) =>
      _one('convert', {'from': from, 'to': to, 'amount': amount}, Conversion.fromJson);

  // ---------------------------------------------------------------- sectors

  /// Every sector with its member count, market cap, volume and change.
  Future<ApiResponse<List<Sector>, JsonMap>> sectors() => _list('sectors', {}, Sector.fromJson);

  /// One page of a sector's member quotes, by market cap. See [streamSector].
  Future<ApiResponse<List<Quote>, QuoteMeta>> sector(String sectorId, {int start = 0, int limit = 100}) =>
      _quotes('sector', {'id': sectorId, 'start': start, 'limit': limit}, Quote.fromJson);

  /// Every member quote of a sector, fetching pages as needed.
  Stream<Quote> streamSector(String sectorId) => _pages(0, (start) => sector(sectorId, start: start));

  // ---------------------------------------------------------------- exchanges

  /// The exchange directory.
  Future<ApiResponse<List<Exchange>, JsonMap>> exchanges() => _list('exchanges', {}, Exchange.fromJson);

  /// Exchange details and up to 100 trading pairs.
  Future<ApiResponse<JsonMap, JsonMap>> exchange(Object exchangeId) => _one('exchange', {'id': exchangeId}, (m) => m);

  // ---------------------------------------------------------------- overview

  /// Total market cap and volume, dominance and 24-hour changes.
  Future<ApiResponse<GlobalMarket, JsonMap>> globalMarket() => _one('global', {}, GlobalMarket.fromJson);

  /// The Crypto Fear & Greed Index (0-100) from alternative.me.
  Future<ApiResponse<FearAndGreed, JsonMap>> fearAndGreed() => _one('fear-and-greed', {}, FearAndGreed.fromJson);

  /// Up to 20 biggest winners and losers. [sort] is `1h`, `24h` (default) or
  /// `7d`.
  Future<ApiResponse<Movers, JsonMap>> movers({String? sort}) => _one('movers', {'sort': sort}, Movers.fromJson);

  /// Coins matching every given filter.
  Future<ApiResponse<List<ScreenerRow>, QuoteMeta>> screener([ScreenerOptions options = const ScreenerOptions()]) =>
      _quotes(
          'screener',
          {
            'min_rsi': options.minRsi,
            'max_rsi': options.maxRsi,
            'min_volume': options.minVolume,
            'min_market_cap': options.minMarketCap,
            'category': options.category,
            'rating': options.rating,
            'sort': options.sort,
            'order': options.order,
            'start': options.start,
            'limit': options.limit ?? 20,
          },
          ScreenerRow.fromJson);

  /// Every coin matching the filters, fetching pages of
  /// [ScreenerOptions.limit] (default 100) as needed.
  Stream<ScreenerRow> streamScreener([ScreenerOptions options = const ScreenerOptions()]) {
    final base = options.copyWith(limit: options.limit ?? 100);
    return _pages(base.start, (start) => screener(base.copyWith(start: start)));
  }

  // ---------------------------------------------------------------- raw access

  /// Calls any v2 route and returns its decoded JSON. [path] is relative to
  /// /api/v2/, such as `coin/info`. Null values are left out and lists are
  /// joined with commas. Use it for routes added after this release.
  Future<JsonMap> get(String path, [Map<String, Object?> params = const {}]) => _json(path, params);

  /// Calls a route as CSV and returns the text. Supported by price, tickers,
  /// coin/ohlcv and coin/history.
  Future<String> getCsv(String path, [Map<String, Object?> params = const {}]) =>
      _request(path, {...params, 'format': 'csv'});

  /// The full URL for a route and parameters.
  Uri url(String path, [Map<String, Object?> params = const {}]) {
    final query = <String>[];
    params.forEach((key, value) {
      final text = queryValue(value);
      if (text != null) query.add('${_encode(key)}=${_encode(text)}');
    });
    final trimmed = path.replaceAll(RegExp(r'^/+|/+$'), '');
    return Uri.parse('$baseUrl/api/v2/$trimmed/${query.isEmpty ? '' : '?${query.join('&')}'}');
  }

  // ---------------------------------------------------------------- internals

  Future<ApiResponse<List<T>, JsonMap>> _list<T>(
      String path, Map<String, Object?> params, T Function(JsonMap) parse) async {
    final json = await _json(path, params);
    return ApiResponse(readList(json['data'], parse), asMap(json['meta']));
  }

  Future<ApiResponse<List<T>, QuoteMeta>> _quotes<T>(
      String path, Map<String, Object?> params, T Function(JsonMap) parse) async {
    final json = await _json(path, params);
    return ApiResponse(readList(json['data'], parse), QuoteMeta.fromJson(asMap(json['meta'])));
  }

  Future<ApiResponse<T, JsonMap>> _one<T>(String path, Map<String, Object?> params, T Function(JsonMap) parse) async {
    final json = await _json(path, params);
    return ApiResponse(parse(asMap(json['data'])), asMap(json['meta']));
  }

  // /coin/technicals/ and /performance/ return their fields at the top level,
  // unlike every other v2 route. Accept both shapes.
  Future<ApiResponse<T, JsonMap>> _unwrapped<T>(
      String path, Map<String, Object?> params, T Function(JsonMap) parse) async {
    final json = await _json(path, params);
    if (json['data'] is Map) return ApiResponse(parse(asMap(json['data'])), asMap(json['meta']));
    return ApiResponse(parse(json), <String, dynamic>{});
  }

  Stream<T> _pages<T>(int start, Future<ApiResponse<List<T>, QuoteMeta>> Function(int start) fetch) async* {
    int? next = start;
    while (next != null) {
      final current = next;
      final page = await fetch(current);
      yield* Stream.fromIterable(page.data);
      final nextStart = page.meta.nextStart;
      // Stop at the end, and guard against a page that would not move forward.
      next = nextStart != null && nextStart > current ? nextStart : null;
    }
  }

  Future<JsonMap> _json(String path, Map<String, Object?> params) async {
    final body = await _request(path, params);
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException catch (e) {
      throw CoinLoreException('The API returned invalid JSON for $path: ${e.message}', e);
    }
    if (decoded is! Map) throw CoinLoreException('The API returned unexpected JSON for $path');
    return decoded.cast<String, dynamic>();
  }

  Future<String> _request(String path, Map<String, Object?> params) async {
    final uri = url(path, params);
    final headers = <String, String>{
      'Accept': 'application/json, text/csv',
      if (!_isWeb) 'User-Agent': userAgent,
      if (apiKey != null && apiKey!.isNotEmpty) 'X-API-Key': apiKey!,
    };
    for (var attempt = 0;; attempt++) {
      final http.Response response;
      try {
        response = await _http.get(uri, headers: headers).timeout(timeout);
      } catch (e) {
        if (e is! TimeoutException && e is! http.ClientException && !_isNetworkError(e)) rethrow;
        final timedOut = e is TimeoutException;
        if (attempt < maxRetries && !_isCertificateError(e)) {
          await Future<void>.delayed(retryDelay(attempt, null, retryBackoff));
          continue;
        }
        final reason = timedOut ? 'no response within ${timeout.inMilliseconds} ms' : '$e';
        throw ConnectionException('Could not reach $uri: $reason', e, isTimeout: timedOut);
      }
      final status = response.statusCode;
      if (status >= 200 && status < 300) return utf8.decode(response.bodyBytes, allowMalformed: true);
      if ((status == 429 || status >= 502 && status <= 504) && attempt < maxRetries) {
        await Future<void>.delayed(retryDelay(attempt, response.headers['retry-after'], retryBackoff));
        continue;
      }
      throw _apiError(status, utf8.decode(response.bodyBytes, allowMalformed: true));
    }
  }

  static ApiException _apiError(int status, String body) {
    String? code;
    var message = 'HTTP $status';
    try {
      final error = asMap(asMap(jsonDecode(body))['error']);
      if (error['code'] is String) code = error['code'] as String;
      if (error['message'] is String) message = error['message'] as String;
    } on FormatException {
      // Not JSON, such as a proxy's error page: the status alone is enough.
    }
    return ApiException.fromStatus(status, code, message, body);
  }

  // dart:io errors such as SocketException, named by type so this library
  // still compiles for the web.
  static bool _isNetworkError(Object e) => const [
        'SocketException',
        'HttpException',
        'HandshakeException',
        'TlsException'
      ].contains(e.runtimeType.toString());

  static bool _isCertificateError(Object e) {
    final text = '${e.runtimeType} $e';
    return text.contains('HandshakeException') || text.contains('CERTIFICATE_VERIFY_FAILED');
  }

  static String _encode(String text) => Uri.encodeComponent(text).replaceAll('%2C', ',');
}

/// The wait before retry number [attempt] (from 0): [retryAfter] seconds when
/// the API sent a usable Retry-After header (at most 30), otherwise [backoff]
/// doubled per attempt up to 8 seconds, with jitter.
Duration retryDelay(int attempt, String? retryAfter, Duration backoff) {
  final seconds = retryAfter == null ? null : double.tryParse(retryAfter.trim());
  if (seconds != null && seconds.isFinite) {
    return Duration(milliseconds: (seconds.clamp(0, 30) * 1000).round());
  }
  final base = min(8000.0, backoff.inMicroseconds / 1000 * pow(2, min(attempt, 16)));
  return Duration(microseconds: (base * (0.5 + _random.nextDouble() / 2) * 1000).round());
}

final _random = Random();

/// A query value: lists are joined with commas; null and empty values are
/// left out; numbers never use exponents, which the API does not accept.
String? queryValue(Object? value) {
  if (value == null) return null;
  if (value is Iterable) {
    final parts = value.map(queryValue).whereType<String>().toList();
    return parts.isEmpty ? null : parts.join(',');
  }
  if (value is double) return value.isFinite ? plainNumber(value) : null;
  final text = value.toString();
  return text.isEmpty ? null : text;
}

/// [value] as plain decimal text, such as 0.0000001 for 1e-7.
String plainNumber(double value) {
  if (value == value.roundToDouble() && value.abs() < 1e15) return value.toInt().toString();
  var text = value.toString();
  final negative = text.startsWith('-');
  if (negative) text = text.substring(1);
  final parts = text.split(RegExp('[eE]'));
  final exponent = parts.length > 1 ? int.parse(parts[1]) : 0;
  final mantissa = parts[0].split('.');
  final digits = mantissa[0] + (mantissa.length > 1 ? mantissa[1] : '');
  final point = mantissa[0].length + exponent;
  var out = point <= 0
      ? '0.${'0' * -point}$digits'
      : point >= digits.length
          ? digits + '0' * (point - digits.length)
          : '${digits.substring(0, point)}.${digits.substring(point)}';
  if (out.contains('.')) out = out.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  out = out.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  return out == '0' ? '0' : (negative ? '-$out' : out);
}
