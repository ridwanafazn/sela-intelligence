import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/demo/demo_data.dart';
import 'package:sela/features/insights/insight_models.dart';
import 'package:sela/features/steps/step_models.dart';
import 'package:sela/features/steps/step_repository.dart';
import 'package:sela/features/steps/steps_screen.dart';

import '../helpers/fake_auth_repository.dart';

Future<void> _show(WidgetTester tester, DemoStepRepository steps) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        stepRepositoryProvider.overrideWithValue(steps),
      ],
      child: const MaterialApp(home: StepsScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('reads a step and the efforts of an insight', () {
    final step = SavedStep.fromJson({'id': 's', 'text': 'Tidur', 'due': true});
    expect((step.isOpen, step.due, step.note), (true, true, null));
    expect(
      InsightDetail.fromJson({
        'efforts': ['Satu', 2],
      }).efforts,
      ['Satu'],
    );
    expect(InsightDetail.fromJson(const {}).efforts, isEmpty);
  });

  testWidgets('a step is added and finished with a note', (tester) async {
    final steps = DemoStepRepository(empty: true);
    await _show(tester, steps);
    expect(find.text('Belum ada langkah'), findsOneWidget);

    await tester.tap(find.byTooltip('Tambah langkah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Jalan sepuluh menit');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Jalan sepuluh menit'), findsOneWidget);

    await tester.tap(find.text('Sudah dicoba'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Lumayan');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect((await steps.list()).single.status, 'done');
    expect(find.text('Lumayan'), findsOneWidget);
    expect(find.text('Sebelumnya'), findsOneWidget);
  });
}
