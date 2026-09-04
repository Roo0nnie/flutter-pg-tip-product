import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bundled variety data is valid standard JSON', () async {
    final source = await File('lib/data/varieties_clean.json').readAsString();

    final decoded = jsonDecode(source);

    expect(decoded, isA<List<dynamic>>());
  });
}
