import 'json.dart';

// Shapes of the API v2 responses. Prices, volumes, supplies and percentage
// changes are decimal strings in the API and doubles here; every model keeps
// the API's JSON in `raw`, so the exact text is never lost. A field the API
// leaves out or sends as null is null.

/// A v2 API response: the route's [data] and its [meta]data, such as sync
/// times and pagination.
class ApiResponse<D, M> {
  /// Creates a response.
  const ApiResponse(this.data, this.meta);

  /// The route's data.
  final D data;

  /// Metadata such as `synced_at`, pagination and sources.
  final M meta;
}

/// A coin's market data, as returned by ticker, tickers, sector and movers.
class Quote {
  /// Reads a quote from JSON.
  Quote.fromJson(this.raw)
      : id = readString(raw['id']) ?? '',
        symbol = readString(raw['symbol']),
        name = readString(raw['name']),
        nameId = readString(raw['nameid']),
        rank = readInt(raw['rank']),
        priceUsd = readDouble(raw['price_usd']),
        priceBtc = readDouble(raw['price_btc']),
        percentChange1h = readDouble(raw['percent_change_1h']),
        percentChange24h = readDouble(raw['percent_change_24h']),
        percentChange7d = readDouble(raw['percent_change_7d']),
        marketCapUsd = readDouble(raw['market_cap_usd']),
        volume24hUsd = readDouble(raw['volume_24h_usd']),
        circulatingSupply = readDouble(raw['circulating_supply']),
        totalSupply = readDouble(raw['total_supply']),
        maxSupply = readDouble(raw['max_supply']),
        price = readDouble(raw['price']),
        marketCap = readDouble(raw['market_cap']),
        volume24h = readDouble(raw['volume_24h']),
        prices = raw['prices'] is Map ? readDoubleMap(raw['prices']) : null;

  /// The API's JSON for this quote.
  final JsonMap raw;

  /// CoinLore's coin ID, such as "90" for Bitcoin.
  final String id;

  /// Ticker symbol, such as BTC.
  final String? symbol;

  /// Display name.
  final String? name;

  /// URL slug, such as bitcoin.
  final String? nameId;

  /// Rank by market cap.
  final int? rank;

  /// Price in USD.
  final double? priceUsd;

  /// Price in BTC.
  final double? priceBtc;

  /// Price change over 1 hour, in percent.
  final double? percentChange1h;

  /// Price change over 24 hours, in percent.
  final double? percentChange24h;

  /// Price change over 7 days, in percent.
  final double? percentChange7d;

  /// Market cap in USD.
  final double? marketCapUsd;

  /// 24-hour trading volume in USD.
  final double? volume24hUsd;

  /// Circulating supply.
  final double? circulatingSupply;

  /// Total supply.
  final double? totalSupply;

  /// Maximum supply, or null when unlimited or unknown.
  final double? maxSupply;

  /// Price in the requested `currency`.
  final double? price;

  /// Market cap in the requested `currency`.
  final double? marketCap;

  /// 24-hour volume in the requested `currency`.
  final double? volume24h;

  /// Prices in the requested `currencies`, keyed by uppercase code.
  final Map<String, double?>? prices;
}

/// A coin matching the screener filters.
class ScreenerRow extends Quote {
  /// Reads a screener row from JSON.
  ScreenerRow.fromJson(super.raw)
      : volumeChange24h = readDouble(raw['volume_change_24h']),
        sectorIds = readStrings(raw['sector_ids']),
        rsi14 = readDouble(raw['rsi_14']),
        rating = readString(raw['rating']),
        technicalUpdatedAt = readTime(raw['technical_updated_at']),
        super.fromJson();

  /// 24-hour volume change in percent.
  final double? volumeChange24h;

  /// The coin's sector IDs.
  final List<String> sectorIds;

  /// Daily RSI(14).
  final double? rsi14;

  /// Daily technical rating.
  final String? rating;

  /// Time of the technical data.
  final DateTime? technicalUpdatedAt;
}

/// Metadata of quote lists. Pagination fields are set by paged routes.
class QuoteMeta {
  /// Reads metadata from JSON.
  QuoteMeta.fromJson(this.raw)
      : syncedAt = readTime(raw['synced_at']),
        start = readInt(raw['start']),
        limit = readInt(raw['limit']),
        total = readInt(raw['total']),
        nextStart = readInt(raw['next_start']),
        currency = readString(raw['currency']),
        ratePerUsd = readDouble(raw['rate_per_usd']),
        sector = raw['sector'] is Map ? Sector.fromJson(asMap(raw['sector'])) : null;

