import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import '../student_rules.dart';
import 'course.dart';
import 'summary.dart';
import 'exams.dart';
import 'teacher.dart';

/// The message to show for a failed call, in the person's language.
String failText(Object reason, Session session) {
  if (reason is ApiException) return studentMessage(reason.code, reason.message, session.copy.arabic);
  return session.copy.pick('تعذّر الاتصال. تحقّق من الإنترنت.', 'Could not connect. Check your internet.');
}

/// Runs a call and returns either its value or the exception, so a page can load several at once.
Future<Object?> guard(Future<dynamic> call) async {
  try {
    return await call;
  } on ApiException catch (reason) {
    return reason;
  } catch (reason) {
    return reason;
  }
}

/// Opens the right page for a redeemed or linked item.
Future<void> openTarget(BuildContext context, Session session, String type, String id) async {
  if (id.isEmpty) return;
  switch (type) {
    case 'Course':
      await Navigator.push(context, bRoute(CoursePage(session: session, id: id)));
    case 'Summary':
      await Navigator.push(context, bRoute(SummaryPage(session: session, id: id)));
    case 'Exam':
      await Navigator.push(context, bRoute(ExamPage(session: session, id: id)));
    case 'Teacher':
      await Navigator.push(context, bRoute(TeacherPage(session: session, id: id)));
  }
}

/* ------------------------------------------------------------------ */
/* Course cards                                                        */
/* ------------------------------------------------------------------ */

/// A course as the server describes it: cover, subject, title, teacher, and progress when known.
class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.row, required this.session, this.width});
  final Map<String, dynamic> row;
  final Session session;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final title = asText(row['title']);
    final id = asText(row['id']);
    final lessons = asInt(row['lessons']);
    final done = asInt(row['done']);
    final unlocked = row['unlocked'] == true;
    final subject = asText(row['subject']);
    final grade = asText(row['grade']);
    final teacher = asText(row['teacherName']);
    final free = asInt(row['freeLessons']);
    final tone = Tone.of(subject.isEmpty ? title : subject);
    return SizedBox(
      width: width,
      child: BCard(
        padding: EdgeInsets.zero,
        label: title,
        onTap: () => Navigator.push(context, bRoute(CoursePage(session: session, id: id))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(B.r3)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(fit: StackFit.expand, children: [
                Hero(tag: 'cover-$id', child: NetPic(url: mediaUrl(row['coverUrl']), seed: title)),
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: Wrap(spacing: 6, children: [
                    if (subject.isNotEmpty) Tag(subject, tone: tone, solid: true),
                    if (unlocked) Tag(copy.pick('مفعّلة', 'Unlocked'), tone: Tone.green, icon: Icons.lock_open_rounded, solid: true),
                  ]),
                ),
                if (free > 0 && !unlocked)
                  PositionedDirectional(bottom: 10, start: 10, child: Tag(copy.pick('$free دروس مجانية', '$free free lessons'), tone: Tone.yellow, icon: Icons.play_circle_rounded, solid: true)),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.h3.copyWith(height: 1.3)),
              const SizedBox(height: 8),
              Row(children: [
                Avatar(name: teacher.isEmpty ? title : teacher, url: mediaUrl(row['teacherPhotoUrl']), size: 24),
                const SizedBox(width: 8),
                Expanded(child: Text(teacher.isEmpty ? grade : teacher, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.small)),
                if (lessons > 0) Text(copy.pick('$lessons درس', '$lessons lessons'), style: T.tiny),
              ]),
              if (unlocked && lessons > 0) ...[
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: ProgressLine(value: done / lessons, height: 8)),
                  const SizedBox(width: 10),
                  Text('$done/$lessons', style: T.tiny.copyWith(color: B.greenText)),
                ]),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Horizontal carousel of course cards.
class CourseStrip extends StatelessWidget {
  const CourseStrip({super.key, required this.rows, required this.session, this.height = 268});
  final List<Map<String, dynamic>> rows;
  final Session session;
  final double height;
  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 56).clamp(220.0, 300.0);
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: B.gutter),
        itemCount: rows.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) => Align(alignment: Alignment.topCenter, child: CourseCard(row: rows[i], session: session, width: rows.length == 1 ? width + 40 : width)),
      ),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Teacher cards                                                       */
/* ------------------------------------------------------------------ */

/// Teacher as a compact profile card with a live follow button.
class TeacherCard extends StatefulWidget {
  const TeacherCard({super.key, required this.row, required this.session, this.width = 168});
  final Map<String, dynamic> row;
  final Session session;
  final double width;
  @override
  State<TeacherCard> createState() => _TeacherCardState();
}

