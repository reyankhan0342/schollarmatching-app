import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scholar_match_app/core/theme/app_theme.dart';
import 'package:scholar_match_app/features/profile/models/profile_schemas.dart';

void main() {
  test('All six Laravel-backed profile collections are registered', () {
    expect(ProfileSchemas.all.length, 6);
    expect(ProfileSchemas.all.map((e) => e.slug), contains('work-experiences'));
    expect(ProfileSchemas.all.map((e) => e.slug), contains('publications'));
    expect(ProfileSchemas.all.map((e) => e.slug), contains('research-proposals'));
  });
  testWidgets('ScholarMatch theme renders', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(),
      home: const Scaffold(body: Text('ScholarMatch'))));
    expect(find.text('ScholarMatch'), findsOneWidget);
  });
}