  /// The API's JSON.
  final JsonMap raw;

  /// Time of the price snapshot.
  final DateTime? syncedAt;

  /// Offset of this page.
  final int? start;

  /// Page size.
  final int? limit;

  /// Total number of results.
  final int? total;

  /// Start of the next page, or null at the end.
  final int? nextStart;

  /// The requested currency.
  final String? currency;

  /// The requested currency's rate per USD.
  final double? ratePerUsd;

  /// The sector, for sector pages.
  final Sector? sector;
}

/// One coin's prices from price, keyed by uppercase currency code.
class PriceEntry {
  /// Reads a price entry from JSON.
  PriceEntry.fromJson(this.raw)
      : id = readString(raw['id']) ?? '',
        symbol = readString(raw['symbol']),
        name = readString(raw['name']),
        nameId = readString(raw['nameid']),
        prices = readDoubleMap(raw['prices']),
        marketCap = raw['market_cap'] is Map ? readDoubleMap(raw['market_cap']) : null,
        volume24h = raw['volume_24h'] is Map ? readDoubleMap(raw['volume_24h']) : null,
        percentChange24h = readDouble(raw['percent_change_24h']);

  /// The API's JSON.
  final JsonMap raw;

  /// CoinLore's coin ID.
  final String id;

  /// Ticker symbol.
  final String? symbol;

  /// Display name.
  final String? name;

  /// URL slug.
  final String? nameId;

  /// Prices keyed by uppercase currency code, such as USD.
  final Map<String, double?> prices;

  /// Market caps, when `include` has market_cap.
  final Map<String, double?>? marketCap;

  /// 24-hour volumes, when `include` has volume_24h.
  final Map<String, double?>? volume24h;

  /// 24-hour change in percent, when `include` has change_24h.
  final double? percentChange24h;
}

/// Metadata of price. [notFound] lists identifiers that matched no coin.
class PriceMeta {
  /// Reads metadata from JSON.
  PriceMeta.fromJson(this.raw)
      : syncedAt = readTime(raw['synced_at']),
        vs = readStrings(raw['vs']),
        notFound = readStrings(raw['not_found']);

  /// The API's JSON.
  final JsonMap raw;

  /// Time of the price snapshot.
  final DateTime? syncedAt;

  /// The currencies returned.
  final List<String> vs;

  /// Identifiers that matched no coin.
  final List<String> notFound;
}

/// A token contract address on a chain.
class Contract {
  /// Reads a contract from JSON.
  Contract.fromJson(JsonMap raw)
      : chain = readString(raw['chain']),
        address = readString(raw['address']);

  /// The chain, such as ethereum.
  final String? chain;

  /// The contract address.
  final String? address;
}

/// A coin found by search.
class SearchResult {
  /// Reads a search result from JSON.
  SearchResult.fromJson(this.raw)
      : id = readString(raw['id']) ?? '',
        symbol = readString(raw['symbol']),
        name = readString(raw['name']),
        nameId = readString(raw['nameid']),
        rank = readInt(raw['rank']),
        logo = readString(raw['logo']),
        type = readString(raw['type']),
        priceUsd = readDouble(raw['price_usd']),
        percentChange24h = readDouble(raw['percent_change_24h']),
        updatedAt = readTime(raw['updated_at']),
        contracts = readList(raw['contracts'], Contract.fromJson);

  /// The API's JSON.
  final JsonMap raw;

  /// CoinLore's coin ID.
  final String id;

  /// Ticker symbol.
  final String? symbol;

  /// Display name.
  final String? name;

  /// URL slug.
  final String? nameId;

  /// Rank by market cap.
  final int? rank;

  /// Logo URL.
  final String? logo;

  /// coin or token.
  final String? type;

  /// Price in USD, with includeMarket.
  final double? priceUsd;

  /// 24-hour change in percent, with includeMarket.
  final double? percentChange24h;

  /// Time of the price, with includeMarket.
  final DateTime? updatedAt;

  /// Contract addresses, when found by address.
  final List<Contract> contracts;
}

/// An entry of the asset directory.
class Asset {
  /// Reads an asset from JSON.
  Asset.fromJson(JsonMap raw)
      : id = readString(raw['id']) ?? '',
        symbol = readString(raw['symbol']),
        name = readString(raw['name']),
        nameId = readString(raw['nameid']),
        rank = readInt(raw['rank']);