class _TeacherCardState extends State<TeacherCard> {
  late bool following = widget.row['following'] == true;
  late int followers = asInt(widget.row['followers']);
  var busy = false;

  Future<void> toggle() async {
    final id = asText(widget.row['id']);
    setState(() => busy = true);
    try {
      final result = asMap(following ? await widget.session.api.delete('/api/student/teachers/$id/follow') : await widget.session.api.post('/api/student/teachers/$id/follow'));
      if (mounted) setState(() { following = result['following'] == true; followers = asInt(result['followers']); });
    } catch (reason) {
      if (mounted) toast(context, failText(reason, widget.session), tone: ToastTone.bad);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final row = widget.row;
    final name = firstMeta(row, const ['name', 'firstName']);
    final subject = asText(row['subject']);
    final tone = Tone.of(subject.isEmpty ? name : subject);
    return SizedBox(
      width: widget.width,
      child: BCard(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        label: name,
        onTap: () => Navigator.push(context, bRoute(TeacherPage(session: widget.session, id: asText(row['id'])))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Avatar(name: name, url: mediaUrl(row['photoUrl']), size: 64, ring: tone.solid),
          const SizedBox(height: 10),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: T.h3.copyWith(fontSize: 15)),
          const SizedBox(height: 2),
          Text(subject.isEmpty ? copy.pick('معلّم', 'Teacher') : subject, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.small.copyWith(color: tone.text)),
          const SizedBox(height: 6),
          Text(copy.pick('$followers متابِع', '$followers followers'), style: T.tiny),
          const SizedBox(height: 10),
          BButton(
            small: true,
            label: following ? copy.pick('تتابعه', 'Following') : copy.pick('متابعة', 'Follow'),
            icon: following ? Icons.check_rounded : Icons.add_rounded,
            variant: following ? BVariant.white : BVariant.sky,
            busy: busy,
            onPressed: toggle,
          ),
        ]),
      ),
    );
  }
}

class TeacherStrip extends StatelessWidget {
  const TeacherStrip({super.key, required this.rows, required this.session});
  final List<Map<String, dynamic>> rows;
  final Session session;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 252,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: B.gutter),
        itemCount: rows.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) => Align(alignment: Alignment.topCenter, child: TeacherCard(row: rows[i], session: session)),
      ),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Live sessions                                                       */
/* ------------------------------------------------------------------ */

/// A live class row: date block, title, teacher, and its phase from the server.
class SessionCard extends StatelessWidget {
  const SessionCard({super.key, required this.row, required this.session, required this.onJoin});
  final Map<String, dynamic> row;
  final Session session;
  final VoidCallback? onJoin;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final when = asDate(row['startsAt']);
    final title = firstMeta(row, const ['title', 'classroomTitle']);
    final teacher = asText(row['teacherName']);
    final phase = asText(row['phase']);
    final minutes = asInt(row['durationMinutes']);
    final live = phase == 'live';
    final tone = live ? Tone.coral : (phase == 'lobby' ? Tone.yellow : Tone.sky);
    return BCard(
      onTap: onJoin,
      label: title,
      child: Row(children: [
        Container(
          width: 58,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(B.r2)),
          child: Column(children: [
            Text(when == null ? '—' : month(when, copy.arabic), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny.copyWith(color: tone.text, fontSize: 10.5)),
            Text(when == null ? '' : '${when.day}', style: T.h1.copyWith(color: tone.text, height: 1.1)),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title.isEmpty ? copy.meeting : title, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h3),
            const SizedBox(height: 4),
            Text(
              [if (when != null) clock(when, copy.arabic), if (minutes > 0) copy.pick('$minutes دقيقة', '$minutes min'), if (teacher.isNotEmpty) teacher].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.small,
            ),
          ]),
        ),
        const SizedBox(width: 8),
        if (live)
          Tag(copy.pick('مباشر', 'Live'), tone: Tone.coral, icon: Icons.circle, solid: true)
        else if (phase == 'lobby')
          Tag(copy.pick('غرفة الانتظار', 'Lobby'), tone: Tone.yellow)
        else if (phase == 'ended' || phase == 'cancelled')
          Tag(phase == 'ended' ? copy.pick('انتهت', 'Ended') : copy.pick('ملغاة', 'Cancelled'), tone: Tone.navy)
        else
          const Icon(Icons.chevron_right_rounded, color: B.faint),
      ]),
    );
  }
}
