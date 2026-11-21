import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import '../student_rules.dart';
import 'common.dart';
import 'exams.dart';
import 'progress.dart';
import 'teacher.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.session});
  final Session session;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? account;
  String privacy = '';
  String error = '';
  var loading = true;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final results = await Future.wait([guard(session.api.get('/api/student/account')), guard(session.api.get('/api/student/parameters'))]);
    if (!mounted) return;
    var link = '';
    if (results[1] is List) {
      for (final row in results[1] as List) {
        final map = asMap(row);
        if (map['key'] == 'privacy_url') link = asText(map['value']);
      }
    }
    setState(() {
      loading = false;
      privacy = link;
      if (results[0] is Map) {
        account = asMap(results[0]);
        error = '';
      } else {
        error = failText(results[0] ?? '', session);
      }
    });
  }

  Future<void> edit() async {
    final updated = await showBSheet<Map<String, dynamic>>(context, (context) => _EditSheet(session: session, account: account ?? const {}));
    if (updated != null && mounted) {
      setState(() => account = updated);
      toast(context, session.copy.pick('حُفظت بياناتك', 'Your details were saved'), tone: ToastTone.ok);
    }
  }

  Future<void> changePassword() async {
    final done = await showBSheet<bool>(context, (context) => _PasswordSheet(session: session));
    if (done == true && mounted) toast(context, session.copy.pick('تم تغيير كلمة المرور. خرجت الأجهزة الأخرى.', 'Password changed. Other devices were signed out.'), tone: ToastTone.ok);
  }

  Future<void> confirmSignOut() async {
    final copy = session.copy;
    final yes = await confirmSheet(context, title: copy.pick('تسجيل الخروج؟', 'Sign out?'), body: copy.pick('ستحتاج رقمك وكلمة المرور للدخول مجدداً.', 'You will need your phone and password to sign in again.'), confirm: copy.pick('خروج', 'Sign out'), cancel: copy.pick('إلغاء', 'Cancel'), danger: true);
    if (yes) await session.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final name = '${asText(account?['firstName'])} ${asText(account?['lastName'])}'.trim();
    final stats = asMap(account?['stats']);
    final joined = asDate(account?['createdAt']);
    final details = [asText(account?['grade']), asText(account?['section']), asText(account?['governorate'])].where((s) => s.isNotEmpty).toList();
    return RefreshIndicator(
      color: B.green,
      onRefresh: load,
      child: ListView(padding: EdgeInsets.zero, children: [
        Stack(children: [
          Container(
            height: 150,
            decoration: const BoxDecoration(color: B.purple, borderRadius: BorderRadius.vertical(bottom: Radius.circular(36))),
            child: Stack(children: [
              Positioned(top: -30, left: -20, child: Container(width: 140, height: 140, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), shape: BoxShape.circle))),
              Positioned(bottom: -40, right: 30, child: Container(width: 110, height: 110, decoration: BoxDecoration(color: B.purpleLip.withValues(alpha: 0.4), shape: BoxShape.circle))),
            ]),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(B.gutter, 12, B.gutter, 0),
              child: Row(children: [
                Expanded(child: Text(copy.pick('حسابي', 'My account'), style: T.h1.copyWith(color: Colors.white))),
                RoundIcon(icon: Icons.edit_rounded, tooltip: copy.pick('تعديل البيانات', 'Edit details'), onTap: account == null ? null : edit, size: 42),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 92),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: B.lift),
                child: Avatar(name: name.isEmpty ? copy.brand : name, url: mediaUrl(account?['photoUrl']), size: 100),
              ),
            ),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 10, B.gutter, 32),
          child: loading
              ? const Shimmer(child: Column(children: [Bone(height: 26, width: 180), SizedBox(height: 18), Bone(height: 90, radius: B.r3), SizedBox(height: 14), Bone(height: 240, radius: B.r3)]))
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (error.isNotEmpty) ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again')),
                  Text(name.isEmpty ? copy.student : name, textAlign: TextAlign.center, style: T.display.copyWith(fontSize: 26)),
                  const SizedBox(height: 4),
                  Text(asText(account?['phone']), textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: T.small),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [for (final d in details) Tag(d, tone: Tone.of(d))]),
                  ],
                  if (joined != null) ...[const SizedBox(height: 8), Text(copy.pick('عضو منذ ${month(joined, true)} ${joined.year}', 'Member since ${month(joined, false)} ${joined.year}'), textAlign: TextAlign.center, style: T.tiny)],
                  const SizedBox(height: 18),
                  Row(children: [
                    _StatTile(icon: Icons.bolt_rounded, tone: Tone.yellow, value: asInt(stats['xp']), label: 'XP', onTap: () => Navigator.push(context, bRoute(ProgressPage(session: session)))),
                    const SizedBox(width: 10),
                    _StatTile(icon: Icons.local_fire_department_rounded, tone: Tone.coral, value: asInt(stats['streak']), label: copy.pick('أيام', 'Days'), onTap: () => Navigator.push(context, bRoute(ProgressPage(session: session)))),
                    const SizedBox(width: 10),
                    _StatTile(icon: Icons.play_lesson_rounded, tone: Tone.green, value: asInt(stats['courses']), label: copy.pick('دورات', 'Courses'), onTap: () => Navigator.push(context, bRoute(LibraryPage(session: session)))),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    _StatTile(icon: Icons.favorite_rounded, tone: Tone.purple, value: asInt(stats['following']), label: copy.pick('أتابع', 'Following'), onTap: () => Navigator.push(context, bRoute(TeachersPage(session: session, following: true)))),
                    const SizedBox(width: 10),
                    _StatTile(icon: Icons.bookmark_rounded, tone: Tone.sky, value: asInt(stats['saved']), label: copy.pick('محفوظة', 'Saved'), onTap: () => Navigator.push(context, bRoute(SavedPage(session: session)))),
                  ]),
                  const SizedBox(height: 20),
                  _Group(title: copy.pick('تعلّمي', 'My learning'), children: [
                    _Action(icon: Icons.insights_rounded, tone: Tone.green, label: copy.pick('تقدّمي والأوسمة', 'Progress and badges'), onTap: () => Navigator.push(context, bRoute(ProgressPage(session: session)))),
                    _Action(icon: Icons.leaderboard_rounded, tone: Tone.yellow, label: copy.pick('لوحة الصدارة', 'Leaderboard'), onTap: () => Navigator.push(context, bRoute(ProgressPage(session: session, board: true)))),
                    _Action(icon: Icons.inventory_2_rounded, tone: Tone.sky, label: copy.pick('ما فعّلته', 'What I unlocked'), onTap: () => Navigator.push(context, bRoute(LibraryPage(session: session)))),
                    _Action(icon: Icons.quiz_rounded, tone: Tone.purple, label: copy.pick('اختباراتي', 'My exams'), onTap: () => Navigator.push(context, bRoute(ExamsPage(session: session)))),
                    _Action(icon: Icons.tag_rounded, tone: Tone.coral, label: copy.pick('فتح اختبار', 'Open an exam'), onTap: () => Navigator.push(context, bRoute(ExamEntry(session: session)))),
                  ]),
                  const SizedBox(height: 16),
                  _Group(title: copy.pick('الحساب', 'Account'), children: [
                    _Action(icon: Icons.badge_rounded, tone: Tone.sky, label: copy.pick('تعديل البيانات', 'Edit details'), onTap: account == null ? null : edit),
                    _Action(icon: Icons.password_rounded, tone: Tone.purple, label: copy.pick('تغيير كلمة المرور', 'Change password'), onTap: changePassword),
                    _Action(icon: Icons.translate_rounded, tone: Tone.green, label: copy.pick('English', 'العربية'), onTap: session.toggleLanguage),
                    _Action(
                      icon: Icons.privacy_tip_rounded,
                      tone: Tone.navy,
                      label: copy.privacy,
                      onTap: privacy.isEmpty ? null : () => launchUrl(Uri.parse(privacy.startsWith('http') ? privacy : '${Session.base}$privacy')),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  BButton(label: copy.pick('تسجيل الخروج', 'Sign out'), icon: Icons.logout_rounded, variant: BVariant.white, onPressed: confirmSignOut),
                  const SizedBox(height: 16),
                  Center(child: Row(mainAxisSize: MainAxisSize.min, children: [const Mark(size: 22), const SizedBox(width: 6), Text(copy.brand, style: T.tiny)])),
                ]),
        ),
      ]),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.tone, required this.value, required this.label, required this.onTap});
  final IconData icon;
  final Tone tone;
  final int value;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: BCard(
        onTap: onTap,
        label: label,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: tone.text, size: 21)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [CountUp(value: value, style: T.h2), Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny)])),
        ]),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.only(bottom: 8, right: 4, left: 4), child: Text(title, style: T.small.copyWith(fontWeight: FontWeight.w700))),
      BCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: B.lineSoft, indent: 64),
            children[i],
          ],
        ]),
      ),
    ]);
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.tone, required this.label, required this.onTap});
  final IconData icon;
  final Tone tone;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Press(
      onTap: onTap,
      label: label,
      scale: 0.98,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: onTap == null ? B.lineSoft : tone.soft, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: onTap == null ? B.faint : tone.text, size: 21)),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: T.label.copyWith(color: onTap == null ? B.faint : B.ink))),
          Icon(Icons.chevron_right_rounded, color: onTap == null ? B.line : B.faint),
        ]),
      ),
    );
  }
}

