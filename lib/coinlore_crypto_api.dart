/// Client for the free CoinLore cryptocurrency API v2: live prices, market
/// data, OHLCV candles, technical ratings, forecasts and more for 15,000+
/// cryptocurrencies. No API key is needed.
library;

export 'src/client.dart' show CoinLore, defaultBaseUrl, packageVersion;
export 'src/exceptions.dart';
export 'src/json.dart' show JsonMap;
export 'src/models.dart';
