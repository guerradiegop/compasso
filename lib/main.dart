import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'create.dart';
import 'fullscreen.dart';
import 'model.dart';

void main() => runApp(const Compasso());
const device = MethodChannel('compasso/device');
const lightInk = Color(0xff10373c), darkInk = Color(0xffe2f8f6);
const lightBg = Color(0xfff1f9f8), darkBg = Color(0xff10292d);
const alertInk = Color(0xffff8989), alertBg = Color(0xff350e15);
const teal = Color(0xff006771), mint = Color(0xff83e6df);
ThemeData theme(bool dark) {
  final bg = dark ? darkBg : lightBg;
  final ink = dark ? darkInk : lightInk;
  final primary = dark ? mint : teal;
  final scheme = ColorScheme.fromSeed(
    seedColor: teal,
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(
    surface: bg,
    onSurface: ink,
    primary: primary,
    onPrimary: dark ? darkBg : Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: ink,
      centerTitle: false,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(48, 50)),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? const Color(0xff19383c) : Colors.white,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: dark ? const Color(0xff34565a) : const Color(0xffc7ddda),
        ),
        borderRadius: BorderRadius.circular(18),
      ),
    ),
  );
}

class Compasso extends StatefulWidget {
  const Compasso({super.key});
  @override
  State<Compasso> createState() => _CompassoState();
}

