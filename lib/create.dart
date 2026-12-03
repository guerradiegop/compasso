import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'model.dart';

class CreateEvent extends StatefulWidget {
  const CreateEvent({super.key});
  @override
  State<CreateEvent> createState() => _CreateEventState();
}

class _CreateEventState extends State<CreateEvent> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final groups = [TextEditingController()];
  final titles = [TextEditingController(text: 'Apresentação')];
  final mins = [TextEditingController(text: '5')];
  final secs = [TextEditingController(text: '0')];
  final removed = <TextEditingController>[];
  DateTime eventDay = DateUtils.dateOnly(DateTime.now());
  bool down = true;
  @override
  void dispose() {
    for (final c in [
      name,
      ...groups,
      ...titles,
      ...mins,
      ...secs,
      ...removed,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget field(
    TextEditingController c,
    String label, {
    bool number = false,
    int? max,
  }) => TextFormField(
    controller: c,
    decoration: InputDecoration(labelText: label),
    keyboardType: number ? TextInputType.number : TextInputType.text,
    inputFormatters:
        number
            ? [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ]
            : null,
    validator: (v) {
      if (v == null || v.trim().isEmpty) return 'Preencha';
      if (number && (int.tryParse(v) == null || int.parse(v) > max!))
        return 'Até $max';
      return null;
    },
  );
  Widget heading(String s) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 12),
    child: Text(s, style: Theme.of(context).textTheme.titleLarge),
  );
  Widget remove(String label, VoidCallback action) => IconButton(
    tooltip: label,
    onPressed: action,
    icon: const Icon(Icons.remove_circle_outline),
  );
  void save() {
    if (!form.currentState!.validate()) return;
    if ([name, ...groups, ...titles].any((c) => c.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Informe o nome do evento, de cada grupo e de cada etapa.',
          ),
        ),
      );
      return;
    }
    final stages = <Stage>[];
    for (int i = 0; i < titles.length; i++) {
      final minutes = int.tryParse(mins[i].text);
      final remainder = int.tryParse(secs[i].text);
      if (minutes == null || remainder == null || remainder > 59) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Confira os minutos e segundos da etapa ${i + 1}.'),
          ),
        );
        return;
      }
      final seconds = minutes * 60 + remainder;
      if (seconds == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('A etapa ${i + 1} precisa de pelo menos um segundo.'),
          ),
        );
        return;
      }
      stages.add(Stage(titles[i].text.trim(), seconds));
    }
    Navigator.pop(
      context,
      Event(
        DateTime.now().microsecondsSinceEpoch.toString(),
        name.text.trim(),
        groups.map((c) => c.text.trim()).toList(),
        stages,
        down,
        day: dayKey(eventDay),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Criar evento')),
    body: SafeArea(
      child: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            field(name, 'Nome do evento'),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text('Dia do evento · ${dateLabel(dayKey(eventDay))}'),
              onPressed: () async {
                final day = await showDatePicker(
                  context: context,
                  initialDate: eventDay,
                  firstDate: DateTime(1970),
                  lastDate: DateTime(2200),
                );
                if (day != null && mounted) setState(() => eventDay = day);
              },
            ),
            heading('Grupos (${groups.length})'),
            for (int i = 0; i < groups.length; i++)
              Padding(
                key: ObjectKey(groups[i]),
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(child: field(groups[i], 'Nome do grupo ${i + 1}')),
                    if (groups.length > 1)
                      remove(
                        'Remover grupo ${i + 1}',
                        () => setState(() => removed.add(groups.removeAt(i))),
                      ),
                  ],
                ),
              ),
            OutlinedButton.icon(
              onPressed:
                  () => setState(() => groups.add(TextEditingController())),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar grupo'),
            ),
            heading('Sentido da contagem'),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Normal')),
                ButtonSegment(value: true, label: Text('Regressiva')),
              ],
              selected: {down},
              onSelectionChanged: (v) => setState(() => down = v.first),
            ),
            heading('Etapas (${titles.length})'),
            for (int i = 0; i < titles.length; i++)
              Card(
                key: ObjectKey(titles[i]),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: field(titles[i], 'Título da etapa ${i + 1}'),
                          ),
                          if (titles.length > 1)
                            remove(
                              'Remover etapa ${i + 1}',
                              () => setState(() {
                                removed.addAll([
                                  titles.removeAt(i),
                                  mins.removeAt(i),
                                  secs.removeAt(i),
                                ]);
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: field(
                              mins[i],
                              'Minutos',
                              number: true,
                              max: 9999,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: field(
                              secs[i],
                              'Segundos',
                              number: true,
                              max: 59,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            OutlinedButton.icon(
              onPressed:
                  () => setState(() {
                    titles.add(TextEditingController());
                    mins.add(TextEditingController(text: '1'));
                    secs.add(TextEditingController(text: '0'));
                  }),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar etapa'),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: save, child: const Text('Criar evento')),
          ],
        ),
      ),
    ),
  );
}
