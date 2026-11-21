import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';
import 'live.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key, required this.session});
  final Session session;
  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  var tab = 0;
  List<Map<String, dynamic>> upcoming = [];
  List<Map<String, dynamic>> past = [];
  List<Map<String, dynamic>> replays = [];
  String error = '';
  var loading = true;
  late DateTime selected = dateOnly(DateTime.now());
  Timer? _tick;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    load();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) { if (mounted) setState(() {}); });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    final results = await Future.wait([
      guard(session.api.get('/api/student/sessions?pageSize=50')),
      guard(session.api.get('/api/student/sessions?when=past&pageSize=50')),
      guard(session.api.get('/api/student/replays?pageSize=50')),
    ]);
    if (!mounted) return;
    final first = results[0];
    if (first is ApiException && first.status == 401) {
      await session.signOut(tellServer: false);
      return;
    }
    setState(() {
      loading = false;
      if (first is Map) {
        upcoming = asMaps(asMap(first)['items']);
        error = '';
      } else {
        error = failText(first ?? '', session);
      }
      if (results[1] is Map) past = asMaps(asMap(results[1])['items']);
      if (results[2] is Map) replays = asMaps(asMap(results[2])['items']);
    });
  }

  Future<void> pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(primary: B.green, onPrimary: B.greenInk),
          datePickerTheme: DatePickerThemeData(backgroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(B.r4)), headerBackgroundColor: B.navy, headerForegroundColor: Colors.white),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked != null) setState(() => selected = dateOnly(picked));
  }

  void join(Map<String, dynamic> row) => Navigator.push(context, bRoute(LiveRoomPage(session: session, sessionId: asText(row['id']))));

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    return RefreshIndicator(
      color: B.green,
      onRefresh: load,
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(B.gutter, 16, B.gutter, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(copy.schedule, style: T.display)),
                  RoundIcon(icon: Icons.calendar_month_rounded, tooltip: copy.pick('اختر يوماً', 'Pick a day'), onTap: pickDay),
                ]),
                const SizedBox(height: 14),
                Segments(
                  labels: [copy.pick('القادمة', 'Upcoming'), copy.pick('السابقة', 'Past'), copy.pick('التسجيلات', 'Replays')],
                  counts: [upcoming.length, null, replays.length],
                  index: tab,
                  onSelect: (i) => setState(() => tab = i),
                ),
              ]),
            ),
          ),
        ),
        if (loading)
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Column(children: [Bone(height: 80, radius: B.r3), SizedBox(height: 14), Bone(height: 150, radius: B.r4)]))))
        else if (error.isNotEmpty)
          SliverToBoxAdapter(child: ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again')))
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(B.gutter, 18, B.gutter, 32),
            sliver: SliverToBoxAdapter(
              child: AnimatedSwitcher(
                duration: B.motion(context, B.normal),
                child: KeyedSubtree(key: ValueKey(tab), child: switch (tab) {
                  0 => _upcoming(copy),
                  1 => _past(copy),
                  _ => _replays(copy),
                }),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _upcoming(dynamic copy) {
    final start = selected.subtract(Duration(days: (selected.weekday + 1) % 7));
    final days = [for (var i = 0; i < 7; i++) start.add(Duration(days: i))];
    final dated = [for (final row in upcoming) if (asDate(row['startsAt']) != null) row];
    final dayRows = [for (final row in dated) if (sameDay(asDate(row['startsAt'])!, selected)) row];
    final next = dated.isEmpty ? null : dated.first;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (next != null) _NextUp(session: session, row: next, onJoin: () => join(next)),
      const SizedBox(height: 18),
      BCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(children: [
          Text('${month(selected, session.copy.arabic)} ${selected.year}', style: T.label),
          const SizedBox(height: 10),
          Row(children: [
            for (final day in days)
              Expanded(
                child: Press(
                  onTap: () => setState(() => selected = day),
                  label: longDate(day, session.copy.arabic),
                  child: Column(children: [
                    Text(dayLetter(day, session.copy.arabic), style: T.tiny.copyWith(color: sameDay(day, selected) ? B.skyText : B.faint)),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: B.motion(context, B.fast),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: sameDay(day, selected) ? B.sky : (sameDay(day, DateTime.now()) ? B.skySoft : Colors.transparent),
                        shape: BoxShape.circle,
                        boxShadow: sameDay(day, selected) ? const [BoxShadow(color: B.skyLip, offset: Offset(0, 3))] : null,
                      ),
                      alignment: Alignment.center,
                      child: Text('${day.day}', style: T.label.copyWith(color: sameDay(day, selected) ? Colors.white : B.ink)),
                    ),
                    const SizedBox(height: 5),
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: dated.any((r) => sameDay(asDate(r['startsAt'])!, day)) ? B.coral : Colors.transparent, shape: BoxShape.circle)),
                  ]),
                ),
              ),
          ]),
        ]),
      ),
      const SizedBox(height: 18),
      Text(sameDay(selected, DateTime.now()) ? session.copy.pick('حصص اليوم', "Today's classes") : longDate(selected, session.copy.arabic), style: T.h2),
      const SizedBox(height: 12),
      if (dayRows.isEmpty)
        EmptyView(scene: Scene.calendar, title: session.copy.pick('لا حصص في هذا اليوم', 'No classes on this day'), compact: true)
      else
        for (final row in dayRows) Padding(padding: const EdgeInsets.only(bottom: 10), child: SessionCard(row: row, session: session, onJoin: () => join(row))),
      if (upcoming.length > dayRows.length) ...[
        const SizedBox(height: 12),
        Text(session.copy.pick('كل الحصص القادمة', 'All upcoming classes'), style: T.h2),
        const SizedBox(height: 12),
        for (final row in upcoming) if (!dayRows.contains(row)) Padding(padding: const EdgeInsets.only(bottom: 10), child: SessionCard(row: row, session: session, onJoin: () => join(row))),
      ],
    ]);
  }

  Widget _past(dynamic copy) {
    if (past.isEmpty) return EmptyView(scene: Scene.calendar, title: session.copy.pick('لا حصص سابقة', 'No past classes'), compact: true);
    return Column(children: [
      for (final row in past)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: BCard(
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: row['attended'] == true ? B.greenSoft : B.lineSoft, borderRadius: BorderRadius.circular(14)),
                child: Icon(row['attended'] == true ? Icons.how_to_reg_rounded : Icons.event_busy_rounded, color: row['attended'] == true ? B.greenText : B.faint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(firstMeta(row, const ['title', 'classroomTitle']), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h3),
                  Text(
                    [
                      if (asDate(row['startsAt']) != null) shortDate(asDate(row['startsAt'])!, session.copy.arabic),
                      if (asText(row['teacherName']).isNotEmpty) asText(row['teacherName']),
                      if (asInt(row['minutes']) > 0) session.copy.pick('حضرت ${asInt(row['minutes'])} د', 'Attended ${asInt(row['minutes'])} min'),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.small,
                  ),
                ]),
              ),
              if (asInt(row['xp']) > 0) Tag('+${asInt(row['xp'])} XP', tone: Tone.yellow, icon: Icons.bolt_rounded)
              else if (asText(row['phase']) == 'cancelled') Tag(session.copy.pick('ملغاة', 'Cancelled'), tone: Tone.navy),
            ]),
          ),
        ),
    ]);
  }

  Widget _replays(dynamic copy) {
    if (replays.isEmpty) return EmptyView(scene: Scene.live, title: session.copy.pick('لا تسجيلات بعد', 'No recordings yet'), hint: session.copy.pick('تظهر هنا تسجيلات الحصص بعد انتهائها.', 'Class recordings show up here after they end.'), compact: true);
    return Column(children: [
      for (final row in replays)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: BCard(
            label: asText(row['title']),
            onTap: asText(row['url']).isEmpty ? null : () => launchUrl(Uri.parse(mediaUrl(row['url'])), mode: LaunchMode.externalApplication),
            child: Row(children: [
              Container(width: 52, height: 52, decoration: BoxDecoration(color: B.coralSoft, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.play_circle_fill_rounded, color: B.coral, size: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(asText(row['title']), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h3),
                  Text([asText(row['teacherName']), if (asInt(row['durationMinutes']) > 0) session.copy.pick('${asInt(row['durationMinutes'])} دقيقة', '${asInt(row['durationMinutes'])} min')].where((s) => s.isNotEmpty).join(' · '), style: T.small),
                ]),
              ),
            ]),
          ),
        ),
    ]);
  }
}