  /// CoinLore's coin ID.
  final String id;

  /// Ticker symbol.
  final String? symbol;

  /// Display name.
  final String? name;

  /// URL slug.
  final String? nameId;

  /// Rank by market cap.
  final int? rank;
}

/// A coin's details.
class CoinInfo {
  /// Reads coin details from JSON.
  CoinInfo.fromJson(this.raw)
      : id = readString(raw['id']) ?? '',
        symbol = readString(raw['symbol']),
        name = readString(raw['name']),
        nameId = readString(raw['nameid']),
        rank = readInt(raw['rank']),
        logo = readString(raw['logo']),
        website = readString(raw['website']),
        twitter = readString(raw['twitter']),
        explorer = readString(raw['explorer']),
        contracts = readList(raw['contracts'], Contract.fromJson),
        ath = readDouble(raw['ath']),
        athDate = readString(raw['ath_date']),
        circulatingSupply = readDouble(raw['circulating_supply']),
        totalSupply = readDouble(raw['total_supply']),
        maxSupply = readDouble(raw['max_supply']),
        startDate = readString(raw['startdate']),
        platform = readString(raw['platform']),
        sectorIds = readStrings(raw['sector_ids']),
        firstPrice = readDouble(raw['first_price']),
        firstPriceDate = readString(raw['first_price_date']);

  /// The API's JSON.
  final JsonMap raw;

  /// CoinLore's coin ID.
  final String id;

  /// Ticker symbol.
  final String? symbol;

  /// Display name.
  final String? name;

  /// URL slug.
  final String? nameId;

  /// Rank by market cap.
  final int? rank;

  /// Logo URL.
  final String? logo;

  /// Official website.
  final String? website;

  /// Twitter / X account.
  final String? twitter;

  /// Block explorer.
  final String? explorer;

  /// Token contracts.
  final List<Contract> contracts;

  /// All-time high in USD.
  final double? ath;

  /// Date of the all-time high.
  final String? athDate;

  /// Circulating supply.
  final double? circulatingSupply;

  /// Total supply.
  final double? totalSupply;

  /// Maximum supply.
  final double? maxSupply;

  /// Launch date, when known.
  final String? startDate;

  /// Platform chain for tokens, when known.
  final String? platform;

  /// The coin's sector IDs.
  final List<String> sectorIds;

  /// First recorded price in USD.
  final double? firstPrice;

  /// Date of the first recorded price.
  final String? firstPriceDate;
}

/// A daily USD OHLCV candle.
class Candle {
  /// Reads a candle from JSON.
  Candle.fromJson(this.raw)
      : time = readTime(raw['time']),
        open = readDouble(raw['open']),
        high = readDouble(raw['high']),
        low = readDouble(raw['low']),
        close = readDouble(raw['close']),
        volume = readDouble(raw['volume']);

  /// The API's JSON.
  final JsonMap raw;

  /// The day, UTC.
  final DateTime? time;

  /// Opening price.
  final double? open;

  /// Highest price.
  final double? high;

  /// Lowest price.
  final double? low;

  /// Closing price.
  final double? close;

  /// Volume in USD.
  final double? volume;
}

/// A USD price at a time.
class PricePoint {
  /// Reads a price point from JSON.
  PricePoint.fromJson(this.raw)
      : time = readTime(raw['time']),
        price = readDouble(raw['price']);

  /// The API's JSON.
  final JsonMap raw;

  /// The time, UTC.
  final DateTime? time;

  /// Price in USD.
  final double? price;
}

/// The sparklines response: series keyed by each identifier as given.
class Sparklines {
  /// Reads sparklines from JSON.
  Sparklines.fromJson(JsonMap raw)
      : period = readString(raw['period']),
        intervalSeconds = readInt(raw['interval_seconds']) ?? 0,
        startAt = readTime(raw['start_at']),
        currency = readString(raw['currency']),
        series = {
          for (final e in asMap(raw['data']).entries)
            e.key: Sparkline._(
              readString(asMap(e.value)['id']) ?? '',
              [for (final p in asList(asMap(e.value)['prices'])) readDouble(p)],
              readTime(raw['start_at']),
              readInt(raw['interval_seconds']) ?? 0,
            ),
        };

  /// The period, such as 7d.
  final String? period;

  /// Seconds between points.
  final int intervalSeconds;

  /// Time of the first point.
  final DateTime? startAt;

  /// Always usd.
  final String? currency;