class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.session, required this.account});
  final Session session;
  final Map<String, dynamic> account;
  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final first = TextEditingController(text: asText(widget.account['firstName']));
  late final last = TextEditingController(text: asText(widget.account['lastName']));
  late String gender = asText(widget.account['gender']).isEmpty ? 'Unspecified' : asText(widget.account['gender']);
  late String? gradeId = asText(widget.account['gradeId']).isEmpty ? null : asText(widget.account['gradeId']);
  late String? sectionId = asText(widget.account['sectionId']).isEmpty ? null : asText(widget.account['sectionId']);
  late String? governorateId = asText(widget.account['governorateId']).isEmpty ? null : asText(widget.account['governorateId']);
  List<Map<String, dynamic>> grades = [];
  List<Map<String, dynamic>> sections = [];
  List<Map<String, dynamic>> governorates = [];
  var busy = false;
  var error = '';

  @override
  void initState() {
    super.initState();
    Future.wait([
      guard(widget.session.api.get('/api/student/grades')),
      guard(widget.session.api.get('/api/student/sections')),
      guard(widget.session.api.get('/api/student/governorates')),
    ]).then((values) {
      if (!mounted) return;
      setState(() {
        grades = values[0] is List ? asMaps(values[0]) : [];
        sections = values[1] is List ? asMaps(values[1]) : [];
        governorates = values[2] is List ? asMaps(values[2]) : [];
      });
    });
  }

  @override
  void dispose() {
    first.dispose();
    last.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() { busy = true; error = ''; });
    try {
      final result = asMap(await widget.session.api.put('/api/student/account', {
        'firstName': first.text.trim(),
        'lastName': last.text.trim(),
        'gender': gender,
        'gradeId': gradeId,
        'sectionId': sectionId,
        'governorateId': governorateId,
      }));
      if (mounted) Navigator.pop(context, result);
    } catch (reason) {
      if (mounted) setState(() => error = failText(reason, widget.session));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    List<PickOption> options(List<Map<String, dynamic>> rows) => [PickOption(null, copy.pick('بدون', 'None')), for (final row in rows) PickOption(asText(row['id']), asText(row['name']))];
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetTitle(copy.pick('تعديل البيانات', 'Edit details')),
        Flexible(
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), children: [
            Row(children: [
              Expanded(child: BField(label: copy.pick('الاسم', 'First name'), controller: first)),
              const SizedBox(width: 12),
              Expanded(child: BField(label: copy.pick('اللقب', 'Last name'), controller: last)),
            ]),
            const SizedBox(height: 16),
            Text(copy.pick('الجنس', 'Gender'), style: T.label),
            const SizedBox(height: 8),
            Segments(
              labels: [copy.pick('غير محدد', 'Unspecified'), copy.pick('ذكر', 'Male'), copy.pick('أنثى', 'Female')],
              index: const ['Unspecified', 'Male', 'Female'].indexOf(gender).clamp(0, 2),
              onSelect: (i) => setState(() => gender = const ['Unspecified', 'Male', 'Female'][i]),
            ),
            const SizedBox(height: 16),
            PickField(label: copy.pick('المرحلة', 'Grade'), value: gradeId, icon: Icons.school_rounded, options: options(grades), onChanged: (v) => setState(() => gradeId = v)),
            const SizedBox(height: 16),
            PickField(label: copy.pick('القسم', 'Section'), value: sectionId, icon: Icons.account_tree_rounded, options: options(sections), onChanged: (v) => setState(() => sectionId = v)),
            const SizedBox(height: 16),
            PickField(label: copy.pick('المحافظة', 'Governorate'), value: governorateId, icon: Icons.location_on_rounded, options: options(governorates), onChanged: (v) => setState(() => governorateId = v)),
            if (error.isNotEmpty) ...[const SizedBox(height: 12), Text(error, style: T.small.copyWith(color: B.coralText))],
            const SizedBox(height: 20),
            BButton(label: copy.save, icon: Icons.check_rounded, busy: busy, onPressed: save),
          ]),
        ),
      ]),
    );
  }
}

