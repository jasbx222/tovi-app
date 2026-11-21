import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, required this.session, this.board = false});
  final Session session;
  final bool board;
  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  late var tab = widget.board ? 1 : 0;
  Map<String, dynamic>? progress;
  Map<String, dynamic>? board;
  var period = 'week';
  var scope = 'all';
  String error = '';
  var loading = true;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final results = await Future.wait([
      guard(session.api.get('/api/student/progress')),
      guard(session.api.get('/api/student/leaderboard?period=$period&scope=$scope')),
    ]);
    if (!mounted) return;
    setState(() {
      loading = false;
      if (results[0] is Map) {
        progress = asMap(results[0]);
        error = '';
      } else {
        error = failText(results[0] ?? '', session);
      }
      if (results[1] is Map) board = asMap(results[1]);
    });
  }

  Future<void> loadBoard() async {
    final value = await guard(session.api.get('/api/student/leaderboard?period=$period&scope=$scope'));
    if (mounted && value is Map) setState(() => board = asMap(value));
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: copy.pick('تقدّمي', 'My progress')),
        Padding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 0, B.gutter, 12),
          child: Segments(labels: [copy.pick('النقاط والأوسمة', 'XP and badges'), copy.pick('لوحة الصدارة', 'Leaderboard')], index: tab, onSelect: (i) => setState(() => tab = i)),
        ),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Column(children: [Bone(height: 200, radius: B.r4), SizedBox(height: 16), Bone(height: 120, radius: B.r3)])))
              : error.isNotEmpty && progress == null
                  ? ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : RefreshIndicator(
                      color: B.green,
                      onRefresh: load,
                      child: tab == 0 ? _Overview(session: session, data: progress ?? const {}) : _Board(session: session, data: board, period: period, scope: scope, onChange: (p, s) { setState(() { period = p; scope = s; }); loadBoard(); }),
                    ),
        ),
      ]),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.session, required this.data});
  final Session session;
  final Map<String, dynamic> data;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final streak = asMap(data['streak']);
    final counts = asMap(data['counts']);
    final week = asMaps(data['week']);
    final badges = asMaps(data['achievements']);
    final recent = asMaps(data['recent']);
    final max = week.fold<int>(1, (m, d) => asInt(d['xp']) > m ? asInt(d['xp']) : m);
    final unlocked = badges.where((b) => b['unlocked'] == true).length;
    final columns = MediaQuery.sizeOf(context).width > 640 ? 4 : 3;
    return ListView(padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 32), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: B.navy, borderRadius: BorderRadius.circular(B.r4), boxShadow: B.lift),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(copy.pick('مجموع نقاطك', 'Total XP'), style: T.small.copyWith(color: Colors.white60)),
                const SizedBox(height: 4),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Icon(Icons.bolt_rounded, color: B.yellow, size: 40),
                  CountUp(value: asInt(data['xp']), style: T.number.copyWith(color: Colors.white, fontSize: 44)),
                ]),
              ]),
            ),
            const Sprout(size: 96, mood: Mood.cheer),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            _HeroStat(icon: Icons.local_fire_department_rounded, color: const Color(0xFFFF9600), value: asInt(streak['current']), label: copy.pick('أيام متتالية', 'Day streak')),
            _HeroStat(icon: Icons.emoji_events_rounded, color: B.yellow, value: asInt(streak['best']), label: copy.pick('أطول سلسلة', 'Best streak')),
            _HeroStat(icon: Icons.today_rounded, color: B.sky, value: asInt(data['todayXp']), label: copy.pick('اليوم', 'Today')),
            _HeroStat(icon: Icons.date_range_rounded, color: B.green, value: asInt(data['weekXp']), label: copy.pick('هذا الأسبوع', 'This week')),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      BCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(copy.pick('آخر 7 أيام', 'Last 7 days'), style: T.h3),
          const SizedBox(height: 14),
          SizedBox(
            height: 140,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < week.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text('${asInt(week[i]['xp'])}', style: T.tiny.copyWith(color: asInt(week[i]['xp']) > 0 ? B.ink : B.faint)),
                    const SizedBox(height: 4),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: asInt(week[i]['xp']) / max),
                      duration: B.motion(context, Duration(milliseconds: 500 + i * 80)),
                      curve: B.ease,
                      builder: (context, v, _) => Container(
                        height: 8 + 82 * v,
                        decoration: BoxDecoration(
                          color: asInt(week[i]['xp']) > 0 ? (i == week.length - 1 ? B.green : B.sky) : B.lineSoft,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: asInt(week[i]['xp']) > 0 ? [BoxShadow(color: i == week.length - 1 ? B.greenLip : B.skyLip, offset: const Offset(0, 3))] : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(_day(asText(week[i]['day']), copy.arabic), style: T.tiny),
                  ]),
                ),
              ],
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      Row(children: [
        _CountCard(icon: Icons.play_lesson_rounded, tone: Tone.sky, value: asInt(counts['lessons']), label: copy.pick('دروس مكتملة', 'Lessons done'), points: '+10'),
        const SizedBox(width: 10),
        _CountCard(icon: Icons.quiz_rounded, tone: Tone.purple, value: asInt(counts['exams']), label: copy.pick('اختبارات', 'Exams'), points: '+20'),
        const SizedBox(width: 10),
        _CountCard(icon: Icons.videocam_rounded, tone: Tone.coral, value: asInt(counts['lives']), label: copy.pick('حصص مباشرة', 'Live classes'), points: '+30'),
      ]),
      SectionTitle(copy.pick('الأوسمة ($unlocked/${badges.length})', 'Badges ($unlocked/${badges.length})')),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: badges.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 168),
        itemBuilder: (context, i) => _BadgeTile(badge: badges[i], copy: session),
      ),
      if (recent.isNotEmpty) ...[
        SectionTitle(copy.pick('آخر النشاطات', 'Recent activity')),
        BCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(children: [
            for (var i = 0; i < recent.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(border: i == recent.length - 1 ? null : const Border(bottom: BorderSide(color: B.lineSoft))),
                child: Row(children: [
                  _KindIcon(kind: asText(recent[i]['kind'])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_kindLabel(asText(recent[i]['kind']), copy.arabic), style: T.label),
                      if (asDate(recent[i]['createdAt']) != null) Text(ago(asDate(recent[i]['createdAt'])!, copy.arabic), style: T.tiny),
                    ]),
                  ),
                  Tag('+${asInt(recent[i]['points'])} XP', tone: Tone.yellow, icon: Icons.bolt_rounded),
                ]),
              ),
          ]),
        ),
      ],
    ]);
  }

  String _day(String text, bool arabic) {
    final date = DateTime.tryParse(text);
    return date == null ? '' : dayLetter(date, arabic);
  }
}

