typedef Json = Map<String, dynamic>;

class Stage {
  final String name;
  final int seconds;
  Stage(this.name, this.seconds);
  Stage.from(Json j) : this(j['name'], j['seconds']);
  Json json() => {'name': name, 'seconds': seconds};
}

class Event {
  final String id, name;
  final List<String> groups;
  final List<Stage> stages;
  final bool down;
  final String? day;
  String get label => day == null ? name : '$name · ${dateLabel(day!)}';
  Event(this.id, this.name, this.groups, this.stages, this.down, {this.day});
  Event.from(Json j)
    : this(
        j['id'],
        j['name'],
        List<String>.from(j['groups']),
        [for (final s in j['stages']) Stage.from(s)],
        j['down'],
        day: j['day'],
      );
  Json json() => {
    'id': id,
    'name': name,
    'groups': groups,
    'stages': stages.map((s) => s.json()).toList(),
    'down': down,
    'day': day,
  };
}

class Run {
  final String eventId;
  final int group, start;
  final String day;
  final List<int> times;
  int bank;
  int? anchor;
  Run(
    this.eventId,
    this.group,
    this.start,
    this.day,
    this.times,
    this.bank,
    this.anchor,
  );
  Run.from(Json j)
    : this(
        j['event'],
        j['group'],
        j['start'],
        j['day'],
        List<int>.from(j['times']),
        j['bank'],
        j['anchor'],
      );
  Json json() => {
    'event': eventId,
    'group': group,
    'start': start,
    'day': day,
    'times': times,
    'bank': bank,
    'anchor': anchor,
  };
  int elapsed(int now) =>
      bank + (anchor == null ? 0 : (now - anchor!).clamp(0, 1 << 53).toInt());
  int total(int now) => times.fold(elapsed(now), (int a, b) => a + b);

  // Preserve overflow when callbacks arrive late or Android resumes the app.
  void advance(Event e, int now, {bool early = false}) {
    while (times.length < e.stages.length) {
      final limit = e.stages[times.length].seconds * 1000;
      final ms = elapsed(now);
      if (ms < limit && !early) break;
      final used = ms < limit ? ms : limit;
      times.add(used);
      bank = ms - used;
      if (anchor != null) anchor = now;
      early = false;
    }
  }

  void finish(Event event, int now) {
    advance(event, now, early: true);
    bank = elapsed(now);
    anchor = null;
  }
}

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String dateLabel(String key) => key.split('-').reversed.join('/');
String clock(int sec) {
  final s = (sec % 60).toString().padLeft(2, '0');
  final m = ((sec ~/ 60) % 60).toString().padLeft(2, '0');
  return sec >= 3600 ? '${sec ~/ 3600}:$m:$s' : '$m:$s';
}