class _PasswordSheet extends StatefulWidget {
  const _PasswordSheet({required this.session});
  final Session session;
  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  final current = TextEditingController();
  final next = TextEditingController();
  var busy = false;
  var error = '';

  @override
  void dispose() {
    current.dispose();
    next.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final copy = widget.session.copy;
    if (!passwordShape(next.text)) {
      setState(() => error = studentMessage('password_short', '', copy.arabic));
      return;
    }
    setState(() { busy = true; error = ''; });
    try {
      await widget.session.api.post('/api/student/account/password', {'current': current.text, 'next': next.text});
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (reason) {
      if (mounted) setState(() => error = studentMessage(reason.code, reason.message, copy.arabic));
    } catch (reason) {
      if (mounted) setState(() => error = failText(reason, widget.session));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetTitle(copy.pick('تغيير كلمة المرور', 'Change password'), hint: copy.pick('سيبقى هذا الجهاز مسجّلاً، وتخرج الأجهزة الأخرى.', 'This device stays signed in. Other devices sign out.')),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(children: [
          BField(label: copy.pick('كلمة المرور الحالية', 'Current password'), controller: current, icon: Icons.lock_rounded, secret: true, autofill: const [AutofillHints.password]),
          const SizedBox(height: 16),
          BField(label: copy.pick('كلمة المرور الجديدة', 'New password'), controller: next, icon: Icons.lock_reset_rounded, secret: true, error: error, autofill: const [AutofillHints.newPassword]),
          const SizedBox(height: 20),
          BButton(label: copy.save, icon: Icons.check_rounded, busy: busy, onPressed: save),
        ]),
      ),
    ]);
  }
}

