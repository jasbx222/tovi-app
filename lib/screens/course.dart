import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';
import 'exams.dart';
import 'redeem.dart';
import 'teacher.dart';

class CoursePage extends StatefulWidget {
  const CoursePage({super.key, required this.session, required this.id});
  final Session session;
  final String id;

  @override
  State<CoursePage> createState() => _CoursePageState();
}

class _CoursePageState extends State<CoursePage> {
  Map<String, dynamic>? data;
  Map<String, dynamic> marks = const {};
  List<Map<String, dynamic>> exams = [];
  String error = '';
  var loading = true;
  var tab = 0;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final results = await Future.wait([
      guard(session.api.get('/api/student/courses/${widget.id}')),
      guard(session.api.get('/api/student/courses/${widget.id}/marks')),
      guard(session.api.get('/api/student/exams?courseId=${widget.id}&pageSize=50')),
    ]);
    if (!mounted) return;
    setState(() {
      loading = false;
      if (results[0] is Map) {
        data = asMap(results[0]);
        error = '';
      } else {
        error = failText(results[0] ?? '', session);
      }
      if (results[1] is Map) marks = asMap(results[1]);
      if (results[2] is Map) exams = asMaps(asMap(results[2])['items']);
    });
  }

  Future<void> mark(String kind) async {
    final copy = session.copy;
    final on = marks[kind == 'like' ? 'liked' : 'saved'] == true;
    HapticFeedback.selectionClick();
    try {
      final result = on
          ? asMap(await session.api.delete('/api/student/courses/${widget.id}/$kind'))
          : (await session.api.post('/api/student/courses/${widget.id}/$kind'), asMap(await session.api.get('/api/student/courses/${widget.id}/marks'))).$2;
      if (!mounted) return;
      setState(() => marks = result);
      toast(context, kind == 'like' ? (on ? copy.pick('أُزيل الإعجاب', 'Like removed') : copy.like) : (on ? copy.pick('أُزيلت من المحفوظات', 'Removed from saved') : copy.pick('حُفظت', 'Saved')), tone: ToastTone.ok);
    } catch (reason) {
      if (mounted) toast(context, failText(reason, session), tone: ToastTone.bad);
    }
  }

  Future<void> redeem() async {
    final result = await askRedeem(context, session);
    if (!mounted || result == null) return;
    if (asText(result['targetType']) == 'Course' && asText(result['targetId']) == widget.id) {
      await load();
      return;
    }
    toast(context, session.copy.pick('تم التفعيل. تجده من الرئيسية.', 'Redeemed. Open it from home.'), tone: ToastTone.ok);
  }

  List<Map<String, dynamic>> _ordered() {
    final chapters = [...asMaps(data?['chapters'])]..sort((a, b) => asInt(a['sortOrder']).compareTo(asInt(b['sortOrder'])));
    final lessons = asMaps(data?['lessons']);
    final out = <Map<String, dynamic>>[];
    for (final chapter in chapters) {
      final rows = [for (final l in lessons) if (l['chapterId'] == chapter['id']) l]..sort((a, b) => asInt(a['sortOrder']).compareTo(asInt(b['sortOrder'])));
      out.addAll([for (final l in rows) {...l, 'chapterTitle': asText(chapter['title'])}]);
    }
    if (chapters.isEmpty) out.addAll(lessons);
    return out;
  }

  Future<void> openLesson(List<Map<String, dynamic>> ordered, int index) async {
    final lesson = ordered[index];
    if (lesson['locked'] == true) {
      await redeem();
      return;
    }
    await Navigator.push(context, bRoute(LessonPage(session: session, course: asMap(data?['card']), lessons: ordered, index: index)));
    if (mounted) load();
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final card = asMap(data?['card']);
    final course = asMap(data?['course']);
    final enrolled = data?['enrolled'] == true;
    final title = firstMeta(card, const ['title']).isEmpty ? asText(course['title']) : asText(card['title']);
    final ordered = _ordered();
    final total = ordered.length;
    final completed = ordered.where((l) => l['completed'] == true).length;
    final nextIndex = ordered.indexWhere((l) => l['completed'] != true && l['locked'] != true);
    final cover = mediaUrl(card['coverUrl']);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: data == null
          ? Column(children: [
              BHeader(onBack: () => Navigator.pop(context), title: copy.pick('الدورة', 'Course')),
              Expanded(
                child: loading
                    ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Column(children: [Bone(height: 200, radius: B.r4), SizedBox(height: 16), Bone(height: 26, width: 220), SizedBox(height: 10), Bone(height: 90, radius: B.r3)])))
                    : ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again')),
              ),
            ])
          : Stack(children: [
              RefreshIndicator(
                color: B.green,
                onRefresh: load,
                child: CustomScrollView(slivers: [
                  SliverAppBar(
                    expandedHeight: 270,
                    pinned: true,
                    stretch: true,
                    backgroundColor: B.navy,
                    surfaceTintColor: Colors.transparent,
                    automaticallyImplyLeading: false,
                    leadingWidth: 64,
                    leading: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 14),
                      child: Center(child: RoundIcon(icon: Icons.arrow_back_rounded, tooltip: MaterialLocalizations.of(context).backButtonTooltip, onTap: () => Navigator.pop(context), size: 42)),
                    ),
                    actions: [
                      RoundIcon(icon: marks['liked'] == true ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: marks['liked'] == true ? B.coral : B.ink, tooltip: copy.like, onTap: () => mark('like'), size: 42),
                      const SizedBox(width: 8),
                      RoundIcon(icon: marks['saved'] == true ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: marks['saved'] == true ? B.skyText : B.ink, tooltip: copy.save, onTap: () => mark('save'), size: 42),
                      const SizedBox(width: 14),
                    ],
                    flexibleSpace: FlexibleSpaceBar(
                      stretchModes: const [StretchMode.zoomBackground],
                      background: Stack(fit: StackFit.expand, children: [
                        Hero(tag: 'cover-${widget.id}', child: NetPic(url: cover, seed: title)),
                        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x55161F2D), Color(0x00161F2D), Color(0xCC161F2D)], stops: [0, 0.4, 1]))),
                        PositionedDirectional(
                          start: B.gutter,
                          end: B.gutter,
                          bottom: 18,
                          child: Wrap(spacing: 6, runSpacing: 6, children: [
                            for (final (text, tone) in [
                              (asText(card['subject']), Tone.of(asText(card['subject']))),
                              (asText(card['grade']), Tone.sky),
                              (asText(card['section']), Tone.purple),
                            ])
                              if (text.isNotEmpty) Tag(text, tone: tone, solid: true),
                            if (enrolled) Tag(copy.pick('مفعّلة', 'Unlocked'), tone: Tone.green, icon: Icons.lock_open_rounded, solid: true),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(B.gutter, 18, B.gutter, 0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(title, style: T.display.copyWith(fontSize: 26)),
                        const SizedBox(height: 14),
                        _TeacherLine(session: session, card: card),
                        const SizedBox(height: 16),
                        Row(children: [
                          _Stat(icon: Icons.layers_rounded, tone: Tone.purple, value: asInt(card['chapters']), label: copy.pick('فصول', 'Chapters')),
                          _Stat(icon: Icons.play_lesson_rounded, tone: Tone.sky, value: asInt(card['lessons']), label: copy.lessons),
                          _Stat(icon: Icons.card_giftcard_rounded, tone: Tone.yellow, value: asInt(card['freeLessons']), label: copy.pick('مجانية', 'Free')),
                          _Stat(icon: Icons.favorite_rounded, tone: Tone.coral, value: asInt(marks['likes']), label: copy.pick('إعجاب', 'Likes')),
                        ]),
                        const SizedBox(height: 16),
                        if (enrolled)
                          _ProgressCard(session: session, done: completed, total: total, next: nextIndex < 0 ? null : ordered[nextIndex], onContinue: nextIndex < 0 ? null : () => openLesson(ordered, nextIndex))
                        else
                          _LockedCard(session: session, free: asInt(card['freeLessons']), onRedeem: redeem),
                        const SizedBox(height: 20),
                        Segments(
                          labels: [copy.lessons, copy.about, copy.pick('الاختبارات', 'Exams'), copy.timetable],
                          counts: [total, null, exams.length, null],
                          index: tab,
                          onSelect: (value) => setState(() => tab = value),
                        ),
                        const SizedBox(height: 18),
                        AnimatedSwitcher(
                          duration: B.motion(context, B.normal),
                          child: KeyedSubtree(
                            key: ValueKey(tab),
                            child: switch (tab) {
                              0 => _LessonPath(session: session, ordered: ordered, onOpen: (i) => openLesson(ordered, i)),
                              1 => _About(session: session, card: card, course: course, enrolled: enrolled, marks: marks, onMark: mark),
                              2 => _CourseExams(session: session, rows: exams),
                              _ => EmptyView(scene: Scene.calendar, title: copy.pick('لا يوجد جدول مرتبط بهذه الدورة.', 'This course has no timetable yet.'), compact: true),
                            },
                          ),
                        ),
                        const SizedBox(height: 120),
                      ]),
                    ),
                  ),
                ]),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(B.gutter, 12, B.gutter, 12),
                  decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: B.lineSoft, width: 1.5))),
                  child: SafeArea(
                    top: false,
                    child: enrolled
                        ? BButton(
                            label: nextIndex < 0 ? copy.pick('أكملت كل الدروس 🎉', 'All lessons done 🎉') : copy.pick('متابعة الدرس', 'Continue lesson'),
                            icon: Icons.play_arrow_rounded,
                            onPressed: nextIndex < 0 ? null : () => openLesson(ordered, nextIndex),
                          )
                        : BButton(label: copy.redeem, icon: Icons.lock_open_rounded, variant: BVariant.yellow, onPressed: redeem),
                  ),
                ),
              ),
            ]),
    );
  }
}

