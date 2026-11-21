import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';

/* ------------------------------------------------------------------ */
/* My exams                                                            */
/* ------------------------------------------------------------------ */

class ExamsPage extends StatefulWidget {
  const ExamsPage({super.key, required this.session});
  final Session session;
  @override
  State<ExamsPage> createState() => _ExamsPageState();
}

class _ExamsPageState extends State<ExamsPage> {
  var tab = 0;
  List<Map<String, dynamic>> all = [];
  String error = '';
  var loading = true;

  static const _groups = [
    {'open'},
    {'done', 'pending'},
    {'locked', 'closed'},
  ];

  List<Map<String, dynamic>> get rows => [for (final row in all) if (_groups[tab].contains(asText(row['state']))) row];
  int count(int i) => all.where((row) => _groups[i].contains(asText(row['state']))).length;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final value = asMap(await widget.session.api.get('/api/student/exams?pageSize=50'));
      if (mounted) setState(() { all = asMaps(value['items']); error = ''; loading = false; });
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
        BHeader(onBack: () => Navigator.pop(context), title: copy.pick('اختباراتي', 'My exams')),
        Padding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 0, B.gutter, 12),
          child: Segments(
            labels: [copy.pick('متاحة', 'Open'), copy.pick('مسلّمة', 'Submitted'), copy.pick('مقفلة ومنتهية', 'Locked')],
            counts: [count(0), count(1), count(2)],
            index: tab,
            onSelect: (i) => setState(() => tab = i),
          ),
        ),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Column(children: [Bone(height: 96, radius: B.r3), SizedBox(height: 10), Bone(height: 96, radius: B.r3)])))
              : error.isNotEmpty
                  ? ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : rows.isEmpty
                      ? EmptyView(scene: Scene.trophy, title: copy.pick('لا توجد اختبارات هنا', 'No exams here'), hint: copy.pick('الاختبارات تظهر عند تفعيل دورتها أو كودها.', 'Exams appear once their course or code is unlocked.'))
                      : RefreshIndicator(
                          color: B.green,
                          onRefresh: load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 24),
                            itemCount: rows.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (context, i) => ExamTile(row: rows[i], session: widget.session, onReturn: load),
                          ),
                        ),
        ),
      ]),
    );
  }
}