String _kindLabel(String kind, bool arabic) => switch (kind) {
      'lesson' => arabic ? 'أكملت درساً' : 'Finished a lesson',
      'exam' => arabic ? 'سلّمت اختباراً' : 'Submitted an exam',
      'live' => arabic ? 'حضرت حصة مباشرة' : 'Attended a live class',
      _ => kind,
    };

class _KindIcon extends StatelessWidget {
  const _KindIcon({required this.kind});
  final String kind;
  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (kind) {
      'lesson' => (Icons.play_lesson_rounded, Tone.sky),
      'exam' => (Icons.quiz_rounded, Tone.purple),
      'live' => (Icons.videocam_rounded, Tone.coral),
      _ => (Icons.bolt_rounded, Tone.yellow),
    };
    return Container(width: 40, height: 40, decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: tone.text, size: 22));
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.icon, required this.color, required this.value, required this.label});
  final IconData icon;
  final Color color;
  final int value;
  final String label;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        CountUp(value: value, style: T.h2.copyWith(color: Colors.white)),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny.copyWith(color: Colors.white54, fontSize: 10.5)),
      ]),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({required this.icon, required this.tone, required this.value, required this.label, required this.points});
  final IconData icon;
  final Tone tone;
  final int value;
  final String label;
  final String points;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: BCard(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 34, height: 34, decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: tone.text, size: 19)),
            const Spacer(),
            Text(points, style: T.tiny.copyWith(color: B.yellowText)),
          ]),
          const SizedBox(height: 10),
          CountUp(value: value, style: T.h1),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny),
        ]),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.copy});
  final Map<String, dynamic> badge;
  final Session copy;
  static const _names = <String, (String, String, IconData, Tone)>{
    'first_lesson': ('الدرس الأول', 'First lesson', Icons.play_lesson_rounded, Tone.sky),
    'ten_lessons': ('عشرة دروس', 'Ten lessons', Icons.menu_book_rounded, Tone.sky),
    'first_exam': ('أول اختبار', 'First exam', Icons.quiz_rounded, Tone.purple),
    'five_exams': ('خمسة اختبارات', 'Five exams', Icons.workspace_premium_rounded, Tone.purple),
    'first_live': ('أول حصة مباشرة', 'First live class', Icons.videocam_rounded, Tone.coral),
    'five_lives': ('خمس حصص مباشرة', 'Five live classes', Icons.live_tv_rounded, Tone.coral),
    'streak_3': ('ثلاثة أيام متتالية', '3-day streak', Icons.local_fire_department_rounded, Tone.yellow),
    'streak_7': ('أسبوع كامل', '7-day streak', Icons.whatshot_rounded, Tone.yellow),
    'xp_100': ('100 نقطة', '100 XP', Icons.bolt_rounded, Tone.green),
    'xp_500': ('500 نقطة', '500 XP', Icons.auto_awesome_rounded, Tone.green),
  };

  @override
  Widget build(BuildContext context) {
    final arabic = copy.copy.arabic;
    final key = asText(badge['key']);
    final meta = _names[key] ?? (key, key, Icons.star_rounded, Tone.green);
    final unlocked = badge['unlocked'] == true;
    final goal = asInt(badge['goal']);
    final value = asInt(badge['progress']);
    final tone = unlocked ? meta.$4 : Tone.navy;
    final when = asDate(badge['unlockedAt']);
    return Semantics(
      label: '${arabic ? meta.$1 : meta.$2}: $value/$goal',
      child: BCard(
        padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
        child: Column(children: [
          ProgressRing(
            value: goal == 0 ? 0 : value / goal,
            size: 70,
            stroke: 6,
            tone: unlocked ? meta.$4 : Tone.sky,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(color: unlocked ? tone.solid : B.lineSoft, shape: BoxShape.circle, boxShadow: unlocked ? [BoxShadow(color: tone.lip, offset: const Offset(0, 3))] : null),
              child: Icon(unlocked ? meta.$3 : Icons.lock_rounded, color: unlocked ? Colors.white : B.faint, size: 24),
            ),
          ),
          const SizedBox(height: 10),
          Text(arabic ? meta.$1 : meta.$2, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: T.label.copyWith(fontSize: 12.5, color: unlocked ? B.ink : B.muted)),
          const Spacer(),
          Text(unlocked && when != null ? shortDate(when, arabic) : '$value/$goal', style: T.tiny.copyWith(color: unlocked ? tone.text : B.faint)),
        ]),
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.session, required this.data, required this.period, required this.scope, required this.onChange});
  final Session session;
  final Map<String, dynamic>? data;
  final String period;
  final String scope;
  final void Function(String period, String scope) onChange;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final items = asMaps(data?['items']);
    final me = asMap(data?['me']);
    final grade = asText(data?['grade']);
    final podium = items.take(3).toList();
    final rest = items.skip(3).toList();
    final meInTop = items.any((row) => row['me'] == true);
    return ListView(padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 32), children: [
      Segments(labels: [copy.pick('هذا الأسبوع', 'This week'), copy.pick('كل الوقت', 'All time')], index: period == 'week' ? 0 : 1, onSelect: (i) => onChange(i == 0 ? 'week' : 'all', scope)),
      const SizedBox(height: 10),
      Segments(labels: [copy.pick('كل الطلاب', 'Everyone'), grade.isEmpty ? copy.pick('مرحلتي', 'My grade') : grade], index: scope == 'all' ? 0 : 1, onSelect: (i) => onChange(period, i == 0 ? 'all' : 'grade')),
      if (scope == 'grade' && asText(data?['scope']) == 'all')
        Padding(padding: const EdgeInsets.only(top: 10), child: Text(copy.pick('أضف مرحلتك من الملف لترى ترتيب مرحلتك.', 'Add your grade in your profile to see your grade ranking.'), style: T.small)),
      const SizedBox(height: 18),
      if (items.isEmpty)
        EmptyView(scene: Scene.trophy, title: copy.pick('لا نقاط في هذه الفترة بعد', 'No XP in this period yet'), hint: copy.pick('أكمل درساً لتظهر هنا.', 'Finish a lesson to show up here.'))
      else ...[
        _Podium(rows: podium),
        const SizedBox(height: 16),
        for (final row in rest) Padding(padding: const EdgeInsets.only(bottom: 8), child: _RankRow(row: row)),
        if (!meInTop && me.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(copy.pick('ترتيبك', 'Your rank'), style: T.small),
          const SizedBox(height: 8),
          _RankRow(row: me),
        ],
        const SizedBox(height: 8),
        Text(copy.pick('${asInt(data?['players'])} طالب في الترتيب', '${asInt(data?['players'])} students ranked'), textAlign: TextAlign.center, style: T.tiny),
      ],
    ]);
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.rows});
  final List<Map<String, dynamic>> rows;
  @override
  Widget build(BuildContext context) {
    Widget place(int i, double height, Tone tone) {
      if (i >= rows.length) return const Expanded(child: SizedBox());
      final row = rows[i];
      final name = asText(row['name']);
      return Expanded(
        child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (i == 0) const Icon(Icons.emoji_events_rounded, color: B.yellow, size: 30),
          Avatar(name: name, url: mediaUrl(row['photoUrl']), size: i == 0 ? 64 : 54, ring: row['me'] == true ? B.green : tone.solid),
          const SizedBox(height: 6),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.label.copyWith(fontSize: 13)),
          Text('${asInt(row['xp'])} XP', style: T.tiny.copyWith(color: B.yellowText)),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: height),
            duration: B.motion(context, const Duration(milliseconds: 700)),
            curve: B.ease,
            builder: (context, h, _) => Container(
              height: h,
              decoration: BoxDecoration(color: tone.solid, borderRadius: const BorderRadius.vertical(top: Radius.circular(14)), boxShadow: [BoxShadow(color: tone.lip, offset: const Offset(0, -3))]),
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 8),
              child: Text('${asInt(row['rank'])}', style: T.h1.copyWith(color: tone.onSolid)),
            ),
          ),
        ]),
      );
    }

    return SizedBox(
      height: 250,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        place(1, 80, Tone.sky),
        const SizedBox(width: 8),
        place(0, 110, Tone.yellow),
        const SizedBox(width: 8),
        place(2, 60, Tone.coral),
      ]),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.row});
  final Map<String, dynamic> row;
  @override
  Widget build(BuildContext context) {
    final mine = row['me'] == true;
    final rank = row['rank'];
    return BCard(
      color: mine ? B.greenSoft : Colors.white,
      border: mine ? B.green : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(children: [
        SizedBox(width: 32, child: Text(rank == null ? '—' : '${asInt(rank)}', style: T.h3.copyWith(color: B.muted))),
        Avatar(name: asText(row['name']), url: mediaUrl(row['photoUrl']), size: 40),
        const SizedBox(width: 12),
        Expanded(child: Text(asText(row['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.label)),
        const Icon(Icons.bolt_rounded, color: B.yellow, size: 20),
        Text('${asInt(row['xp'])}', style: T.h3),
      ]),
    );
  }
}
