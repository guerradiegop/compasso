import 'dart:convert';

import 'package:compasso/main.dart';
import 'package:compasso/model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Combina evento e dia no histórico em tela de celular', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final events = [
      Event('a', 'Biologia', ['Algas', 'Musgos'], [Stage('Síntese', 60)], true),
      Event('b', 'Química', ['Sais'], [Stage('Síntese', 60)], false),
    ];
    Run record(String id, int group, DateTime date) => Run(
      id,
      group,
      date.millisecondsSinceEpoch,
      dayKey(date),
      [60000],
      0,
      null,
    );
    final payload = jsonEncode({
      'events': events.map((e) => e.json()).toList(),
      'history':
          [
            record('a', 0, today),
            record('a', 1, yesterday),
            record('b', 0, today),
          ].map((r) => r.json()).toList(),
      'selected': 'a',
      'group': 0,
      'active': null,
      'dark': false,
    });
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      device,
      (call) async => call.method == 'load' ? payload : null,
    );
    await tester.pumpWidget(const Compasso());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Todos os eventos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Biologia').last);
    await tester.pumpAndSettle();
    expect(find.text('Sais'), findsNothing);
    await tester.tap(find.text('Selecionar dia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Algas'), findsOneWidget);
    expect(find.text('Musgos'), findsNothing);
    await tester.tap(find.byTooltip('Mostrar todos os dias'));
    await tester.pumpAndSettle();
    expect(find.text('Musgos'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