class _TeacherLine extends StatelessWidget {
  const _TeacherLine({required this.session, required this.card});
  final Session session;
  final Map<String, dynamic> card;
  @override
  Widget build(BuildContext context) {
    final name = asText(card['teacherName']);
    final id = asText(card['teacherId']);
    return BCard(
      padding: const EdgeInsets.all(12),
      label: name,
      onTap: id.isEmpty ? null : () => Navigator.push(context, bRoute(TeacherPage(session: session, id: id))),
      child: Row(children: [
        Avatar(name: name, url: mediaUrl(card['teacherPhotoUrl']), size: 46, ring: B.sky),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(session.copy.pick('المعلّم', 'Teacher'), style: T.tiny),
            Text(name.isEmpty ? '—' : name, style: T.h3),
          ]),
        ),
        Tag(session.copy.pick('الملف', 'Profile'), tone: Tone.sky, icon: Icons.person_rounded),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.tone, required this.value, required this.label});
  final IconData icon;
  final Tone tone;
  final int value;
  final String label;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: tone.text, size: 22)),
        const SizedBox(height: 6),
        CountUp(value: value, style: T.h3),
        Text(label, style: T.tiny, maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.session, required this.done, required this.total, required this.next, required this.onContinue});
  final Session session;
  final int done;
  final int total;
  final Map<String, dynamic>? next;
  final VoidCallback? onContinue;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final value = total == 0 ? 0.0 : done / total;
    return BCard(
      color: B.greenSoft,
      border: B.green.withValues(alpha: 0.4),
      onTap: onContinue,
      label: copy.pick('تقدّمك', 'Your progress'),
      child: Row(children: [
        ProgressRing(
          value: value,
          size: 74,
          stroke: 9,
          track: Colors.white,
          child: Text('${(value * 100).round()}%', style: T.h3.copyWith(color: B.greenText)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(copy.pick('أكملت $done من $total درس', '$done of $total lessons done'), style: T.h3.copyWith(color: B.greenText)),
            const SizedBox(height: 4),
            Text(
              next == null ? copy.pick('أحسنت! أنهيت كل الدروس المتاحة.', 'Well done! You finished every available lesson.') : copy.pick('التالي: ${asText(next!['title'])}', 'Next: ${asText(next!['title'])}'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: T.small.copyWith(color: B.ink2),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _LockedCard extends StatelessWidget {
  const _LockedCard({required this.session, required this.free, required this.onRedeem});
  final Session session;
  final int free;
  final VoidCallback onRedeem;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    return BCard(
      color: B.purpleSoft,
      onTap: onRedeem,
      label: copy.redeem,
      child: Row(children: [
        const SceneArt(Scene.lock, size: 84),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(copy.pick('الدورة بانتظار كود التفعيل', 'This course needs an activation code'), style: T.h3.copyWith(color: B.purpleText)),
            const SizedBox(height: 4),
            Text(
              free > 0 ? copy.pick('يمكنك مشاهدة $free دروس مجانية الآن.', 'You can watch $free free lessons now.') : copy.pick('فعّل كود الدورة لرؤية الفيديو.', 'Redeem a course code to see the video.'),
              style: T.small.copyWith(color: B.ink2),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Lessons as a path of nodes, grouped by chapter.
class _LessonPath extends StatelessWidget {
  const _LessonPath({required this.session, required this.ordered, required this.onOpen});
  final Session session;
  final List<Map<String, dynamic>> ordered;
  final ValueChanged<int> onOpen;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    if (ordered.isEmpty) return EmptyView(scene: Scene.books, title: copy.pick('لا توجد دروس بعد', 'No lessons yet'), compact: true);
    final children = <Widget>[];
    var chapter = '\u0000';
    var chapterIndex = 0;
    for (var i = 0; i < ordered.length; i++) {
      final lesson = ordered[i];
      final title = asText(lesson['chapterTitle']);
      if (title != chapter) {
        chapter = title;
        chapterIndex++;
        final tone = Tone.all[(chapterIndex - 1) % Tone.all.length];
        children.add(Padding(
          padding: EdgeInsets.only(top: children.isEmpty ? 0 : 18, bottom: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: tone.solid, borderRadius: BorderRadius.circular(B.r2), boxShadow: [BoxShadow(color: tone.lip, offset: const Offset(0, 4))]),
            child: Row(children: [
              Text(copy.pick('الفصل $chapterIndex', 'Unit $chapterIndex'), style: T.tiny.copyWith(color: tone.onSolid.withValues(alpha: 0.8))),
              const SizedBox(width: 10),
              Expanded(child: Text(title.isEmpty ? copy.lessons : title, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h3.copyWith(color: tone.onSolid))),
            ]),
          ),
        ));
      }
      children.add(_LessonNode(session: session, lesson: lesson, number: i + 1, onTap: () => onOpen(i), last: i == ordered.length - 1 || asText(ordered[i + 1]['chapterTitle']) != title));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}

class _LessonNode extends StatelessWidget {
  const _LessonNode({required this.session, required this.lesson, required this.number, required this.onTap, required this.last});
  final Session session;
  final Map<String, dynamic> lesson;
  final int number;
  final VoidCallback onTap;
  final bool last;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final locked = lesson['locked'] == true;
    final completed = lesson['completed'] == true;
    final free = lesson['isFree'] == true;
    final tone = completed ? Tone.green : (locked ? Tone.navy : Tone.sky);
    final thumb = youtubeThumb(lesson['youtubeId']);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 52,
          child: Column(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: locked ? B.line : tone.solid,
                shape: BoxShape.circle,
                boxShadow: locked ? null : [BoxShadow(color: tone.lip, offset: const Offset(0, 4))],
              ),
              child: Center(
                child: completed
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 26)
                    : locked
                        ? const Icon(Icons.lock_rounded, color: B.faint, size: 20)
                        : Text('$number', style: T.h3.copyWith(color: Colors.white)),
              ),
            ),
            if (!last) Expanded(child: Container(width: 4, margin: const EdgeInsets.symmetric(vertical: 4), decoration: BoxDecoration(color: completed ? B.green.withValues(alpha: 0.5) : B.line, borderRadius: BorderRadius.circular(4)))),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: BCard(
              padding: const EdgeInsets.all(10),
              onTap: onTap,
              label: asText(lesson['title']),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 84,
                    height: 56,
                    child: Stack(fit: StackFit.expand, children: [
                      NetPic(url: thumb, seed: asText(lesson['title'])),
                      Container(color: Colors.black.withValues(alpha: locked ? 0.35 : 0.12)),
                      Center(child: Icon(locked ? Icons.lock_rounded : Icons.play_circle_fill_rounded, color: Colors.white, size: 26)),
                    ]),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(asText(lesson['title']), maxLines: 2, overflow: TextOverflow.ellipsis, style: T.label.copyWith(color: locked ? B.muted : B.ink)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      if (completed) Tag(copy.pick('مكتمل', 'Done'), tone: Tone.green, icon: Icons.check_circle_rounded),
                      if (free && !completed) Tag(copy.pick('مجاني', 'Free'), tone: Tone.yellow, icon: Icons.card_giftcard_rounded),
                      if (locked) Tag(copy.pick('مقفل', 'Locked'), tone: Tone.navy, icon: Icons.lock_rounded),
                      if (!completed && !locked) Tag('+10 XP', tone: Tone.yellow, icon: Icons.bolt_rounded),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _About extends StatelessWidget {
  const _About({required this.session, required this.card, required this.course, required this.enrolled, required this.marks, required this.onMark});
  final Session session;
  final Map<String, dynamic> card;
  final Map<String, dynamic> course;
  final bool enrolled;
  final Map<String, dynamic> marks;
  final ValueChanged<String> onMark;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final description = firstMeta(card, const ['description']).isEmpty ? firstMeta(course, const ['description', 'body', 'summary']) : asText(card['description']);
    final created = asDate(course['createdAt']);
    final rows = <(IconData, String, String)>[
      (Icons.menu_book_rounded, copy.pick('المادة', 'Subject'), asText(card['subject'])),
      (Icons.school_rounded, copy.pick('المرحلة', 'Grade'), asText(card['grade'])),
      (Icons.account_tree_rounded, copy.pick('القسم', 'Section'), asText(card['section'])),
      (Icons.person_rounded, copy.pick('المعلّم', 'Teacher'), asText(card['teacherName'])),
      if (created != null) (Icons.event_rounded, copy.pick('تاريخ النشر', 'Published'), longDate(created, copy.arabic)),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      BCard(
        color: enrolled ? B.greenSoft : B.purpleSoft,
        shadow: false,
        child: Row(children: [
          Icon(enrolled ? Icons.verified_rounded : Icons.lock_clock_rounded, color: enrolled ? B.greenText : B.purpleText),
          const SizedBox(width: 10),
          Expanded(child: Text(enrolled ? copy.pick('الدورة مفعّلة.', 'This course is unlocked.') : copy.pick('الدورة بانتظار كود التفعيل.', 'This course is waiting for an activation code.'), style: T.label.copyWith(color: enrolled ? B.greenText : B.purpleText))),
        ]),
      ),
      const SizedBox(height: 16),
      Text(copy.pick('وصف الدورة', 'About this course'), style: T.h2),
      const SizedBox(height: 8),
      Text(description.isEmpty ? copy.pick('لم يضف المعلّم وصفاً لهذه الدورة بعد.', 'The teacher has not added a description yet.') : description, style: T.body.copyWith(fontSize: 16, height: 1.85, color: description.isEmpty ? B.faint : B.ink2)),
      const SizedBox(height: 18),
      BCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++)
            if (rows[i].$3.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: B.lineSoft))),
                child: Row(children: [
                  Icon(rows[i].$1, color: B.faint, size: 20),
                  const SizedBox(width: 10),
                  Text(rows[i].$2, style: T.small),
                  const Spacer(),
                  Flexible(child: Text(rows[i].$3, textAlign: TextAlign.end, style: T.label)),
                ]),
              ),
        ]),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: BButton(label: marks['liked'] == true ? copy.pick('أعجبتني', 'Liked') : copy.like, icon: marks['liked'] == true ? Icons.favorite_rounded : Icons.favorite_border_rounded, variant: marks['liked'] == true ? BVariant.coral : BVariant.white, onPressed: () => onMark('like'))),
        const SizedBox(width: 10),
        Expanded(child: BButton(label: marks['saved'] == true ? copy.pick('محفوظة', 'Saved') : copy.save, icon: marks['saved'] == true ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, variant: marks['saved'] == true ? BVariant.sky : BVariant.white, onPressed: () => onMark('save'))),
      ]),
    ]);
  }
}

class _CourseExams extends StatelessWidget {
  const _CourseExams({required this.session, required this.rows});
  final Session session;
  final List<Map<String, dynamic>> rows;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    if (rows.isEmpty) return EmptyView(scene: Scene.trophy, title: copy.pick('لا توجد اختبارات لهذه الدورة', 'No exams for this course'), compact: true);
    return Column(children: [for (final row in rows) Padding(padding: const EdgeInsets.only(bottom: 10), child: ExamTile(row: row, session: session))]);
  }
}

/* ------------------------------------------------------------------ */
/* Lesson viewer                                                       */
/* ------------------------------------------------------------------ */

class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.session, required this.course, required this.lessons, required this.index});
  final Session session;
  final Map<String, dynamic> course;
  final List<Map<String, dynamic>> lessons;
  final int index;
  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  late int index = widget.index;
  late final List<Map<String, dynamic>> lessons = [for (final l in widget.lessons) {...l}];
  var busy = false;

  Session get session => widget.session;
  Map<String, dynamic> get lesson => lessons[index];

  /// Records completion on the server. The server decides the XP and never awards it twice.
  Future<void> complete({bool quiet = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = asMap(await session.api.post('/api/student/lessons/${asText(lesson['id'])}/progress'));
      if (!mounted) return;
      final first = lesson['completed'] != true;
      setState(() => lesson['completed'] = true);
      final xp = asInt(result['xp']);
      if (xp > 0) {
        HapticFeedback.heavyImpact();
        celebrateXp(context, xp, caption: session.copy.pick('أحسنت! أكملت الدرس', 'Nice! Lesson complete'));
      } else if (!quiet && first) {
        toast(context, session.copy.pick('تم تسجيل التقدم', 'Progress saved'), tone: ToastTone.ok);
      }
    } on ApiException catch (reason) {
      if (mounted) toast(context, failText(reason, session), tone: ToastTone.bad);
    } catch (reason) {
      if (mounted) toast(context, failText(reason, session), tone: ToastTone.bad);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> play() async {
    final uri = Uri.tryParse(asText(lesson['videoReference']));
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    await complete(quiet: true);
  }

  void step(int delta) {
    var next = index + delta;
    while (next >= 0 && next < lessons.length && lessons[next]['locked'] == true) {
      next += delta;
    }
    if (next < 0 || next >= lessons.length) return;
    setState(() => index = next);
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final video = asText(lesson['videoReference']);
    final uri = Uri.tryParse(video);
    final playable = uri != null && (uri.isScheme('http') || uri.isScheme('https'));
    final completed = lesson['completed'] == true;
    final thumb = youtubeThumb(lesson['youtubeId']);
    final courseTitle = asText(widget.course['title']);
    final poster = thumb.isNotEmpty ? thumb : mediaUrl(widget.course['coverUrl']);
    final hasPrev = lessons.take(index).any((l) => l['locked'] != true);
    final hasNext = lessons.skip(index + 1).any((l) => l['locked'] != true);
    final done = lessons.where((l) => l['completed'] == true).length;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: courseTitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: B.gutter),
          child: Row(children: [
            Expanded(child: ProgressLine(value: lessons.isEmpty ? 0 : done / lessons.length, height: 12)),
            const SizedBox(width: 10),
            Text('$done/${lessons.length}', style: T.label.copyWith(color: B.greenText)),
          ]),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: B.motion(context, B.normal),
            transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
            child: ListView(
              key: ValueKey(index),
              padding: const EdgeInsets.fromLTRB(B.gutter, 18, B.gutter, 24),
              children: [
                Press(
                  onTap: playable ? play : null,
                  label: copy.pick('شاهد الدرس', 'Watch the lesson'),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(B.r4),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Stack(fit: StackFit.expand, children: [
                        NetPic(url: poster, seed: asText(lesson['title'])),
                        Container(color: B.navyDeep.withValues(alpha: 0.28)),
                        Center(
                          child: Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(color: playable ? Colors.white : Colors.white54, shape: BoxShape.circle, boxShadow: B.lift),
                            child: Icon(playable ? Icons.play_arrow_rounded : Icons.videocam_off_rounded, color: playable ? B.green : B.muted, size: 46),
                          ),
                        ),
                        if (completed) PositionedDirectional(top: 12, start: 12, child: Tag(copy.pick('مكتمل', 'Done'), tone: Tone.green, icon: Icons.check_circle_rounded, solid: true)),
                        if (lesson['isFree'] == true) PositionedDirectional(top: 12, end: 12, child: Tag(copy.pick('مجاني', 'Free'), tone: Tone.yellow, solid: true)),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (asText(lesson['chapterTitle']).isNotEmpty) Text(asText(lesson['chapterTitle']), style: T.small.copyWith(color: B.skyText, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(asText(lesson['title']), style: T.display.copyWith(fontSize: 25)),
                const SizedBox(height: 8),
                Text(copy.pick('الدرس ${index + 1} من ${lessons.length}', 'Lesson ${index + 1} of ${lessons.length}'), style: T.small),
                const SizedBox(height: 20),
                BCard(
                  color: completed ? B.greenSoft : B.yellowSoft,
                  shadow: false,
                  child: Row(children: [
                    Icon(completed ? Icons.emoji_events_rounded : Icons.bolt_rounded, color: completed ? B.greenText : B.yellowText, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        completed
                            ? copy.pick('أكملت هذا الدرس. تابع إلى الدرس التالي.', 'You finished this lesson. Move on to the next one.')
                            : copy.pick('شاهد الدرس ثم سجّل إكماله لتحصل على النقاط.', 'Watch the lesson, then mark it complete to earn XP.'),
                        style: T.label.copyWith(color: completed ? B.greenText : B.yellowText),
                      ),
                    ),
                  ]),
                ),
                if (!playable) ...[
                  const SizedBox(height: 12),
                  Text(copy.pick('لا يوجد رابط فيديو لهذا الدرس.', 'This lesson has no video link.'), style: T.small),
                ],
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(B.gutter, 12, B.gutter, 12),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: B.lineSoft, width: 1.5))),
          child: SafeArea(
            top: false,
            child: Row(children: [
              RoundIcon(icon: Icons.arrow_back_rounded, tooltip: copy.pick('السابق', 'Previous'), onTap: hasPrev ? () => step(-1) : null, color: hasPrev ? B.ink : B.line),
              const SizedBox(width: 10),
              Expanded(
                child: completed
                    ? BButton(label: hasNext ? copy.pick('الدرس التالي', 'Next lesson') : copy.pick('العودة للدورة', 'Back to course'), icon: Icons.arrow_forward_rounded, variant: BVariant.sky, onPressed: hasNext ? () => step(1) : () => Navigator.pop(context))
                    : playable
                        ? BButton(label: copy.pick('شاهد الدرس', 'Watch lesson'), icon: Icons.play_arrow_rounded, busy: busy, onPressed: play)
                        : BButton(label: copy.pick('سجّل الإكمال', 'Mark complete'), icon: Icons.check_rounded, busy: busy, onPressed: complete),
              ),
              if (!completed && playable) ...[
                const SizedBox(width: 10),
                RoundIcon(icon: Icons.check_rounded, tooltip: copy.pick('سجّل الإكمال', 'Mark complete'), onTap: busy ? null : complete, color: B.greenText),
              ],
              const SizedBox(width: 10),
              RoundIcon(icon: Icons.arrow_forward_rounded, tooltip: copy.pick('التالي', 'Next'), onTap: hasNext ? () => step(1) : null, color: hasNext ? B.ink : B.line),
            ]),
          ),
        ),
      ]),
    );
  }
}
