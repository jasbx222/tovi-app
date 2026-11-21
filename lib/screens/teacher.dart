import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';
import 'course.dart';
import 'live.dart';

class TeacherPage extends StatefulWidget {
  const TeacherPage({super.key, required this.session, required this.id});
  final Session session;
  final String id;
  @override
  State<TeacherPage> createState() => _TeacherPageState();
}

class _TeacherPageState extends State<TeacherPage> {
  Map<String, dynamic>? data;
  String error = '';
  var loading = true;
  var tab = 0;
  var busy = false;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final value = asMap(await session.api.get('/api/student/teachers/${widget.id}'));
      if (mounted) setState(() { data = value; error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, session); loading = false; });
    }
  }

  Future<void> toggleFollow() async {
    final teacher = asMap(data?['teacher']);
    final following = teacher['following'] == true;
    setState(() => busy = true);
    try {
      final result = asMap(following ? await session.api.delete('/api/student/teachers/${widget.id}/follow') : await session.api.post('/api/student/teachers/${widget.id}/follow'));
      if (!mounted) return;
      HapticFeedback.selectionClick();
      setState(() {
        data = {...?data, 'teacher': {...teacher, 'following': result['following'] == true, 'followers': asInt(result['followers'])}};
      });
      if (result['following'] == true) toast(context, session.copy.pick('تتابع الآن ${asText(teacher['name'])}', 'You now follow ${asText(teacher['name'])}'), tone: ToastTone.ok);
    } catch (reason) {
      if (mounted) toast(context, failText(reason, session), tone: ToastTone.bad);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    if (data == null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(children: [
          BHeader(onBack: () => Navigator.pop(context), title: copy.pick('المعلّم', 'Teacher')),
          Expanded(
            child: loading
                ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Column(children: [Bone(height: 96, width: 96, radius: 48), SizedBox(height: 14), Bone(height: 24, width: 180), SizedBox(height: 20), Bone(height: 80, radius: B.r3)])))
                : ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again')),
          ),
        ]),
      );
    }
    final teacher = asMap(data!['teacher']);
    final name = asText(teacher['name']);
    final subjects = [for (final s in (teacher['subjects'] is List ? teacher['subjects'] as List : const [])) asText(s)].where((s) => s.isNotEmpty).toList();
    final tone = Tone.of(asText(teacher['subject']).isEmpty ? name : asText(teacher['subject']));
    final following = teacher['following'] == true;
    final bio = asText(data!['bio']);
    final courses = asMaps(data!['courses']);
    final free = asMaps(data!['freeLessons']);
    final upcoming = asMaps(data!['upcoming']);
    final institute = asText(teacher['institute']);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        color: B.green,
        onRefresh: load,
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Stack(children: [
              Container(
                height: 190,
                decoration: BoxDecoration(color: tone.solid, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36))),
                child: Stack(children: [
                  Positioned(top: -40, right: -30, child: Container(width: 170, height: 170, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), shape: BoxShape.circle))),
                  Positioned(bottom: -50, left: 20, child: Container(width: 120, height: 120, decoration: BoxDecoration(color: tone.lip.withValues(alpha: 0.35), shape: BoxShape.circle))),
                ]),
              ),
              BHeader(onBack: () => Navigator.pop(context), light: true),
              Padding(
                padding: const EdgeInsets.only(top: 118),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: B.lift),
                    child: Hero(tag: 'teacher-${widget.id}', child: Avatar(name: name, url: mediaUrl(teacher['photoUrl']), size: 112)),
                  ),
                ),
              ),
            ]),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(B.gutter, 12, B.gutter, 0),
              child: Column(children: [
                Text(name, textAlign: TextAlign.center, style: T.display.copyWith(fontSize: 26)),
                const SizedBox(height: 8),
                Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
                  for (final subject in (subjects.isEmpty && asText(teacher['subject']).isNotEmpty ? [asText(teacher['subject'])] : subjects)) Tag(subject, tone: Tone.of(subject)),
                  if (institute.isNotEmpty) Tag(institute, tone: Tone.navy, icon: Icons.apartment_rounded),
                ]),
                const SizedBox(height: 18),
                BCard(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(children: [
                    _Count(value: asInt(teacher['followers']), label: copy.pick('متابِع', 'Followers')),
                    Container(width: 1.5, height: 36, color: B.lineSoft),
                    _Count(value: asInt(teacher['courses']), label: copy.pick('دورة', 'Courses')),
                    Container(width: 1.5, height: 36, color: B.lineSoft),
                    _Count(value: asInt(teacher['freeLessons']), label: copy.pick('درس مجاني', 'Free lessons')),
                  ]),
                ),
                const SizedBox(height: 14),
                BButton(
                  label: following ? copy.pick('تتابعه', 'Following') : copy.pick('متابعة', 'Follow'),
                  icon: following ? Icons.check_rounded : Icons.person_add_alt_1_rounded,
                  variant: following ? BVariant.white : BVariant.sky,
                  busy: busy,
                  onPressed: toggleFollow,
                ),
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  BCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Icon(Icons.format_quote_rounded, color: tone.text), const SizedBox(width: 6), Text(copy.pick('نبذة', 'About'), style: T.h3)]),
                      const SizedBox(height: 8),
                      Text(bio, style: T.body.copyWith(fontSize: 15.5, height: 1.8)),
                    ]),
                  ),
                ],
                const SizedBox(height: 20),
                Segments(
                  labels: [copy.pick('الدورات', 'Courses'), copy.pick('دروس مجانية', 'Free lessons'), copy.pick('الحصص', 'Classes')],
                  counts: [courses.length, free.length, upcoming.length],
                  index: tab,
                  onSelect: (value) => setState(() => tab = value),
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: B.motion(context, B.normal),
                  child: KeyedSubtree(
                    key: ValueKey(tab),
                    child: switch (tab) {
                      0 => courses.isEmpty
                          ? EmptyView(scene: Scene.books, title: copy.pick('لا توجد دورات بعد', 'No courses yet'), compact: true)
                          : Column(children: [for (final row in courses) Padding(padding: const EdgeInsets.only(bottom: 14), child: CourseCard(row: row, session: session))]),
                      1 => free.isEmpty
                          ? EmptyView(scene: Scene.books, title: copy.pick('لا توجد دروس مجانية', 'No free lessons'), compact: true)
                          : Column(children: [for (final row in free) Padding(padding: const EdgeInsets.only(bottom: 10), child: _FreeLesson(row: row, session: session))]),
                      _ => upcoming.isEmpty
                          ? EmptyView(scene: Scene.calendar, title: copy.pick('لا حصص قادمة', 'No upcoming classes'), compact: true)
                          : Column(children: [
                              for (final row in upcoming)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: SessionCard(
                                    row: row,
                                    session: session,
                                    onJoin: row['enrolled'] == true
                                        ? () => Navigator.push(context, bRoute(LiveRoomPage(session: session, sessionId: asText(row['id']))))
                                        : () => toast(context, copy.pick('هذه الحصة لطلاب الصف. فعّل كود الصف للانضمام.', 'This class is for enrolled students. Redeem the class code to join.')),
                                  ),
                                ),
                            ]),
                    },
                  ),
                ),
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label});
  final int value;
  final String label;
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [CountUp(value: value, style: T.h1), Text(label, style: T.tiny)]));
}