  /// Series keyed by each identifier as given.
  final Map<String, Sparkline> series;
}

/// A USD price series. A null entry is a gap.
class Sparkline {
  Sparkline._(this.id, this.prices, DateTime? startAt, int intervalSeconds)
      : times = [
          for (var i = 0; i < prices.length; i++)
            (startAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true))
                .add(Duration(seconds: i * intervalSeconds)),
        ];

  /// CoinLore's coin ID.
  final String id;

  /// Prices, one per interval.
  final List<double?> prices;

  /// The time of each price, UTC.
  final List<DateTime> times;
}

/// A trading pair of a coin.
class Market {
  /// Reads a market from JSON.
  Market.fromJson(this.raw)
      : name = readString(raw['name']),
        base = readString(raw['base']),
        quote = readString(raw['quote']),
        price = readDouble(raw['price']),
        priceUsd = readDouble(raw['price_usd']),
        volume = readDouble(raw['volume']),
        volumeUsd = readDouble(raw['volume_usd']),
        time = readTime(raw['time']);

  /// The API's JSON.
  final JsonMap raw;

  /// Exchange name.
  final String? name;

  /// Base symbol.
  final String? base;

  /// Quote symbol.
  final String? quote;

  /// Price in the quote currency.
  final double? price;

  /// Price in USD.
  final double? priceUsd;

  /// Volume in the base currency.
  final double? volume;

  /// Volume in USD.
  final double? volumeUsd;

  /// Last update.
  final DateTime? time;
}

/// A coin's daily technical rating.
class Technicals {
  /// Reads technicals from JSON.
  Technicals.fromJson(this.raw)
      : id = readString(raw['id']) ?? '',
        interval = readString(raw['interval']),
        rating = readString(raw['rating']),
        bullish = readInt(asMap(raw['signals'])['bullish']) ?? 0,
        neutral = readInt(asMap(raw['signals'])['neutral']) ?? 0,
        bearish = readInt(asMap(raw['signals'])['bearish']) ?? 0,
        indicators = readDoubleMap(raw['indicators']),
        updatedAt = readTime(raw['updated_at']);

  /// The API's JSON.
  final JsonMap raw;

  /// CoinLore's coin ID.
  final String id;

  /// The interval, such as 1d.
  final String? interval;

  /// strong_buy, buy, neutral, sell or strong_sell.
  final String? rating;

  /// Bullish signals.
  final int bullish;

  /// Neutral signals.
  final int neutral;

  /// Bearish signals.
  final int bearish;

  /// Indicators such as rsi_14, macd, sma_50, sma_200, ema_20 and adx_14.
  final Map<String, double?> indicators;

  /// Time of the rating.
  final DateTime? updatedAt;
}

/// CoinLore's model price projections. They are model output, not guaranteed
/// prices.
class Forecast {
  /// Reads a forecast from JSON.
  Forecast.fromJson(this.raw)
      : coinId = readString(raw['coin_id']),
        symbol = readString(raw['symbol']),
        currency = readString(raw['currency']),
        tomorrow = readDouble(asMap(raw['short_term'])['tomorrow']),
        days7 = readDouble(asMap(raw['short_term'])['7d']),
        range7dLow = readDouble(asMap(asMap(raw['short_term'])['7d_range'])['low']),
        range7dHigh = readDouble(asMap(asMap(raw['short_term'])['7d_range'])['high']),
        longTerm = readDoubleMap(raw['long_term']);

  /// The API's JSON.
  final JsonMap raw;

  /// CoinLore's coin ID.
  final String? coinId;

  /// Ticker symbol.
  final String? symbol;

  /// Always USD.
  final String? currency;

  /// Projected price tomorrow.
  final double? tomorrow;

  /// Projected price in 7 days.
  final double? days7;

  /// Low end of the projected 7-day range.
  final double? range7dLow;

  /// High end of the projected 7-day range.
  final double? range7dHigh;

  /// Projections keyed by year, such as "2030".
  final Map<String, double?> longTerm;
}

/// Metadata of forecast.
class ForecastMeta {
  /// Reads metadata from JSON.
  ForecastMeta.fromJson(JsonMap raw)
      : modelVersion = readString(raw['model_version']),
        generatedAt = readTime(raw['generated_at']),
        disclaimer = readString(raw['disclaimer']),
        sourceUrl = readString(raw['source_url']);

  /// The model version.
  final String? modelVersion;

  /// When the forecast was made.
  final DateTime? generatedAt;

