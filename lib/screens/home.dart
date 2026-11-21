import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';
import 'explore.dart';
import 'live.dart';
import 'profile.dart';
import 'progress.dart';
import 'redeem.dart';
import 'teacher.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.session, required this.onOpenSchedule, required this.onOpenInbox, required this.onOpenExplore, required this.unread});
  final Session session;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenInbox;
  final VoidCallback onOpenExplore;
  final int unread;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Map<String, dynamic>? home;
  Map<String, dynamic>? progress;
  Map<String, dynamic>? account;
  Map<String, dynamic>? explore;
  final done = <String, int>{};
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
      guard(session.api.get('/api/student/home')),
      guard(session.api.get('/api/student/progress')),
      guard(session.api.get('/api/student/account')),
      guard(session.api.get('/api/student/unlocked?type=Course&pageSize=50')),
      guard(session.api.get('/api/student/explore')),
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
        home = asMap(first);
        error = '';
      } else {
        error = failText(first ?? '', session);
      }
      if (results[1] is Map) progress = asMap(results[1]);
      if (results[2] is Map) account = asMap(results[2]);
      if (results[4] is Map) explore = asMap(results[4]);
      done.clear();
      for (final row in asMaps(results[3] is Map ? asMap(results[3])['items'] : null)) {
        done[asText(row['targetId'])] = asInt(row['done']);
      }
    });
  }

  Future<void> redeem() async {
    final result = await askRedeem(context, session);
    if (!mounted || result == null) return;
    await load();
    if (!mounted) return;
    await openTarget(context, session, asText(result['targetType']), asText(result['targetId']));
    if (mounted) load();
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final courses = [
      for (final row in asMaps(home?['courses'])) {...row, 'unlocked': true, 'done': done[asText(row['id'])] ?? 0},
    ];
    final sessions = asMaps(home?['sessions']);
    final ads = asMaps(home?['ads']);
    final teachers = asMaps(home?['teachers']);
    final suggested = [...asMaps(explore?['forGrade']), ...asMaps(explore?['popular'])];
    final seen = <String>{};
    final picks = [for (final row in suggested) if (row['unlocked'] != true && seen.add(asText(row['id']))) row].take(8).toList();
    final firstName = asText(account?['firstName']);
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? copy.pick('صباح الخير', 'Good morning') : hour < 18 ? copy.pick('نهارك سعيد', 'Good afternoon') : copy.pick('مساء الخير', 'Good evening');
    final streak = asMap(progress?['streak']);

    return RefreshIndicator(
      color: B.green,
      onRefresh: load,
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(B.gutter, 12, B.gutter, 0),
              child: Row(children: [
                Press(
                  label: copy.profile,
                  onTap: progress == null ? null : () => Navigator.push(context, bRoute(ProgressPage(session: session))),
                  child: Avatar(name: firstName.isEmpty ? copy.brand : firstName, url: mediaUrl(account?['photoUrl']), size: 48, ring: B.green),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(greeting, style: T.small),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(color: B.yellow, borderRadius: BorderRadius.circular(4)),
                        child: Text(firstName.isEmpty ? copy.student : firstName, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h2),
                      ),
                    ),
                  ]),
                ),
                RoundIcon(icon: Icons.search_rounded, tooltip: copy.search, onTap: () => Navigator.push(context, bRoute(SearchPage(session: session)))),
                const SizedBox(width: 10),
                RoundIcon(icon: Icons.notifications_rounded, tooltip: copy.inbox, badge: widget.unread, onTap: widget.onOpenInbox),
              ]),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 18, B.gutter, 0),
          sliver: SliverToBoxAdapter(
            child: loading && progress == null
                ? const Shimmer(child: Bone(height: 168, radius: B.r4))
                : _ProgressHero(session: session, progress: progress, onOpen: () => Navigator.push(context, bRoute(ProgressPage(session: session)))),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 14, B.gutter, 0),
          sliver: SliverToBoxAdapter(child: _RedeemCard(session: session, onTap: redeem)),
        ),
        if (error.isNotEmpty)
          SliverToBoxAdapter(child: ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))),
        if (loading)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(B.gutter),
              child: Shimmer(child: Column(children: [Bone(height: 22, width: 160), SizedBox(height: 14), Bone(height: 230, radius: B.r3)])),
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: B.gutter),
            sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('أكمل التعلّم', 'Keep learning'), action: courses.isEmpty ? null : copy.viewAll, onAction: () => Navigator.push(context, bRoute(LibraryPage(session: session))))),
          ),
          SliverToBoxAdapter(
            child: courses.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: B.gutter),
                    child: BCard(
                      child: EmptyView(
                        compact: true,
                        scene: Scene.books,
                        title: copy.pick('لم تفعّل أي دورة بعد', 'No courses unlocked yet'),
                        hint: copy.pick('فعّل كود دورتك أو تصفّح الدورات المتاحة.', 'Redeem your course code or browse available courses.'),
                        action: BButton(label: copy.pick('تصفّح الدورات', 'Browse courses'), variant: BVariant.sky, small: true, expand: false, icon: Icons.explore_rounded, onPressed: widget.onOpenExplore),
                      ),
                    ),
                  )
                : CourseStrip(rows: courses, session: session),
          ),
          if (sessions.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: B.gutter),
              sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('حصصك المباشرة', 'Your live classes'), action: copy.schedule, onAction: widget.onOpenSchedule)),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: B.gutter),
              sliver: SliverList.separated(
                itemCount: sessions.take(3).length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => SessionCard(
                  row: sessions[i],
                  session: session,
                  onJoin: () => Navigator.push(context, bRoute(LiveRoomPage(session: session, sessionId: asText(sessions[i]['id'])))),
                ),
              ),
            ),
          ],
          if (teachers.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: B.gutter),
              sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('معلّمون مميّزون', 'Featured teachers'), action: copy.viewAll, onAction: () => Navigator.push(context, bRoute(TeachersPage(session: session))))),
            ),
            SliverToBoxAdapter(child: TeacherStrip(rows: teachers, session: session)),
          ],
          if (picks.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: B.gutter),
              sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('مقترح لك', 'Picked for you'), action: copy.viewAll, onAction: widget.onOpenExplore)),
            ),
            SliverToBoxAdapter(child: CourseStrip(rows: picks, session: session)),
          ],
          if (ads.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: B.gutter),
              sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('إعلانات', 'Announcements'))),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: B.gutter),
              sliver: SliverList.separated(
                itemCount: ads.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _AdCard(row: ads[i], index: i),
              ),
            ),
          ],
          if (streak.isNotEmpty && asInt(streak['current']) == 0 && courses.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(B.gutter, 22, B.gutter, 0),
              sliver: SliverToBoxAdapter(
                child: BCard(
                  color: B.purpleSoft,
                  child: Row(children: [
                    const Sprout(size: 76, mood: Mood.think),
                    const SizedBox(width: 12),
                    Expanded(child: Text(copy.pick('أكمل درساً اليوم لتبدأ سلسلة أيام جديدة.', 'Finish a lesson today to start a new streak.'), style: T.label.copyWith(color: B.purpleText))),
                  ]),
                ),
              ),
            ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ]),
    );
  }
}

