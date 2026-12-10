import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pickafeature/pickafeature.dart';
import 'package:pickafeature/src/support/support_translations.dart';

void main() {
  test('every language has all 16 texts and none is empty', () {
    for (final entry in supportTranslations.entries) {
      expect(entry.value.length, 16, reason: entry.key);
      expect(entry.value.every((t) => t.trim().isNotEmpty), isTrue, reason: entry.key);
    }
  });

  test('the locale picks the language, with English as the fallback', () {
    expect(SupportStrings.forLocale(const Locale('de', 'AT')).title, 'Support');
    expect(SupportStrings.forLocale(const Locale('es', 'US')).retry, 'Reintentar');
    expect(SupportStrings.forLocale(const Locale('zh', 'TW')).title, '支援');
    expect(SupportStrings.forLocale(const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')).title, '支持');
    expect(SupportStrings.forLocale(const Locale('xx')).retry, 'Retry');
  });
}