class _CompassoState extends State<Compasso> with WidgetsBindingObserver {
  final nav = GlobalKey<NavigatorState>();
  final events = <Event>[], history = <Run>[];
  final messenger = GlobalKey<ScaffoldMessengerState>();
  bool dark = false, ready = false, loadFailed = false;
  String? selected, filterEvent, filterDay;
  int tab = 0, now = 0, nextGroup = 0;
  bool fullscreen = false;
  Run? active;
  Timer? ticker;
  Future<void> pending = Future.value();
  Event? get event =>
      selected == null ? null : events.firstWhere((e) => e.id == selected);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  Future<void> load() async {
    try {
      final raw = await device.invokeMethod<String>('load');
      if (raw != null) {
        final j = jsonDecode(raw);
        final loadedEvents = [for (final e in j['events']) Event.from(e)];
        final records = [for (final r in j['history']) Run.from(r)];
        events
          ..clear()
          ..addAll(loadedEvents);
        history
          ..clear()
          ..addAll(records);
        selected = j['selected'];
        dark = j['dark'];
        nextGroup = j['group'];
        active = j['active'] == null ? null : Run.from(j['active']);
      }
      if (!mounted) return;
      setState(() {
        ready = true;
        loadFailed = false;
      });
      tick();
      awake();
      ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => tick());
    } catch (_) {
      if (mounted) setState(() => loadFailed = true);
    }
  }

  void awake() {
    unawaited(device.invokeMethod<void>('awake', active?.anchor != null));
  }

  void save() {
    final payload = jsonEncode({
      'events': events.map((e) => e.json()).toList(),
      'history': history.map((r) => r.json()).toList(),
      'active': active?.json(),
      'selected': selected,
      'group': nextGroup,
      'dark': dark,
    });
    pending = pending
        .then((_) => device.invokeMethod<void>('save', payload))
        .catchError((Object _) {
          messenger.currentState?.showSnackBar(
            SnackBar(
              content: const Text('Falha ao salvar os dados.'),
              action: SnackBarAction(
                label: 'Tentar novamente',
                onPressed: save,
              ),
            ),
          );
        });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && ready) tick();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker?.cancel();
    super.dispose();
  }

  void tick({bool early = false}) {
    final r = active;
    if (r == null) return;
    final t = DateTime.now().millisecondsSinceEpoch;
    final old = r.times.length;
    r.advance(event!, t, early: early);
    final changed = old != r.times.length;
    if (changed) save();
    if (changed || r.elapsed(now) ~/ 1000 != r.elapsed(t) ~/ 1000 || now == 0)
      setState(() => now = t);
  }

  void finish() {
    final r = active;
    if (r == null) return;
    setState(() {
      now = DateTime.now().millisecondsSinceEpoch;
      r.finish(event!, now);
      history.insert(0, r);
      active = null;
      nextGroup = (r.group + 1) % event!.groups.length;
    });
    save();
    awake();
    messenger.currentState?.showSnackBar(
      SnackBar(
        content: Text('Apresentação de ${event!.groups[r.group]} concluída.'),
      ),
    );
  }

  Future<void> deleteHistory(Event e, [Run? record]) async {
    final isEvent = record == null;
    if (isEvent && active?.eventId == e.id) return;
    final count = history.where((r) => r.eventId == e.id).length;
    final confirmed = await showDialog<bool>(
      context: nav.currentContext!,
      builder:
          (context) => AlertDialog(
            title: Text(isEvent ? 'Excluir evento?' : 'Excluir apresentação?'),
            content: Text(
              isEvent
                  ? 'O evento “${e.label}” e todas as suas apresentações ($count) serão excluídos.'
                  : 'Excluir a apresentação de “${e.groups[record.group]}” de ${dateLabel(record.day)} no evento “${e.name}”?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Excluir'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      if (isEvent) {
        history.removeWhere((r) => r.eventId == e.id);
        events.remove(e);
        if (selected == e.id) {
          selected = events.firstOrNull?.id;
          nextGroup = 0;
        }
        if (filterEvent == e.id) filterEvent = null;
      } else {
        history.remove(record);
      }
    });
    save();
  }

  void start() {
    final d = DateTime.now();
    setState(() {
      now = d.millisecondsSinceEpoch;
      active = Run(
        event!.id,
        nextGroup,
        now,
        event!.day ?? dayKey(d),
        [],
        0,
        now,
      );
    });
    save();
    awake();
  }

  void pause() {
    tick();
    final r = active;
    if (r == null || r.times.length == event!.stages.length) return;
    setState(() {
      now = DateTime.now().millisecondsSinceEpoch;
      if (r.anchor == null) {
        r.anchor = now;
      } else {
        r.bank = r.elapsed(now);
        r.anchor = null;
      }
    });
    save();
    awake();
  }

  void setFullscreen(bool value) {
    if (fullscreen == value) return;
    setState(() => fullscreen = value);
    unawaited(device.invokeMethod<void>('fullscreen', value));
  }

  ({
    String title,
    String time,
    String stages,
    String total,
    bool overtime,
    double fraction,
  })
  reading(Event e) {
    final r = active;
    final i = r?.times.length ?? 0;
    final overtime = i == e.stages.length;
    final elapsed = r?.elapsed(now) ?? 0;
    final limit = overtime ? 0 : e.stages[i].seconds;
    final seconds =
        overtime || !e.down ? elapsed ~/ 1000 : limit - elapsed ~/ 1000;
    return (
      title: overtime ? 'Tempo ultrapassado' : e.stages[i].name,
      time: clock(seconds),
      overtime: overtime,
      stages: '$i/${e.stages.length} etapas encerradas',
      total: 'Acumulado  ${clock((r?.total(now) ?? 0) ~/ 1000)}',
      fraction: overtime ? 1.0 : elapsed / (limit * 1000),
    );
  }

  Widget presentationView(BuildContext context) {
    final view = reading(event!);
    final colors = Theme.of(context).colorScheme;
    return FullscreenTimer(
      title: view.title,
      time: view.time,
      stages: view.stages,
      total: view.total,
      background: view.overtime ? alertBg : colors.surface,
      foreground: view.overtime ? alertInk : colors.onSurface,
      onExit: () => setFullscreen(false),
    );
  }

  Future<void> create() async {
    final e = await nav.currentState!.push<Event>(
      MaterialPageRoute(builder: (_) => const CreateEvent()),
    );
    if (e == null) return;
    setState(() {
      events.insert(0, e);
      selected = e.id;
      nextGroup = 0;
      tab = 0;
    });
    save();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Compasso',
    debugShowCheckedModeBanner: false,
    theme: theme(false),
    darkTheme: theme(true),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    navigatorKey: nav,
    scaffoldMessengerKey: messenger,
    home: Builder(
      builder:
          (ctx) =>
              fullscreen
                  ? presentationView(ctx)
                  : Scaffold(
                    appBar: AppBar(
                      title: const Row(
                        children: [
                          Icon(Icons.graphic_eq_rounded),
                          SizedBox(width: 8),
                          Text(
                            'Compasso',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        if (ready && event != null && tab == 0)
                          IconButton(
                            tooltip: 'Tela cheia (toque na tela para sair)',
                            onPressed: () => setFullscreen(true),
                            icon: const Icon(Icons.fullscreen),
                          ),
                        IconButton(
                          tooltip:
                              dark ? 'Ativar modo claro' : 'Ativar modo escuro',
                          onPressed:
                              !ready
                                  ? null
                                  : () {
                                    setState(() => dark = !dark);
                                    save();
                                  },
                          icon: Icon(
                            dark
                                ? Icons.light_mode_outlined
                                : Icons.dark_mode_outlined,
                          ),
                        ),
                      ],
                    ),
                    body: SafeArea(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child:
                              !ready
                                  ? Center(
                                    child:
                                        loadFailed
                                            ? TextButton(
                                              onPressed: load,
                                              child: const Text(
                                                'Falha ao carregar. Tentar novamente',
                                              ),
                                            )
                                            : const CircularProgressIndicator(),
                                  )
                                  : ListView(
                                    key: PageStorageKey(tab),
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      12,
                                      20,
                                      28,
                                    ),
                                    children:
                                        tab == 0
                                            ? stagePage(ctx)
                                            : historyPage(ctx),
                                  ),
                        ),
                      ),
                    ),
                    bottomNavigationBar: NavigationBar(
                      selectedIndex: tab,
                      onDestinationSelected: (v) => setState(() => tab = v),
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.timer_outlined),
                          label: 'Cronômetro',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.history),
                          label: 'Histórico',
                        ),
                      ],
                    ),
                  ),
    ),
  );
  Widget title(String t) => Text(
    t,
    style: const TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      letterSpacing: -1,
    ),
  );
  List<Widget> stagePage(BuildContext ctx) {
    final e = event;
    if (e == null)
      return [
        const SizedBox(height: 20),
        title('Seu seminário'),
        const SizedBox(height: 16),
        DialPanel(
          title: 'Tudo pronto?',
          value: '00:00',
          caption: 'Aguardando evento',
          fraction: 0,
        ),
        const SizedBox(height: 24),
        const Text(
          'Defina os grupos, as etapas e o tempo de cada apresentação.',
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: create,
          icon: const Icon(Icons.add),
          label: const Text('Criar primeiro evento'),
        ),
      ];
    final r = active, i = r?.times.length ?? 0;
    final view = reading(e);
    final overtime = view.overtime;
    return [
      Row(
        children: [
          Expanded(child: title('Cronômetro')),
          if (r == null)
            IconButton(
              tooltip: 'Criar evento',
              onPressed: create,
              icon: const Icon(Icons.add_box_outlined),
            ),
        ],
      ),
      const SizedBox(height: 14),
      if (r != null)
        Text(
          '${e.label} · ${e.groups[r.group]}',
          style: Theme.of(ctx).textTheme.titleMedium,
        )
      else ...[
        DropdownButtonFormField<String>(
          isExpanded: true,
          value: e.id,
          decoration: const InputDecoration(labelText: 'Evento'),
          items: [
            for (final item in events)
              DropdownMenuItem(
                value: item.id,
                child: Text(item.label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) {
            setState(() {
              selected = v;
              nextGroup = 0;
            });
            save();
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          value: nextGroup,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Grupo'),
          items: [
            for (int n = 0; n < e.groups.length; n++)
              DropdownMenuItem(
                value: n,
                child: Text(e.groups[n], overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) {
            setState(() => nextGroup = v!);
            save();
          },
        ),
      ],
      const SizedBox(height: 18),
      DialPanel(
        title: view.title,
        value: view.time,
        overtime: overtime,
        caption:
            r == null
                ? 'Pronto para iniciar'
                : r.anchor == null
                ? 'Em pausa'
                : 'Em apresentação',
        fraction: view.fraction,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 4,
          children: [Text(view.stages), Text(view.total)],
        ),
      ),
      FilledButton.icon(
        onPressed:
            overtime
                ? finish
                : r == null
                ? start
                : pause,
        icon: Icon(
          overtime
              ? Icons.stop
              : r?.anchor != null
              ? Icons.pause
              : Icons.play_arrow,
        ),
        label: Text(
          overtime
              ? 'Concluir apresentação'
              : r == null
              ? 'Iniciar apresentação'
              : r.anchor == null
              ? 'Continuar'
              : 'Pausar',
        ),
      ),
      if (r != null && !overtime)
        TextButton.icon(
          onPressed:
              i + 1 == e.stages.length ? finish : () => tick(early: true),
          icon: const Icon(Icons.skip_next_outlined),
          label: Text(
            i + 1 == e.stages.length
                ? 'Concluir apresentação'
                : 'Encerrar etapa',
          ),
        ),
      const SizedBox(height: 20),
      Text('Roteiro', style: Theme.of(ctx).textTheme.titleLarge),
      for (int n = 0; n < e.stages.length; n++)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            n < i
                ? Icons.check_circle_outline
                : n == i
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          title: Text(e.stages[n].name),
          trailing: Text(clock(e.stages[n].seconds)),
        ),
    ];
  }

  List<Widget> historyPage(BuildContext ctx) {
    final records =
        history
            .where(
              (r) =>
                  (filterEvent == null || r.eventId == filterEvent) &&
                  (filterDay == null || r.day == filterDay),
            )
            .toList();
    return [
      title('Histórico'),
      const SizedBox(height: 16),
      DropdownButtonFormField<String>(
        value: filterEvent ?? '',
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Evento'),
        items: [
          const DropdownMenuItem(value: '', child: Text('Todos os eventos')),
          for (final e in events)
            DropdownMenuItem(
              value: e.id,
              child: Text(e.label, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) => setState(() => filterEvent = v == '' ? null : v),
      ),
      if (filterEvent != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed:
                active?.eventId == filterEvent
                    ? null
                    : () => deleteHistory(
                      events.firstWhere((e) => e.id == filterEvent),
                    ),
            icon: const Icon(Icons.delete_outline),
            label: Text(
              active?.eventId == filterEvent
                  ? 'Evento em apresentação'
                  : 'Excluir evento',
            ),
          ),
        ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                filterDay == null ? 'Selecionar dia' : dateLabel(filterDay!),
              ),
              onPressed: () async {
                final day = await showDatePicker(
                  context: ctx,
                  initialDate:
                      filterDay == null
                          ? DateTime.now()
                          : DateTime.parse(filterDay!),
                  firstDate: DateTime(1970),
                  lastDate: DateTime(2200),
                );
                if (day != null) setState(() => filterDay = dayKey(day));
              },
            ),
          ),
          if (filterDay != null)
            IconButton(
              tooltip: 'Mostrar todos os dias',
              onPressed: () => setState(() => filterDay = null),
              icon: const Icon(Icons.close),
            ),
        ],
      ),
      const SizedBox(height: 20),
      if (records.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            history.isEmpty
                ? 'As apresentações concluídas aparecerão aqui.'
                : 'Nenhuma apresentação para os filtros selecionados.',
          ),
        ),
      for (final r in records) recordCard(r),
    ];
  }

  Widget recordCard(Run r) {
    final e = events.firstWhere((e) => e.id == r.eventId);
    final d = DateTime.fromMillisecondsSinceEpoch(r.start);
    return Card(
      child: ExpansionTile(
        key: PageStorageKey('${r.eventId}-${r.start}'),
        title: Text(
          e.groups[r.group],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${e.label}\nInício: ${dateLabel(dayKey(d))} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} · Total ${clock(r.total(0) ~/ 1000)}',
        ),
        children: [
          for (int i = 0; i < r.times.length; i++)
            ListTile(
              title: Text(e.stages[i].name),
              trailing: Text(clock(r.times[i] ~/ 1000)),
            ),
          if (r.bank > 0)
            ListTile(
              title: const Text('Tempo ultrapassado'),
              trailing: Text(clock(r.bank ~/ 1000)),
            ),
          TextButton.icon(
            onPressed: () => deleteHistory(e, r),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Excluir apresentação'),
          ),
        ],
      ),
    );
  }
}

