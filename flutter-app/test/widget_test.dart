import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:read_the_label/views/widgets/common/data_source_badge.dart';

void main() {
  testWidgets('DataSourceBadge renders Verified pill for IFCT/USDA records',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DataSourceBadge(
            dataSource: 'DATABASE_STORE',
            uncertaintyFlag: false,
          ),
        ),
      ),
    );

    expect(find.text('Verified • IFCT/USDA'), findsOneWidget);
    expect(find.byIcon(Icons.verified_outlined), findsOneWidget);
  });

  testWidgets('DataSourceBadge renders AI Estimate pill for AI_ESTIMATE',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DataSourceBadge(
            dataSource: 'AI_ESTIMATE',
            uncertaintyFlag: true,
          ),
        ),
      ),
    );

    expect(find.text('AI Estimate'), findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome_outlined), findsOneWidget);
  });
}
