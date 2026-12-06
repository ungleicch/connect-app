import 'dart:convert';

import 'package:connect/features/chat/data/app_translator.dart';
import 'package:connect/features/chat/data/google_translator.dart';
import 'package:connect/features/chat/data/html_text.dart';
import 'package:connect/features/chat/data/my_memory_translator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('decodeHtml handles named and numeric entities', () {
    expect(
      decodeHtml('A &amp; B &lt; C &#39;hi&#39; &#x27;'),
      "A & B < C 'hi' '",
    );
  });

  test('no API key means MyMemory and no Google client', () {
    expect(buildTranslator(), isA<MyMemoryTranslator>());
    expect(buildTranslator(apiKey: '  '), isA<MyMemoryTranslator>());
    expect(buildTranslator(apiKey: 'abc'), isA<FallbackTranslator>());
  });

  test('Google translator reads translatedText', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.host, 'translation.googleapis.com');
      expect(request.url.queryParameters['key'], 'secret');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['q'], 'hello');
      expect(body['target'], 'ja');
      expect(body['format'], 'text');
      expect(body.containsKey('source'), isFalse);
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'data': {
              'translations': [
                {'translatedText': 'こんにちは &amp; &#39;hi&#39;'},
              ],
            },
          }),
        ),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final translator = GoogleCloudTranslator(apiKey: 'secret', client: client);
    final result = await translator.translate(
      text: 'hello',
      targetLanguage: 'ja',
    );
    expect(result, "こんにちは & 'hi'");
  });

  test('MyMemory returns null on a quota warning', () async {
    final client = MockClient((request) async {
      expect(request.url.queryParameters['langpair'], 'ja|en');
      return http.Response(
        jsonEncode({
          'responseStatus': 200,
          'responseData': {
            'translatedText':
                'MYMEMORY WARNING: YOU USED ALL AVAILABLE FREE TRANSLATIONS FOR TODAY.',
          },
        }),
        200,
      );
    });
    final translator = MyMemoryTranslator(client: client);
    final result = await translator.translate(
      text: 'こんにちは',
      targetLanguage: 'en',
      sourceLanguage: 'ja',
    );
    expect(result, isNull);
  });

  test('MyMemory splits text that is over the byte limit', () async {
    final queries = <String>[];
    final client = MockClient((request) async {
      queries.add(request.url.queryParameters['q']!);
      expect(request.url.queryParameters['langpair'], 'Autodetect|en');
      return http.Response(
        jsonEncode({
          'responseStatus': 200,
          'responseData': {'translatedText': 'X'},
        }),
        200,
      );
    });
    final translator = MyMemoryTranslator(client: client);
    final text = 'あ' * 200;
    final result = await translator.translate(text: text, targetLanguage: 'en');
    expect(queries.length, greaterThan(1));
    expect(queries.join(), text);
    for (final query in queries) {
      expect(utf8.encode(query).length, lessThanOrEqualTo(450));
    }
    expect(result, 'X' * queries.length);
  });
}
