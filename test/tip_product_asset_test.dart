import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bundled tip product data is valid standard JSON', () async {
    final source =
        await File('lib/data/tip_products_clean.json').readAsString();

    final decoded = jsonDecode(source);

    expect(decoded, isA<List<dynamic>>());
    expect((decoded as List<dynamic>).isNotEmpty, isTrue);
  });
}
