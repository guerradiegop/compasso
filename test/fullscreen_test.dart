import 'dart:convert';

import 'package:compasso/fullscreen.dart';
import 'package:compasso/main.dart';
import 'package:compasso/model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final overtime in [false, true]) {
    testWidgets(
      'Tela cheia gira e retorna preservando a apresentação (excedente: $overtime)',
      (t) async {
        await t.binding.setSurfaceSize(const Size(360, 760));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final event = Event(
          'e',
          'Evento',
          ['Grupo'],
          [Stage('Introdução', 60), Stage('Discussão dos resultados', 120)],
          true,
        );
        final start = DateTime.now().millisecondsSinceEpoch;
        final run = Run(
          'e',
          0,
          start,
          '2026-12-03',
          overtime ? [60000, 120000] : [60000],
          12000,
          overtime ? start : null,
        );
        final initial = jsonEncode({
          'selected': 'e',
          'group': 0,
          'dark': false,
          'events': [event.json()],
          'history': [],
          'active': run.json(),
        });
        final toggles = <bool>[];
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(device, (
          call,
        ) async {
          if (call.method == 'load') return initial;
          if (call.method == 'fullscreen') toggles.add(call.arguments as bool);
          return null;
        });
        await t.pumpWidget(const Compasso());
        await t.pumpAndSettle();
        final enter = find.byIcon(Icons.fullscreen);
        await t.tap(enter);
        await t.pumpAndSettle();
        final page = find.byType(FullscreenTimer);
        final label =
            overtime ? 'Tempo ultrapassado' : 'Discussão dos resultados';
        for (final size in [const Size(360, 760), const Size(760, 360)]) {
          await t.binding.setSurfaceSize(size);
          await t.pumpAndSettle();
          expect(page, findsOneWidget);
          expect(find.byType(AppBar), findsNothing);
          expect(find.byType(NavigationBar), findsNothing);
          expect(find.byType(IconButton), findsNothing);
          expect(find.text(label), findsOneWidget);
          expect(
            find.text(
              overtime ? '2/2 etapas encerradas' : '1/2 etapas encerradas',
            ),
            findsOneWidget,
          );
          final view = t.widget<FullscreenTimer>(page);
          if (overtime) {
            expect(view.foreground, alertInk);
          } else {
            expect(view.time, '01:48');
            expect(view.total, 'Acumulado  01:12');
          }
          for (final f
              in find
                  .descendant(of: page, matching: find.byType(Text))
                  .evaluate()) {
            final rect = t.getRect(find.byElementPredicate((e) => e == f));
            expect(rect.left, greaterThanOrEqualTo(-0.1));
            expect(rect.right, lessThanOrEqualTo(size.width + 0.1));
            expect(rect.top, greaterThanOrEqualTo(-0.1));
            expect(rect.bottom, lessThanOrEqualTo(size.height + 0.1));
          }
          expect(t.takeException(), isNull);
        }
        if (overtime) {
          await t.tap(find.text(label));
        } else {
          await t.binding.handlePopRoute();
        }
        await t.pumpAndSettle();
        expect(page, findsNothing);
        expect(enter, findsOneWidget);
        expect(toggles, [true, false]);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