/// Today's XP, the streak, and the last seven days, all from /progress.
class _ProgressHero extends StatelessWidget {
  const _ProgressHero({required this.session, required this.progress, required this.onOpen});
  final Session session;
  final Map<String, dynamic>? progress;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final data = progress ?? const {};
    final week = asMaps(data['week']);
    final today = asInt(data['todayXp']);
    final streak = asMap(data['streak']);
    final max = week.fold<int>(1, (m, d) => asInt(d['xp']) > m ? asInt(d['xp']) : m);
    return Press(
      onTap: onOpen,
      label: copy.pick('تقدّمي', 'My progress'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xFF2F5D50), borderRadius: BorderRadius.circular(B.r3), border: Border.all(color: B.ink, width: 1.6), boxShadow: B.lift),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(copy.pick('نقاط اليوم', "Today's XP"), style: T.small.copyWith(color: Colors.white60)),
                const SizedBox(height: 4),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  CountUp(value: today, style: T.number.copyWith(color: Colors.white, fontSize: 36)),
                  const SizedBox(width: 6),
                  Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('XP', style: T.label.copyWith(color: B.yellow))),
                ]),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              StreakChip(asInt(streak['current']), dark: true, active: streak['activeToday'] == true),
              const SizedBox(height: 8),
              XpChip(asInt(data['xp']), dark: true),
            ]),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            height: 74,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < week.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: asInt(week[i]['xp']) / max),
                      duration: B.motion(context, Duration(milliseconds: 500 + i * 70)),
                      curve: B.ease,
                      builder: (context, v, _) => Container(
                        height: 6 + 44 * v,
                        decoration: BoxDecoration(
                          color: asInt(week[i]['xp']) > 0 ? (i == week.length - 1 ? B.yellow : Colors.white) : Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(_letter(asText(week[i]['day']), copy.arabic), style: T.tiny.copyWith(color: i == week.length - 1 ? Colors.white : Colors.white54)),
                  ]),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  String _letter(String day, bool arabic) {
    final date = DateTime.tryParse(day);
    return date == null ? '' : dayLetter(date, arabic);
  }
}

class _RedeemCard extends StatelessWidget {
  const _RedeemCard({required this.session, required this.onTap});
  final Session session;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    return BCard(
      onTap: onTap,
      label: copy.redeem,
      color: B.yellowSoft,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: B.yellow, borderRadius: BorderRadius.circular(12), border: Border.all(color: B.ink, width: 1.5)),
          child: const Icon(Icons.confirmation_number_rounded, color: B.ink),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(copy.redeem, style: T.h3.copyWith(color: B.yellowText)),
            Text(copy.pick('افتح دورة أو ملخصاً أو اختباراً أو صفاً مباشراً', 'Open a course, summary, exam, or live class'), maxLines: 2, overflow: TextOverflow.ellipsis, style: T.small.copyWith(color: B.yellowText)),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: B.yellowText),
      ]),
    );
  }
}

class _AdCard extends StatelessWidget {
  const _AdCard({required this.row, required this.index});
  final Map<String, dynamic> row;
  final int index;
  @override
  Widget build(BuildContext context) {
    final tone = Tone.all[(index + 1) % Tone.all.length];
    final link = asText(row['linkUrl']);
    return BCard(
      color: tone.soft,
      label: asText(row['title']),
      onTap: link.isEmpty ? null : () => launchUrl(Uri.parse(link)),
      child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: tone.solid, borderRadius: BorderRadius.circular(12), border: Border.all(color: B.ink, width: 1.5)), child: Icon(Icons.campaign_rounded, color: tone.onSolid)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(asText(row['title']), style: T.h3.copyWith(color: tone.text)),
            if (asText(row['body']).isNotEmpty) Text(asText(row['body']), style: T.small.copyWith(color: B.ink2)),
          ]),
        ),
        if (link.isNotEmpty) Icon(Icons.open_in_new_rounded, color: tone.text, size: 20),
      ]),
    );
  }
}
