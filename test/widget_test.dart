import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:meteo_app/main.dart';

void main() {
  testWidgets('Weather app displays search screen', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());

    expect(find.text('Météo'), findsOneWidget);
    expect(find.text('Rechercher'), findsOneWidget);
    expect(find.byIcon(Icons.my_location), findsOneWidget);
  });
}