/* ------------------------------------------------------------------ */
/* Library and saved                                                   */
/* ------------------------------------------------------------------ */

/// Everything this student unlocked with a code, newest first.
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key, required this.session});
  final Session session;
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  var tab = 0;
  List<Map<String, dynamic>> items = [];
  Map<String, dynamic> counts = const {};
  String error = '';
  var loading = true;
  static const _types = ['', 'Course', 'Summary', 'Exam', 'VirtualClassroom'];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final value = asMap(await widget.session.api.get('/api/student/unlocked?pageSize=50${_types[tab].isEmpty ? '' : '&type=${_types[tab]}'}'));
      if (mounted) setState(() { items = asMaps(value['items']); counts = asMap(value['counts']); error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, widget.session); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final labels = [copy.pick('الكل', 'All'), copy.pick('دورات', 'Courses'), copy.pick('ملخصات', 'Summaries'), copy.pick('اختبارات', 'Exams'), copy.pick('صفوف', 'Classes')];
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: copy.pick('ما فعّلته', 'What I unlocked')),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: B.gutter),
            itemCount: labels.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final n = i == 0 ? counts.values.fold<int>(0, (s, v) => s + asInt(v)) : asInt(counts[_types[i]]);
              return Press(
                onTap: () { setState(() => tab = i); load(); },
                label: labels[i],
                child: AnimatedContainer(
                  duration: B.motion(context, B.fast),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: tab == i ? B.navy : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: tab == i ? B.navy : B.line, width: 1.5)),
                  child: Text('${labels[i]} $n', style: T.label.copyWith(fontSize: 13, color: tab == i ? Colors.white : B.ink2)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 160, radius: B.r3)))
              : error.isNotEmpty
                  ? ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : items.isEmpty
                      ? EmptyView(scene: Scene.ticket, title: copy.pick('لم تفعّل شيئاً هنا بعد', 'Nothing unlocked here yet'))
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, i) => _Unlocked(row: items[i], session: widget.session),
                        ),
        ),
      ]),
    );
  }
}

