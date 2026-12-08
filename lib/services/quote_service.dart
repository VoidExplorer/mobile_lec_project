import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/quote.dart';

class QuoteService {
  static final Uri _randomQuoteUrl = Uri.https(
    'dummyjson.com',
    '/quotes/random',
  );

  static Future<Quote> fetchRandomQuote() async {
    final response = await http.get(_randomQuoteUrl).timeout(
          const Duration(seconds: 10),
        );

    if (response.statusCode != 200) {
      throw Exception('Quote request failed (${response.statusCode})');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return Quote.fromJson(json);
  }
}
