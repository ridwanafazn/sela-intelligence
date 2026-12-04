import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/app/app_frame.dart';

void main() {
  testWidgets('typing a time works on a phone set to 12-hour', (tester) async {
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = false;
    addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
    TimeOfDay? picked;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (_, child) => AppFrame(child: child!),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await showTimePicker(
              context: context,
              initialTime: const TimeOfDay(hour: 20, minute: 0),
              initialEntryMode: TimePickerEntryMode.input,
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OKE'));
    await tester.pumpAndSettle();

    expect(picked, const TimeOfDay(hour: 20, minute: 0));
  });
}
