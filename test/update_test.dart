import 'dart:convert';

import 'package:compasso/main.dart';
import 'package:compasso/model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final down in [true, false]) {
    testWidgets(
      'Excedente, conclusão e exclusões com contagem regressiva = $down',
      (t) async {
        await t.binding.setSurfaceSize(const Size(420, 950));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final e = Event(
          'e',
          'Seminário',
          ['Grupo A', 'Grupo B'],
          [Stage('Introdução', 2), Stage('Perguntas', 3)],
          down,
        );
        final start = DateTime.now().millisecondsSinceEpoch - 15000;
        final active = Run('e', 0, start, '2026-12-02', [], 0, start);
        final old = Run(
          'e',
          1,
          start - 100000,
          '2026-12-02',
          [2000, 3000],
          0,
          null,
        );
        final other = Event(
          'f',
          'Outro evento',
          ['Outro grupo'],
          [Stage('Palestra', 3)],
          down,
        );
        final otherRun = Run(
          'f',
          0,
          start - 120000,
          '2026-12-02',
          [3000],
          0,
          null,
        );
        var stored = jsonEncode({
          'events': [e.json(), other.json()],
          'active': active.json(),
          'selected': 'e',
          'group': 0,
          'history': [old.json(), otherRun.json()],
          'dark': false,
        });
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(device, (
          call,
        ) async {
          if (call.method == 'load') return stored;
          if (call.method == 'save') stored = call.arguments as String;
          return null;
        });
        await t.pumpWidget(const Compasso());
        await t.pumpAndSettle();
        expect(find.text('Tempo ultrapassado'), findsOneWidget);
        expect(find.byType(DialPanel), findsOneWidget);
        expect(
          t.widget<Text>(find.text('Tempo ultrapassado')).style!.color,
          alertInk,
        );
        expect(t.widget<DialPanel>(find.byType(DialPanel)).overtime, true);
        expect(jsonDecode(stored)['history'].length, 2);
        await t.tap(find.text('Concluir apresentação'));
        await t.pumpAndSettle();
        final record = Run.from(jsonDecode(stored)['history'][0]);
        expect(record.bank, greaterThanOrEqualTo(10000));
        expect(record.anchor, isNull);
        expect(record.total(0), record.bank + 5000);
        await t.tap(find.text('Histórico'));
        await t.pumpAndSettle();
        await t.tap(find.text('Grupo A'));
        await t.pumpAndSettle();
        expect(find.text('Tempo ultrapassado'), findsOneWidget);
        await t.tap(find.text('Excluir apresentação'));
        await t.pumpAndSettle();
        await t.tap(find.text('Cancelar'));
        await t.pumpAndSettle();
        expect(jsonDecode(stored)['history'].length, 3);
        await t.tap(find.text('Excluir apresentação'));
        await t.pumpAndSettle();
        await t.tap(find.text('Excluir'));
        await t.pumpAndSettle();
        expect(jsonDecode(stored)['history'].length, 2);
        await t.tap(find.text('Todos os eventos'));
        await t.pumpAndSettle();
        await t.tap(find.text('Seminário').last);
        await t.pumpAndSettle();
        await t.tap(find.text('Excluir evento'));
        await t.pumpAndSettle();
        await t.tap(find.text('Excluir'));
        await t.pumpAndSettle();
        final data = jsonDecode(stored);
        expect(data['events'].length, 1);
        expect(data['selected'], 'f');
        expect(data['history'].length, 1);
        expect(data['history'][0]['event'], 'f');
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