  /// The forecast disclaimer.
  final String? disclaimer;

  /// The forecast page on coinlore.com.
  final String? sourceUrl;
}

/// A coin's liquidity rating and data quality.
class Liquidity {
  /// Reads liquidity from JSON.
  Liquidity.fromJson(this.raw)
      : coinId = readString(raw['coin_id']),
        symbol = readString(raw['symbol']),
        rating = readString(asMap(raw['liquidity'])['rating']),
        activeExchanges = readInt(asMap(raw['liquidity'])['active_exchanges']) ?? 0,
        activePairs = readInt(asMap(raw['liquidity'])['active_pairs']) ?? 0,
        dataStatus = readString(asMap(raw['data_quality'])['status']),
        isStale = readBool(asMap(raw['data_quality'])['is_stale']) ?? false;

  /// The API's JSON.
  final JsonMap raw;

  /// CoinLore's coin ID.
  final String? coinId;

  /// Ticker symbol.
  final String? symbol;

  /// high, medium, low, very_low or none.
  final String? rating;

  /// Exchanges with recent trades.
  final int activeExchanges;

  /// Pairs with recent trades.
  final int activePairs;

  /// normal, warning, stale or no_data.
  final String? dataStatus;

  /// Whether the data is stale.
  final bool isStale;
}

/// A coin's returns and risk measures, in percent.
class Performance {
  /// Reads performance from JSON.
  Performance.fromJson(this.raw)
      : id = readString(raw['id']) ?? '',
        returns = readDoubleMap(raw['returns']),
        athDrawdownPct = readDouble(raw['ath_drawdown_pct']),
        volatility30dAnnualizedPct = readDouble(raw['volatility_30d_annualized_pct']),
        priceSyncedAt = readTime(raw['price_synced_at']),
        closesThrough = readString(raw['closes_through']);

  /// The API's JSON.
  final JsonMap raw;

  /// CoinLore's coin ID.
  final String id;

  /// Returns keyed by 7d, 30d, 90d, 1y and ytd.
  final Map<String, double?> returns;

  /// Distance below the all-time high.
  final double? athDrawdownPct;

  /// Annualized 30-day volatility.
  final double? volatility30dAnnualizedPct;

  /// Time of the price used.
  final DateTime? priceSyncedAt;

  /// Last daily close used.
  final String? closesThrough;
}

/// The result of convert.
class Conversion {
  /// Reads a conversion from JSON.
  Conversion.fromJson(this.raw)
      : from = asMap(raw['from']),
        to = asMap(raw['to']),
        amount = readDouble(raw['amount']),
        convertedAmount = readDouble(raw['converted_amount']),
        rate = readDouble(raw['rate']);

  /// The API's JSON.
  final JsonMap raw;

  /// The source coin.
  final JsonMap from;

  /// The target coin or currency.
  final JsonMap to;

  /// The amount converted.
  final double? amount;

  /// The result.
  final double? convertedAmount;

  /// Units of [to] per unit of [from].
  final double? rate;
}

/// A supported currency and its rate per USD.
class Currency {
  /// Reads a currency from JSON.
  Currency.fromJson(JsonMap raw)
      : code = readString(raw['code']) ?? '',
        ratePerUsd = readDouble(raw['rate_per_usd']);

  /// Currency code, such as EUR.
  final String code;

  /// Units per USD.
  final double? ratePerUsd;
}

/// A group of coins, such as decentralized-exchange, with its totals.
class Sector {
  /// Reads a sector from JSON.
  Sector.fromJson(JsonMap raw)
      : id = readString(raw['id']) ?? '',
        name = readString(raw['name']),
        coins = readInt(raw['coins']) ?? 0,
        marketCap = readDouble(raw['market_cap']),
        volume24h = readDouble(raw['volume_24h']),
        change24h = readDouble(raw['change_24h']);

  /// Sector ID.
  final String id;

  /// Display name.
  final String? name;

  /// Member count.
  final int coins;

  /// Total market cap in USD.
  final double? marketCap;

  /// Total 24-hour volume in USD.
  final double? volume24h;

  /// 24-hour change in percent.
  final double? change24h;
}

/// An entry of the exchange directory.
class Exchange {
  /// Reads an exchange from JSON.
  Exchange.fromJson(JsonMap raw)
      : id = readString(raw['id']) ?? '',
        name = readString(raw['name']),
        nameId = readString(raw['name_id']),
        volumeUsd = readDouble(raw['volume_usd']),
        activePairs = readInt(raw['active_pairs']) ?? 0,
        url = readString(raw['url']),
        country = readString(raw['country']);