/// An exam in a list, with its state from the server.
class ExamTile extends StatelessWidget {
  const ExamTile({super.key, required this.row, required this.session, this.onReturn});
  final Map<String, dynamic> row;
  final Session session;
  final VoidCallback? onReturn;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final state = asText(row['state']);
    final end = asDate(row['endDate']);
    final (label, tone, icon) = switch (state) {
      'open' => (copy.pick('متاح', 'Open'), Tone.green, Icons.play_arrow_rounded),
      'done' => (copy.pick('مصحّح', 'Graded'), Tone.sky, Icons.verified_rounded),
      'pending' => (copy.pick('بانتظار التصحيح', 'Awaiting grading'), Tone.yellow, Icons.hourglass_top_rounded),
      'closed' => (copy.pick('منتهٍ', 'Closed'), Tone.navy, Icons.event_busy_rounded),
      _ => (copy.pick('مقفل', 'Locked'), Tone.navy, Icons.lock_rounded),
    };
    final score = row['score'];
    return BCard(
      label: asText(row['title']),
      onTap: () async {
        if (state == 'done' || state == 'pending') {
          await Navigator.push(context, bRoute(ExamReviewPage(session: session, id: asText(row['id']))));
        } else {
          await Navigator.push(context, bRoute(ExamPage(session: session, id: asText(row['id']))));
        }
        onReturn?.call();
      },
      child: Row(children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: tone.text, size: 26)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(asText(row['title']), maxLines: 2, overflow: TextOverflow.ellipsis, style: T.h3),
            const SizedBox(height: 4),
            Text(
              [
                if (asText(row['courseTitle']).isNotEmpty) asText(row['courseTitle']),
                copy.pick('${asInt(row['questions'])} سؤال', '${asInt(row['questions'])} questions'),
                if (end != null) copy.pick('حتى ${shortDate(end, true)}', 'Until ${shortDate(end, false)}'),
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.small,
            ),
            const SizedBox(height: 8),
            Row(children: [
              Tag(label, tone: tone),
              const SizedBox(width: 6),
              if (score != null) Tag('${asInt(score)} / ${asInt(row['mark'])}', tone: Tone.purple, icon: Icons.star_rounded),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Taking an exam                                                      */
/* ------------------------------------------------------------------ */

class ExamPage extends StatefulWidget {
  const ExamPage({super.key, required this.session, required this.id});
  final Session session;
  final String id;
  @override
  State<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> {
  Map<String, dynamic>? paper;
  final answers = <String, String>{};
  final open = <String, TextEditingController>{};
  String error = '';
  String result = '';
  var loading = true;
  var submitting = false;
  var locked = false;
  var started = false;
  var current = 0;
  int? awarded;
  final waiting = <String>{};

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final c in open.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> load() async {
    try {
      final value = asMap(await session.api.get('/api/student/exams/${widget.id}'));
      var saved = '';
      var closed = false;
      final pending = <String>{};
      final prior = <String, String>{};
      try {
        final stored = asMap(await session.api.get('/api/student/exams/${widget.id}/result'));
        saved = asText(stored['totalMark']);
        closed = true;
        for (final answer in asMaps(stored['answers'])) {
          final id = asText(answer['questionId']);
          prior[id] = asText(answer['response']);
          if (answer['corrected'] != true) pending.add(id);
        }
      } on ApiException catch (reason) {
        if (reason.status != 404) rethrow;
      }
      if (!mounted) return;
      setState(() {
        paper = value;
        result = saved;
        locked = closed;
        waiting
          ..clear()
          ..addAll(pending);
        answers.addAll(prior);
        error = '';
        loading = false;
      });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, session); loading = false; });
    }
  }

  Future<void> submit() async {
    final copy = session.copy;
    final questions = asMaps(paper?['questions']);
    final missing = questions.where((q) => (answers[asText(q['id'])] ?? '').trim().isEmpty).length;
    final yes = await confirmSheet(
      context,
      title: copy.pick('تسليم الاختبار؟', 'Submit the exam?'),
      body: missing > 0
          ? copy.pick('لم تجب عن $missing سؤال. بعد التسليم لا تُعدَّل الإجابات.', '$missing questions are unanswered. Answers cannot change after submitting.')
          : copy.pick('بعد التسليم لا تُعدَّل الإجابات.', 'Answers cannot change after submitting.'),
      confirm: copy.pick('تسليم', 'Submit'),
      cancel: copy.pick('مراجعة الإجابات', 'Keep reviewing'),
    );
    if (!yes || !mounted) return;
    setState(() { submitting = true; error = ''; });
    try {
      final response = asMap(await session.api.post('/api/student/exams/${widget.id}/attempts', {
        'answers': [for (final question in questions) {'questionId': question['id'], 'response': answers[asText(question['id'])] ?? ''}],
      }));
      if (!mounted) return;
      awarded = asInt(response['xp']);
      await load();
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      if ((awarded ?? 0) > 0) celebrateXp(context, awarded!, caption: copy.pick('سلّمت الاختبار', 'Exam submitted'));
    } catch (reason) {
      if (mounted) toast(context, failText(reason, session), tone: ToastTone.bad);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final questions = asMaps(paper?['questions']);
    final title = asText(paper?['title']).isEmpty ? copy.pick('الاختبار', 'Exam') : asText(paper?['title']);
    if (paper == null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(children: [
          BHeader(onBack: () => Navigator.pop(context), title: copy.pick('الاختبار', 'Exam')),
          Expanded(child: loading ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 240, radius: B.r4))) : ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))),
        ]),
      );
    }
    if (locked) return _Done(session: session, id: widget.id, title: title, paper: paper!, result: result, pending: waiting.length, awarded: awarded);
    if (!started || questions.isEmpty) return _Intro(session: session, paper: paper!, title: title, onStart: questions.isEmpty ? null : () => setState(() => started = true));

    final question = questions[current];
    final id = asText(question['id']);
    final answered = questions.where((q) => (answers[asText(q['id'])] ?? '').trim().isNotEmpty).length;
    final last = current == questions.length - 1;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, B.gutter, 6),
            child: Row(children: [
              RoundIcon(icon: Icons.close_rounded, tooltip: copy.pick('إغلاق', 'Close'), onTap: () => Navigator.pop(context), size: 42),
              const SizedBox(width: 12),
              Expanded(child: ProgressLine(value: (current + 1) / questions.length, height: 14)),
              const SizedBox(width: 12),
              Text('${current + 1}/${questions.length}', style: T.label.copyWith(color: B.greenText)),
            ]),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: B.gutter, vertical: 6),
            itemCount: questions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final done = (answers[asText(questions[i]['id'])] ?? '').trim().isNotEmpty;
              return Press(
                onTap: () => setState(() => current = i),
                label: '${i + 1}',
                child: AnimatedContainer(
                  duration: B.motion(context, B.fast),
                  width: 32,
                  decoration: BoxDecoration(
                    color: i == current ? B.sky : (done ? B.greenSoft : B.lineSoft),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: i == current ? B.skyLip : (done ? B.green : Colors.transparent), width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text('${i + 1}', style: T.tiny.copyWith(color: i == current ? Colors.white : (done ? B.greenText : B.muted))),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: B.motion(context, B.normal),
            transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: SlideTransition(position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(animation), child: child)),
            child: ListView(
              key: ValueKey(current),
              padding: const EdgeInsets.fromLTRB(B.gutter, 14, B.gutter, 24),
              children: [
                Row(children: [
                  Tag(_typeLabel(asText(question['type']), copy.arabic), tone: Tone.purple),
                  const SizedBox(width: 6),
                  Tag(copy.pick('${asText(question['mark'])} درجة', '${asText(question['mark'])} marks'), tone: Tone.yellow, icon: Icons.star_rounded),
                ]),
                const SizedBox(height: 14),
                Text(asText(question['text']), style: T.h1.copyWith(fontSize: 22, height: 1.55)),
                const SizedBox(height: 22),
                ..._answerArea(question, id),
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
              if (current > 0) ...[
                SizedBox(width: 120, child: BButton(label: copy.pick('السابق', 'Back'), variant: BVariant.white, onPressed: () => setState(() => current -= 1))),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: last
                    ? BButton(label: copy.pick('تسليم ($answered/${questions.length})', 'Submit ($answered/${questions.length})'), icon: Icons.send_rounded, busy: submitting, onPressed: submit)
                    : BButton(label: copy.pick('التالي', 'Next'), icon: Icons.arrow_forward_rounded, variant: BVariant.sky, onPressed: () => setState(() => current += 1)),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  List<Widget> _answerArea(Map<String, dynamic> question, String id) {
    final copy = session.copy;
    final type = asText(question['type']);
    if (type == 'TrueFalse') {
      return [
        Row(children: [
          Expanded(child: _Choice(label: copy.pick('صح', 'True'), icon: Icons.check_rounded, selected: answers[id] == 'true', onTap: () => setState(() => answers[id] = 'true'))),
          const SizedBox(width: 12),
          Expanded(child: _Choice(label: copy.pick('خطأ', 'False'), icon: Icons.close_rounded, selected: answers[id] == 'false', onTap: () => setState(() => answers[id] = 'false'))),
        ]),
      ];
    }
    if (type == 'MultipleChoice') {
      final options = asMaps(question['options']);
      const letters = ['أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح'];
      return [
        for (var i = 0; i < options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _Choice(
              label: asText(options[i]['text']),
              letter: copy.arabic ? letters[i % letters.length] : String.fromCharCode(65 + i),
              selected: answers[id] == asText(options[i]['id']),
              onTap: () => setState(() => answers[id] = asText(options[i]['id'])),
            ),
          ),
      ];
    }
    final controller = open.putIfAbsent(id, () => TextEditingController(text: answers[id] ?? ''));
    return [
      BField(label: copy.pick('إجابتك', 'Your answer'), controller: controller, lines: 5, hint: copy.pick('اكتب إجابتك هنا…', 'Write your answer here…'), onChanged: (value) => setState(() => answers[id] = value)),
      const SizedBox(height: 10),
      Text(copy.pick('يصحّح المعلّم هذا السؤال بنفسه.', 'Your teacher grades this question.'), style: T.small),
    ];
  }
}

String _typeLabel(String type, bool arabic) => switch (type) {
      'TrueFalse' => arabic ? 'صح أو خطأ' : 'True or false',
      'MultipleChoice' => arabic ? 'اختيار من متعدد' : 'Multiple choice',
      _ => arabic ? 'سؤال مقالي' : 'Open answer',
    };

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.selected, required this.onTap, this.letter, this.icon});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final String? letter;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    return Press(
      onTap: onTap == null ? null : () { HapticFeedback.selectionClick(); onTap!(); },
      label: label,
      child: AnimatedContainer(
        duration: B.motion(context, B.fast),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? B.skySoft : Colors.white,
          borderRadius: BorderRadius.circular(B.r2),
          border: Border.all(color: selected ? B.sky : B.line, width: 2),
          boxShadow: [BoxShadow(color: selected ? B.sky : B.line, offset: const Offset(0, 4))],
        ),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: selected ? B.sky : B.lineSoft, borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: icon != null ? Icon(icon, color: selected ? Colors.white : B.muted, size: 20) : Text(letter ?? '', style: T.h3.copyWith(color: selected ? Colors.white : B.muted)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: T.label.copyWith(fontSize: 16, color: selected ? B.skyText : B.ink))),
        ]),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.session, required this.paper, required this.title, required this.onStart});
  final Session session;
  final Map<String, dynamic> paper;
  final String title;
  final VoidCallback? onStart;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final questions = asMaps(paper['questions']);
    final end = asDate(paper['endDate']);
    final types = <String, int>{};
    for (final q in questions) {
      types.update(asText(q['type']), (v) => v + 1, ifAbsent: () => 1);
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: copy.pick('الاختبار', 'Exam')),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(B.gutter, 8, B.gutter, 24), children: [
            const Center(child: SceneArt(Scene.trophy, size: 180)),
            const SizedBox(height: 10),
            Text(title, textAlign: TextAlign.center, style: T.display.copyWith(fontSize: 26)),
            const SizedBox(height: 20),
            BCard(
              child: Column(children: [
                _InfoRow(icon: Icons.help_rounded, tone: Tone.sky, label: copy.pick('عدد الأسئلة', 'Questions'), value: '${questions.length}'),
                _InfoRow(icon: Icons.star_rounded, tone: Tone.yellow, label: copy.pick('الدرجة الكلية', 'Total mark'), value: asText(paper['mark'])),
                if (end != null) _InfoRow(icon: Icons.timer_rounded, tone: Tone.coral, label: copy.pick('ينتهي', 'Ends'), value: '${shortDate(end, copy.arabic)} · ${clock(end, copy.arabic)}'),
                _InfoRow(icon: Icons.bolt_rounded, tone: Tone.green, label: copy.pick('عند التسليم', 'On submit'), value: '+20 XP', last: true),
              ]),
            ),
            if (types.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final entry in types.entries) Tag('${_typeLabel(entry.key, copy.arabic)} · ${entry.value}', tone: Tone.purple)]),
            ],
            const SizedBox(height: 14),
            Text(copy.pick('يمكنك التنقّل بين الأسئلة قبل التسليم. التسليم مرة واحدة فقط.', 'You can move between questions before submitting. You submit once.'), style: T.small, textAlign: TextAlign.center),
            if (questions.isEmpty) EmptyView(scene: Scene.search, title: copy.empty, compact: true),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 8, B.gutter, 12),
          child: SafeArea(top: false, child: BButton(label: copy.pick('ابدأ الاختبار', 'Start the exam'), icon: Icons.play_arrow_rounded, onPressed: onStart)),
        ),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.tone, required this.label, required this.value, this.last = false});
  final IconData icon;
  final Tone tone;
  final String label;
  final String value;
  final bool last;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: B.lineSoft))),
      child: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: tone.text, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: T.small.copyWith(fontSize: 14))),
        Text(value, style: T.h3),
      ]),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.session, required this.id, required this.title, required this.paper, required this.result, required this.pending, required this.awarded});
  final Session session;
  final String id;
  final String title;
  final Map<String, dynamic> paper;
  final String result;
  final int pending;
  final int? awarded;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final mark = asInt(paper['mark']);
    final score = int.tryParse(result) ?? 0;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: title),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(B.gutter, 8, B.gutter, 24), children: [
            const Center(child: Sprout(size: 170, mood: Mood.cheer)),
            const SizedBox(height: 8),
            Text(copy.pick('تم تسليم الاختبار', 'Exam submitted'), textAlign: TextAlign.center, style: T.display.copyWith(fontSize: 26)),
            const SizedBox(height: 20),
            BCard(
              child: Row(children: [
                ProgressRing(value: mark == 0 ? 0 : score / mark, size: 96, stroke: 10, tone: Tone.purple, child: Column(mainAxisSize: MainAxisSize.min, children: [CountUp(value: score, style: T.h1), Text('/ $mark', style: T.tiny)])),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(copy.pick('النتيجة', 'Result'), style: T.small),
                    Text(result.isEmpty ? '—' : '$result / $mark', style: T.h1),
                    if ((awarded ?? 0) > 0) ...[const SizedBox(height: 6), Tag('+$awarded XP', tone: Tone.yellow, icon: Icons.bolt_rounded)],
                  ]),
                ),
              ]),
            ),
            if (pending > 0) ...[
              const SizedBox(height: 12),
              BCard(
                color: B.yellowSoft,
                shadow: false,
                child: Row(children: [
                  const Icon(Icons.hourglass_top_rounded, color: B.yellowText),
                  const SizedBox(width: 10),
                  Expanded(child: Text(copy.pick('$pending سؤال بانتظار تصحيح الأستاذ. النتيجة تتحدّث بعد التصحيح.', '$pending answers are waiting for the teacher. The result updates after grading.'), style: T.label.copyWith(color: B.yellowText))),
                ]),
              ),
            ],
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 8, B.gutter, 12),
          child: SafeArea(
            top: false,
            child: BButton(label: copy.pick('مراجعة الإجابات', 'Review answers'), icon: Icons.fact_check_rounded, variant: BVariant.sky, onPressed: () => Navigator.pushReplacement(context, bRoute(ExamReviewPage(session: session, id: id)))),
          ),
        ),
      ]),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Review                                                              */