class DialPanel extends StatelessWidget {
  final String title, value, caption;
  final bool overtime;
  final double fraction;
  const DialPanel({
    super.key,
    required this.title,
    required this.value,
    required this.caption,
    this.overtime = false,
    required this.fraction,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: overtime ? alertBg : const Color(0xff073c44),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              overtime ? Icons.warning_amber_rounded : Icons.timelapse,
              size: 18,
              color: overtime ? alertInk : mint,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                caption,
                style: TextStyle(
                  color: overtime ? alertInk : mint,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          title,
          style: TextStyle(
            color: overtime ? alertInk : Colors.white,
            fontSize: 34,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: overtime ? alertInk : Colors.white,
              fontSize: 76,
              height: 1.15,
              letterSpacing: -3,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (!overtime)
          Semantics(
            label: 'Progresso da etapa',
            value: '${(fraction * 100).round()}%',
            child: CustomPaint(
              size: const Size(double.infinity, 14),
              painter: PulseScale(fraction),
            ),
          ),
      ],
    ),
  );
}

class PulseScale extends CustomPainter {
  final double fraction;
  PulseScale(this.fraction);
  @override
  void paint(Canvas canvas, Size size) {
    final count = math.max(2, (size.width / 6).floor());
    final p =
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
    for (int i = 0; i < count; i++) {
      p.color = i / (count - 1) <= fraction ? mint : const Color(0xff719b9d);
      final x = 1 + i * (size.width - 2) / (count - 1);
      canvas.drawLine(Offset(x, i % 5 == 0 ? 1 : 7), Offset(x, 13), p);
    }
  }

  @override
  bool shouldRepaint(PulseScale old) => old.fraction != fraction;
}
