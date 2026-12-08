import 'package:coinlore_crypto_api/coinlore_crypto_api.dart';

Future<void> main() async {
  final client = CoinLore();

  // Get Bitcoin and Ethereum prices
  final prices = await client.price(['bitcoin', 'ethereum']);
  print(prices.data['bitcoin']!.prices['USD']);

  // Get historical Bitcoin prices: the last 30 daily candles
  final candles = await client.ohlcv(90, limit: 30);
  print(candles.data.first.close);

  // Get technical analysis
  final technicals = await client.technicals(90);
  print(technicals.data.rating);

  // Handle errors by type
  try {
    await client.forecast(12345);
  } on NotFoundException catch (e) {
    print('No forecast: ${e.errorCode}');
  }

  client.close();
}