/* ------------------------------------------------------------------ */

class ExamReviewPage extends StatefulWidget {
  const ExamReviewPage({super.key, required this.session, required this.id});
  final Session session;
  final String id;
  @override
  State<ExamReviewPage> createState() => _ExamReviewPageState();
}

class _ExamReviewPageState extends State<ExamReviewPage> {
  Map<String, dynamic>? data;
  String error = '';
  var loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final value = asMap(await widget.session.api.get('/api/student/exams/${widget.id}/review'));
      if (mounted) setState(() { data = value; error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, widget.session); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final exam = asMap(data?['exam']);
    final items = asMaps(data?['items']);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: asText(exam['title']).isEmpty ? copy.pick('المراجعة', 'Review') : asText(exam['title'])),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 200, radius: B.r4)))
              : data == null
                  ? ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : ListView(padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 32), children: [
                      BCard(
                        child: Row(children: [
                          _Score(value: asInt(data!['right']), label: copy.pick('صحيحة', 'Right'), tone: Tone.green, icon: Icons.check_circle_rounded),
                          _Score(value: asInt(data!['wrong']), label: copy.pick('خاطئة', 'Wrong'), tone: Tone.coral, icon: Icons.cancel_rounded),
                          _Score(value: asInt(data!['pending']), label: copy.pick('بانتظار', 'Pending'), tone: Tone.yellow, icon: Icons.hourglass_top_rounded),
                          _Score(value: asInt(data!['totalMark']), label: '/ ${asInt(exam['mark'])}', tone: Tone.purple, icon: Icons.star_rounded),
                        ]),
                      ),
                      const SizedBox(height: 16),
                      for (final item in items) Padding(padding: const EdgeInsets.only(bottom: 12), child: _ReviewItem(item: item, session: widget.session)),
                    ]),
        ),
      ]),
    );
  }
}

