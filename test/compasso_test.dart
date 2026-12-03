import 'package:compasso/main.dart';
import 'package:compasso/model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final event = Event(
    'e',
    'Biologia',
    ['Azul', 'Verde'],
    [Stage('Introdução', 2), Stage('Discussão', 3), Stage('Perguntas', 4)],
    true,
  );
  Run run() => Run('e', 0, 1000, '2026-12-01', [], 0, 1000);
  test('Transição no limite e recuperação de várias etapas', () {
    final r = run()..advance(event, 3000);
    expect(r.times, [2000]);
    expect(r.elapsed(3000), 0);
    final restored = Run.from(r.json())..advance(event, 8500);
    expect(restored.times, [2000, 3000]);
    expect(restored.elapsed(8500), 2500);
    restored.advance(event, 11000);
    expect(restored.times, [2000, 3000, 4000]);
    expect(restored.elapsed(11000), 1000);
    final resumed = Run.from(restored.json());
    expect(resumed.elapsed(12000), 2000);
    resumed.finish(event, 13250);
    expect(resumed.bank, 3250);
    expect(resumed.total(99999), 12250);
    expect(restored.day, '2026-12-01');
  });
  test('Encerramento antecipado e pausa preservam tempo real', () {
    final r = run()..advance(event, 1750, early: true);
    expect(r.times, [750]);
    r.bank = r.elapsed(2250);
    r.anchor = null;
    r.advance(event, 8000);
    expect(r.total(8000), 1250);
    r.anchor = 8000;
    r.advance(event, 10500);
    expect(r.times, [750, 3000]);
  });
  test('Contraste dos textos nos dois temas e no painel', () {
    for (final pair in [
      [alertInk, alertBg],
      [lightInk, lightBg],
      [darkInk, darkBg],
      [teal, Colors.white],
      [mint, darkBg],
      [Colors.white, const Color(0xff073c44)],
      [mint, const Color(0xff073c44)],
    ]) {
      final l = [pair.first.computeLuminance(), pair.last.computeLuminance()]
        ..sort();
      expect((l.last + 0.05) / (l.first + 0.05), greaterThanOrEqualTo(4.5));
    }
  });
  testWidgets('Cria evento, conclui grupo e consulta histórico', (
    tester,
  ) async {
    String? stored;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(device, (
      call,
    ) async {
      if (call.method == 'save') stored = call.arguments as String;
      return call.method == 'load' ? stored : null;
    });
    await tester.pumpWidget(const Compasso());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar primeiro evento'));
    await tester.pumpAndSettle();
    final today = dayKey(DateTime.now());
    await tester.tap(find.text('Dia do evento · ${dateLabel(today)}'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(EditableText),
      ),
      '23/03/2030',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Dia do evento · 23/03/2030'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Encontro');
    await tester.enterText(find.byType(TextFormField).at(1), 'Grupo Aurora');
    final create = find.widgetWithText(FilledButton, 'Criar evento');
    await tester.dragUntilVisible(
      create,
      find.byType(ListView).last,
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Iniciar apresentação'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar apresentação'));
    await tester.pump();
    final finish = find.text('Concluir apresentação');
    await tester.dragUntilVisible(
      finish,
      find.byType(ListView).last,
      const Offset(0, -180),
    );
    await tester.pumpAndSettle();
    await tester.tap(finish);
    await tester.pump();
    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();
    expect(find.text('Grupo Aurora'), findsOneWidget);
    expect(stored, contains('Grupo Aurora'));
    expect(find.textContaining('23/03/2030'), findsOneWidget);
    expect(stored, contains('"day":"2030-03-23"'));
    await tester.pumpWidget(const SizedBox());
  });
}