class _Unlocked extends StatelessWidget {
  const _Unlocked({required this.row, required this.session});
  final Map<String, dynamic> row;
  final Session session;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final type = asText(row['type']);
    final (icon, tone, kind) = switch (type) {
      'Course' => (Icons.play_lesson_rounded, Tone.green, copy.pick('دورة', 'Course')),
      'Summary' => (Icons.description_rounded, Tone.yellow, copy.pick('ملخص', 'Summary')),
      'Exam' => (Icons.quiz_rounded, Tone.purple, copy.pick('اختبار', 'Exam')),
      _ => (Icons.videocam_rounded, Tone.coral, copy.pick('صف مباشر', 'Live class')),
    };
    final when = asDate(row['unlockedAt']);
    final lessons = asInt(row['lessons']);
    final done = asInt(row['done']);
    final cover = mediaUrl(row['coverUrl']);
    return BCard(
      label: asText(row['title']),
      onTap: type == 'VirtualClassroom' ? null : () => openTarget(context, session, type, asText(row['targetId'])),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 64,
            height: 64,
            child: type == 'Course' ? NetPic(url: cover, seed: asText(row['title'])) : Container(color: tone.soft, child: Icon(icon, color: tone.text, size: 30)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Tag(kind, tone: tone), const SizedBox(width: 6), if (asText(row['code']).isNotEmpty) Text(asText(row['code']), textDirection: TextDirection.ltr, style: T.tiny)]),
            const SizedBox(height: 6),
            Text(asText(row['title']), maxLines: 2, overflow: TextOverflow.ellipsis, style: T.h3),
            if (type == 'Course' && lessons > 0) ...[
              const SizedBox(height: 8),
              Row(children: [Expanded(child: ProgressLine(value: done / lessons, height: 7)), const SizedBox(width: 8), Text('$done/$lessons', style: T.tiny)]),
            ] else if (when != null)
              Text(copy.pick('فُعّل ${shortDate(when, true)}', 'Unlocked ${shortDate(when, false)}'), style: T.tiny),
          ]),
        ),
      ]),
    );
  }
}

class SavedPage extends StatefulWidget {
  const SavedPage({super.key, required this.session});
  final Session session;
  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  var liked = false;
  List<Map<String, dynamic>> rows = [];
  String error = '';
  var loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final value = asMap(await widget.session.api.get('/api/student/saved?pageSize=50${liked ? '&kind=liked' : ''}'));
      if (mounted) setState(() { rows = asMaps(value['items']); error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, widget.session); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: copy.pick('المحفوظات', 'Saved')),
        Padding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 0, B.gutter, 12),
          child: Segments(labels: [copy.pick('المحفوظة', 'Saved'), copy.pick('أعجبتني', 'Liked')], index: liked ? 1 : 0, onSelect: (i) { setState(() => liked = i == 1); load(); }),
        ),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 260, radius: B.r3)))
              : error.isNotEmpty
                  ? ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : rows.isEmpty
                      ? EmptyView(scene: Scene.books, title: liked ? copy.pick('لم تعجبك دورة بعد', 'No liked courses yet') : copy.pick('لا دورات محفوظة', 'No saved courses'))
                      : RefreshIndicator(
                          color: B.green,
                          onRefresh: load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 24),
                            itemCount: rows.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 14),
                            itemBuilder: (context, i) => CourseCard(row: rows[i], session: widget.session),
                          ),
                        ),
        ),
      ]),
    );
  }
}