class _FreeLesson extends StatelessWidget {
  const _FreeLesson({required this.row, required this.session});
  final Map<String, dynamic> row;
  final Session session;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final video = asText(row['videoReference']);
    final uri = Uri.tryParse(video);
    final playable = uri != null && (uri.isScheme('http') || uri.isScheme('https'));
    return BCard(
      padding: const EdgeInsets.all(10),
      label: asText(row['title']),
      onTap: () {
        if (playable) {
          launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          Navigator.push(context, bRoute(CoursePage(session: session, id: asText(row['courseId']))));
        }
      },
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 96,
            height: 62,
            child: Stack(fit: StackFit.expand, children: [
              NetPic(url: youtubeThumb(row['youtubeId']), seed: asText(row['courseTitle'])),
              Container(color: Colors.black12),
              const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 30)),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(asText(row['title']), maxLines: 2, overflow: TextOverflow.ellipsis, style: T.label),
            const SizedBox(height: 4),
            Text([asText(row['courseTitle']), asText(row['chapterTitle'])].where((s) => s.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.small),
          ]),
        ),
        Tag(copy.pick('مجاني', 'Free'), tone: Tone.yellow),
      ]),
    );
  }
}

/// Every active teacher, searchable, plus the ones this student follows.
class TeachersPage extends StatefulWidget {
  const TeachersPage({super.key, required this.session, this.following = false});
  final Session session;
  final bool following;
  @override
  State<TeachersPage> createState() => _TeachersPageState();
}

class _TeachersPageState extends State<TeachersPage> {
  late var tab = widget.following ? 1 : 0;
  final query = TextEditingController();
  List<Map<String, dynamic>> rows = [];
  String error = '';
  var loading = true;
  Timer? _debounce;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    query.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final path = tab == 1 ? '/api/student/teachers/following' : '/api/student/teachers?pageSize=50${query.text.trim().isEmpty ? '' : '&q=${Uri.encodeQueryComponent(query.text.trim())}'}';
      final value = await session.api.get(path);
      if (mounted) setState(() { rows = asMaps(asMap(value)['items']); error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, session); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final columns = MediaQuery.sizeOf(context).width > 640 ? 3 : 2;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: copy.pick('المعلّمون', 'Teachers')),
        Padding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 0, B.gutter, 12),
          child: Column(children: [
            Segments(labels: [copy.pick('الكل', 'All'), copy.pick('أتابعهم', 'Following')], index: tab, onSelect: (i) { setState(() => tab = i); load(); }),
            if (tab == 0) ...[
              const SizedBox(height: 12),
              BField(
                label: copy.search,
                controller: query,
                icon: Icons.search_rounded,
                hint: copy.pick('اسم المعلّم', "Teacher's name"),
                action: TextInputAction.search,
                onSubmitted: (_) => load(),
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 400), load);
                },
              ),
            ],
          ]),
        ),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 220, radius: B.r3)))
              : error.isNotEmpty
                  ? ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : rows.isEmpty
                      ? EmptyView(scene: Scene.people, title: tab == 1 ? copy.pick('لا تتابع أي معلّم بعد', 'You do not follow anyone yet') : copy.pick('لا نتائج', 'No results'))
                      : RefreshIndicator(
                          color: B.green,
                          onRefresh: load,
                          child: GridView.builder(
                            padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 24),
                            itemCount: rows.length,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 240),
                            itemBuilder: (context, i) => TeacherCard(row: rows[i], session: session, width: double.infinity),
                          ),
                        ),
        ),
      ]),
    );
  }
}
