## 1.0.0

First release, for the CoinLore API v2.

- `CoinLore` client with a method for every v2 route, including forecasts, liquidity, technicals, screener, compare, sectors and fear and greed.
- Typed models for every response; each keeps the API's `raw` JSON, so exact decimal text is never lost.
- Pure Dart: works in Flutter on mobile, desktop and the web. One dependency, `package:http`.
- Typed exceptions for API error codes, retries for temporary failures, and `Stream`s for paginated routes.