class _NextUp extends StatelessWidget {
  const _NextUp({required this.session, required this.row, required this.onJoin});
  final Session session;
  final Map<String, dynamic> row;
  final VoidCallback onJoin;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final when = asDate(row['startsAt'])!;
    final left = when.difference(DateTime.now());
    final phase = asText(row['phase']);
    final live = phase == 'live';
    final countdown = left.isNegative
        ? copy.pick('بدأت الآن', 'Started')
        : left.inDays > 0
            ? copy.pick('بعد ${left.inDays} يوم', 'In ${left.inDays} days')
            : left.inHours > 0
                ? copy.pick('بعد ${left.inHours} س ${left.inMinutes % 60} د', 'In ${left.inHours}h ${left.inMinutes % 60}m')
                : copy.pick('بعد ${left.inMinutes} دقيقة', 'In ${left.inMinutes} min');
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: live ? B.coral : B.navy, borderRadius: BorderRadius.circular(B.r4), boxShadow: B.lift),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Tag(live ? copy.pick('مباشر الآن', 'Live now') : copy.nextUp, tone: live ? Tone.navy : Tone.yellow, icon: live ? Icons.circle : Icons.schedule_rounded, solid: true),
          const Spacer(),
          Text(countdown, style: T.label.copyWith(color: Colors.white)),
        ]),
        const SizedBox(height: 14),
        Text(firstMeta(row, const ['title', 'classroomTitle']), maxLines: 2, overflow: TextOverflow.ellipsis, style: T.h1.copyWith(color: Colors.white)),
        const SizedBox(height: 6),
        Row(children: [
          Avatar(name: asText(row['teacherName']), url: mediaUrl(row['teacherPhotoUrl']), size: 26),
          const SizedBox(width: 8),
          Expanded(child: Text('${asText(row['teacherName'])} · ${clock(when, copy.arabic)} · ${copy.pick('${asInt(row['durationMinutes'])} دقيقة', '${asInt(row['durationMinutes'])} min')}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.small.copyWith(color: Colors.white70))),
        ]),
        const SizedBox(height: 16),
        BButton(label: live || phase == 'lobby' ? copy.pick('ادخل الحصة', 'Join the class') : copy.meeting, icon: Icons.videocam_rounded, variant: live ? BVariant.white : BVariant.primary, onPressed: onJoin),
      ]),
    );
  }
}