  /// Exchange ID.
  final String id;

  /// Display name.
  final String? name;

  /// URL slug.
  final String? nameId;

  /// 24-hour volume in USD.
  final double? volumeUsd;

  /// Pairs with recent trades.
  final int activePairs;

  /// Website.
  final String? url;

  /// Country.
  final String? country;
}

/// Total market cap and volume, dominance and 24-hour changes.
class GlobalMarket {
  /// Reads global market data from JSON.
  GlobalMarket.fromJson(this.raw)
      : coinsCount = readInt(raw['coins_count']) ?? 0,
        activeMarkets = readInt(raw['active_markets']) ?? 0,
        totalMcap = readDouble(raw['total_mcap']),
        totalVolume = readDouble(raw['total_volume']),
        btcDominance = readDouble(raw['btc_d']),
        ethDominance = readDouble(raw['eth_d']),
        mcapChange = readDouble(raw['mcap_change']),
        volumeChange = readDouble(raw['volume_change']),
        avgChangePercent = readDouble(raw['avg_change_percent']),
        volumeAth = readDouble(raw['volume_ath']),
        mcapAth = readDouble(raw['mcap_ath']);

  /// The API's JSON.
  final JsonMap raw;

  /// Number of coins.
  final int coinsCount;

  /// Number of active markets.
  final int activeMarkets;

  /// Total market cap in USD.
  final double? totalMcap;

  /// Total 24-hour volume in USD.
  final double? totalVolume;

  /// Bitcoin dominance in percent.
  final double? btcDominance;

  /// Ethereum dominance in percent.
  final double? ethDominance;

  /// 24-hour market cap change in percent.
  final double? mcapChange;

  /// 24-hour volume change in percent.
  final double? volumeChange;

  /// Average 24-hour price change in percent.
  final double? avgChangePercent;

  /// All-time high of total volume.
  final double? volumeAth;

  /// All-time high of total market cap.
  final double? mcapAth;
}

/// The Crypto Fear & Greed Index, 0 to 100.
class FearAndGreed {
  /// Reads the index from JSON.
  FearAndGreed.fromJson(JsonMap raw)
      : value = readInt(raw['value']) ?? 0,
        classification = readString(raw['classification']),
        observedAt = readTime(raw['observed_at']);

  /// 0 (extreme fear) to 100 (extreme greed).
  final int value;

  /// Such as Fear or Greed.
  final String? classification;

  /// When the index was observed.
  final DateTime? observedAt;
}

/// The biggest winners and losers.
class Movers {
  /// Reads movers from JSON.
  Movers.fromJson(JsonMap raw)
      : winners = readList(raw['winners'], Quote.fromJson),
        losers = readList(raw['losers'], Quote.fromJson);

  /// Biggest gainers.
  final List<Quote> winners;

  /// Biggest losers.
  final List<Quote> losers;
}

/// Filters of the screener. Bounds are inclusive; null leaves a filter out.
class ScreenerOptions {
  /// Creates screener filters.
  const ScreenerOptions({
    this.minRsi,
    this.maxRsi,
    this.minVolume,
    this.minMarketCap,
    this.category,
    this.rating,
    this.sort,
    this.order,
    this.start = 0,
    this.limit,
  });

  /// Minimum daily RSI(14).
  final num? minRsi;

  /// Maximum daily RSI(14).
  final num? maxRsi;

  /// Minimum 24-hour volume in USD.
  final num? minVolume;

  /// Minimum market cap in USD.
  final num? minMarketCap;

  /// A sector ID from sectors.
  final String? category;

  /// bullish, bearish, or an exact daily rating such as neutral.
  final String? rating;

  /// market_cap (default), volume, volume_change or rsi.
  final String? sort;

  /// desc (default) or asc.
  final String? order;

  /// Offset of the first result.
  final int start;

  /// Page size. Default 20 for one page, 100 when streaming.
  final int? limit;

  /// A copy with a different [start] or [limit].
  ScreenerOptions copyWith({int? start, int? limit}) => ScreenerOptions(
        minRsi: minRsi,
        maxRsi: maxRsi,
        minVolume: minVolume,
        minMarketCap: minMarketCap,
        category: category,
        rating: rating,
        sort: sort,
        order: order,
        start: start ?? this.start,
        limit: limit ?? this.limit,
      );
}
