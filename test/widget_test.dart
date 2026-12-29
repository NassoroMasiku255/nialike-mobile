import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nialike/main.dart';

void main() {
  testWidgets('App builds successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const NiaLikeMobileApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