class _Score extends StatelessWidget {
  const _Score({required this.value, required this.label, required this.tone, required this.icon});
  final int value;
  final String label;
  final Tone tone;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [Icon(icon, color: tone.solid), const SizedBox(height: 4), CountUp(value: value, style: T.h2), Text(label, style: T.tiny)]));
}

class _ReviewItem extends StatelessWidget {
  const _ReviewItem({required this.item, required this.session});
  final Map<String, dynamic> item;
  final Session session;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final correct = item['correct'];
    final pending = item['pending'] == true;
    final tone = pending ? Tone.yellow : (correct == true ? Tone.green : (correct == false ? Tone.coral : Tone.navy));
    final type = asText(item['type']);
    final response = asText(item['response']);
    return BCard(
      border: tone.solid.withValues(alpha: 0.5),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(width: 30, height: 30, decoration: BoxDecoration(color: tone.solid, borderRadius: BorderRadius.circular(9)), alignment: Alignment.center, child: Text('${asInt(item['number'])}', style: T.label.copyWith(color: tone.onSolid))),
          const SizedBox(width: 10),
          Expanded(child: Text(_typeLabel(type, copy.arabic), style: T.tiny)),
          Tag(pending ? copy.pick('بانتظار التصحيح', 'Awaiting grading') : '${item['awarded'] ?? '—'} / ${asInt(item['mark'])}', tone: tone),
        ]),
        const SizedBox(height: 10),
        Text(asText(item['text']), style: T.h3.copyWith(height: 1.5)),
        const SizedBox(height: 10),
        if (type == 'MultipleChoice')
          for (final option in asMaps(item['options']))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: option['isCorrect'] == true ? B.greenSoft : (option['chosen'] == true ? B.coralSoft : B.bg),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: option['isCorrect'] == true ? B.green : (option['chosen'] == true ? B.coral : B.lineSoft), width: 1.5),
                ),
                child: Row(children: [
                  Icon(option['isCorrect'] == true ? Icons.check_circle_rounded : (option['chosen'] == true ? Icons.cancel_rounded : Icons.circle_outlined), size: 18, color: option['isCorrect'] == true ? B.green : (option['chosen'] == true ? B.coral : B.faint)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(asText(option['text']), style: T.label)),
                  if (option['chosen'] == true) Text(copy.pick('إجابتك', 'Your answer'), style: T.tiny),
                ]),
              ),
            )
        else if (type == 'TrueFalse')
          Wrap(spacing: 8, runSpacing: 6, children: [
            Tag(copy.pick('إجابتك: ${response == 'true' ? 'صح' : response == 'false' ? 'خطأ' : '—'}', 'Your answer: ${response.isEmpty ? '—' : response}'), tone: correct == true ? Tone.green : Tone.coral),
            if (item['correctBool'] != null) Tag(copy.pick('الصحيح: ${item['correctBool'] == true ? 'صح' : 'خطأ'}', 'Correct: ${item['correctBool']}'), tone: Tone.green, icon: Icons.check_rounded),
          ])
        else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: B.bg, borderRadius: BorderRadius.circular(12)),
            child: Text(response.isEmpty ? '—' : response, style: T.body),
          ),
      ]),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Open an exam by id                                                  */
/* ------------------------------------------------------------------ */

class ExamEntry extends StatefulWidget {
  const ExamEntry({super.key, required this.session});
  final Session session;
  @override
  State<ExamEntry> createState() => _ExamEntryState();
}

class _ExamEntryState extends State<ExamEntry> {
  final id = TextEditingController();
  @override
  void dispose() {
    id.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: copy.pick('فتح اختبار', 'Open an exam')),
        Padding(
          padding: const EdgeInsets.all(B.gutter),
          child: Column(children: [
            const SceneArt(Scene.trophy, size: 150),
            const SizedBox(height: 16),
            BField(label: copy.pick('معرف الاختبار', 'Exam id'), controller: id, icon: Icons.tag_rounded, ltr: true),
            const SizedBox(height: 18),
            BButton(label: copy.pick('متابعة', 'Continue'), icon: Icons.arrow_forward_rounded, onPressed: () => Navigator.push(context, bRoute(ExamPage(session: widget.session, id: id.text.trim())))),
          ]),
        ),
      ]),
    );
  }
}
