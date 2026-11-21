import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';
import 'meeting.dart';

/// The class room before, during, and after a live session: waiting room with a countdown,
/// reactions, questions, polls, and the personal recap. Everything comes from /sessions/{id}/live.
class LiveRoomPage extends StatefulWidget {
  const LiveRoomPage({super.key, required this.session, required this.sessionId});
  final Session session;
  final String sessionId;
  @override
  State<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends State<LiveRoomPage> {
  Map<String, dynamic>? live;
  Map<String, dynamic>? recap;
  List<Map<String, dynamic>> questions = [];
  List<Map<String, dynamic>> polls = [];
  String error = '';
  var loading = true;
  var skew = Duration.zero;
  Timer? poll;
  Timer? tick;
  var beat = 0;
  var now = DateTime.now().toUtc();
  final ask = TextEditingController();
  var asking = false;

  Session get session => widget.session;
  String get base => '/api/student/sessions/${widget.sessionId}';
  String get phase => asText(live?['phase']);

  @override
  void initState() {
    super.initState();
    refresh();
    poll = Timer.periodic(const Duration(seconds: 5), (_) => refresh());
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => now = DateTime.now().toUtc().add(skew));
      beat += 1;
      if (beat % 15 == 0 && (phase == 'lobby' || phase == 'live')) heartbeat();
    });
  }

  @override
  void dispose() {
    poll?.cancel();
    tick?.cancel();
    ask.dispose();
    super.dispose();
  }

  Future<void> heartbeat() async {
    try {
      await session.api.post('$base/presence');
    } catch (_) {}
  }

  Future<void> refresh() async {
    try {
      final value = asMap(await session.api.get('$base/live'));
      final server = DateTime.tryParse(asText(value['serverNow']));
      if (server != null) skew = server.toUtc().difference(DateTime.now().toUtc());
      final next = asText(value['phase']);
      List<Map<String, dynamic>> q = questions;
      List<Map<String, dynamic>> p = polls;
      Map<String, dynamic>? r = recap;
      if (next == 'live' || next == 'ended') {
        q = asMaps(await session.api.get('$base/questions'));
        p = asMaps(await session.api.get('$base/polls'));
      }
      if (next == 'ended') r = asMap(await session.api.get('$base/summary'));
      if (!mounted) return;
      final firstBeat = live == null && (next == 'lobby' || next == 'live');
      setState(() { live = value; questions = q; polls = p; recap = r; error = ''; loading = false; });
      if (firstBeat) heartbeat();
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, session); loading = false; });
    }
  }

  Future<void> react(String kind) async {
    try {
      await session.api.post('$base/reactions', {'kind': kind});
    } catch (_) {
      // The server limits reactions to one per moment; a skipped tap is fine.
    }
  }

  Future<void> sendQuestion() async {
    final text = ask.text.trim();
    if (text.isEmpty || asking) return;
    setState(() => asking = true);
    try {
      await session.api.post('$base/questions', {'text': text});
      ask.clear();
      await refresh();
      if (mounted) toast(context, session.copy.pick('وصل سؤالك للمعلم', 'Your question reached the teacher'), tone: ToastTone.ok);
    } catch (reason) {
      if (mounted) toast(context, failText(reason, session), tone: ToastTone.bad);
    } finally {
      if (mounted) setState(() => asking = false);
    }
  }

  Future<void> voteQuestion(String id) async {
    try {
      await session.api.post('$base/questions/$id/vote');
      await refresh();
    } catch (reason) {
      if (mounted) toast(context, failText(reason, session), tone: ToastTone.bad);
    }
  }

  Future<void> votePoll(String id, int option) async {
    try {
      await session.api.post('$base/polls/$id/vote', {'option': option});
      await refresh();
    } catch (reason) {
      if (mounted) toast(context, failText(reason, session), tone: ToastTone.bad);
    }
  }

  void join() => Navigator.push(context, bRoute(MeetingPage(session: session, sessionId: widget.sessionId))).then((_) => refresh());

  String countdown(Duration d) {
    if (d.isNegative) return '00:00';
    final h = d.inHours;
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final info = asMap(live?['session']);
    final title = asText(info['title']).isEmpty ? asText(info['classroomTitle']) : asText(info['title']);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: title.isEmpty ? copy.meeting : title),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 220, radius: B.r3)))
              : live == null
                  ? ErrorView(message: error, onRetry: refresh, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : RefreshIndicator(onRefresh: refresh, child: ListView(padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 32), children: _body(copy, info))),
        ),
      ]),
    );
  }

  List<Widget> _body(dynamic copy, Map<String, dynamic> info) {
    final opensAt = DateTime.tryParse(asText(live?['opensAt']))?.toUtc();
    final startsAt = DateTime.tryParse(asText(info['startsAt']))?.toUtc();
    final present = asInt(live?['present']);
    final hostHere = live?['hostPresent'] == true;
    final reactions = [for (final item in (live?['reactions'] as List? ?? const [])) '$item'];
    final teacher = asText(info['teacherName']);
    return [
      if (teacher.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(copy.pick('مع $teacher', 'With $teacher'), style: T.small)),
      if (phase == 'cancelled')
        BCard(color: B.coralSoft, child: Row(children: [const Icon(Icons.event_busy_rounded, color: B.coralText), const SizedBox(width: 10), Expanded(child: Text(copy.pick('أُلغيت هذه الحصة.', 'This class was cancelled.'), style: T.label))]))
      else if (phase == 'upcoming')
        _Status(
          tone: Tone.sky,
          icon: Icons.schedule_rounded,
          title: copy.pick('الحصة لم تبدأ بعد', 'Class has not started'),
          big: opensAt == null ? '' : countdown(opensAt.difference(now)),
          hint: copy.pick('تفتح غرفة الانتظار قبل الموعد بعشر دقائق.', 'The waiting room opens ten minutes before the start.'),
        )
      else if (phase == 'lobby')
        _Status(
          tone: Tone.yellow,
          icon: Icons.hourglass_top_rounded,
          title: copy.pick('غرفة الانتظار', 'Waiting room'),
          big: startsAt == null ? '' : countdown(startsAt.difference(now)),
          hint: copy.pick('$present في الانتظار · ${hostHere ? 'المعلم حاضر' : 'المعلم لم يصل بعد'}', '$present waiting · ${hostHere ? 'Teacher is here' : 'Teacher not here yet'}'),
        )
      else if (phase == 'live')
        _Status(
          tone: Tone.green,
          icon: Icons.podcasts_rounded,
          title: copy.pick('الحصة مباشرة الآن', 'Class is live'),
          big: '',
          hint: hostHere ? copy.pick('المعلم داخل الغرفة.', 'The teacher is in the room.') : copy.pick('بانتظار المعلم.', 'Waiting for the teacher.'),
          action: BButton(label: copy.pick('ادخل الحصة', 'Join class'), icon: Icons.videocam_rounded, onPressed: join),
        ),
      if (phase == 'live') ...[
        const SectionTitle('تفاعل', top: 20),
        Wrap(spacing: 10, runSpacing: 10, children: [for (final kind in reactions) Press(onTap: () => react(kind), label: kind, child: BCard(padding: const EdgeInsets.all(12), radius: B.r2, child: Text(_emoji(kind), style: const TextStyle(fontSize: 24))))]),
      ],
      if (phase == 'live' || phase == 'ended') ...[
        SectionTitle(copy.pick('الأسئلة', 'Questions'), top: 22),
        if (phase == 'live')
          Row(children: [
            Expanded(child: BField(label: copy.pick('اسأل المعلم', 'Ask the teacher'), controller: ask, icon: Icons.help_outline_rounded, maxLength: 300, action: TextInputAction.send, onSubmitted: (_) => sendQuestion())),
            const SizedBox(width: 10),
            Padding(padding: const EdgeInsets.only(top: 28), child: BButton(label: copy.pick('أرسل', 'Send'), expand: false, small: true, busy: asking, onPressed: sendQuestion)),
          ]),
        const SizedBox(height: 10),
        if (questions.isEmpty) Text(copy.pick('لا توجد أسئلة بعد.', 'No questions yet.'), style: T.small),
        for (final q in questions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BCard(
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(asText(q['text']), style: T.label),
                    const SizedBox(height: 2),
                    Text('${asText(q['authorName'])}${q['answered'] == true ? ' · ${copy.pick('تمت الإجابة', 'Answered')}' : ''}', style: T.tiny),
                  ]),
                ),
                if (phase == 'live' && q['mine'] != true)
                  Press(onTap: () => voteQuestion(asText(q['id'])), label: copy.pick('أيضاً أريد معرفة ذلك', 'Me too'), child: Tag('${asInt(q['votes'])}', icon: Icons.thumb_up_alt_rounded, tone: q['voted'] == true ? Tone.green : Tone.sky, solid: q['voted'] == true))
                else
                  Tag('${asInt(q['votes'])}', icon: Icons.thumb_up_alt_rounded),
              ]),
            ),
          ),
      ],
      if (polls.isNotEmpty) ...[
        SectionTitle(copy.pick('استطلاعات', 'Polls'), top: 22),
        for (final p in polls)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(asText(p['question']), style: T.h3),
                const SizedBox(height: 10),
                for (final option in asMaps(p['options']))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _PollOption(
                      text: asText(option['text']),
                      votes: asInt(option['votes']),
                      total: asInt(p['total']),
                      mine: p['myOption'] != null && asInt(p['myOption']) == asInt(option['index']),
                      enabled: p['open'] == true && p['myOption'] == null,
                      onTap: () => votePoll(asText(p['id']), asInt(option['index'])),
                    ),
                  ),
              ]),
            ),
          ),
      ],
      if (phase == 'ended' && recap != null) ..._recap(copy),
    ];
  }

  List<Widget> _recap(dynamic copy) {
    final me = asMap(recap?['me']);
    return [
      SectionTitle(copy.pick('ملخصك من الحصة', 'Your recap'), top: 22),
      BCard(
        child: Row(children: [
          Expanded(child: _Stat(label: copy.pick('دقائق الحضور', 'Minutes'), value: '${asInt(me['minutes'])}')),
          Expanded(child: _Stat(label: copy.pick('الحضور', 'Attended'), value: me['attended'] == true ? copy.pick('نعم', 'Yes') : copy.pick('لا', 'No'))),
          if (asInt(me['xp']) > 0) Expanded(child: _Stat(label: 'XP', value: '+${asInt(me['xp'])}')),
        ]),
      ),
    ];
  }

  String _emoji(String kind) => switch (kind) { 'clap' => '👏', 'heart' => '❤️', 'idea' => '💡', 'laugh' => '😂', 'wow' => '😮', _ => '👍' };
}

class _Status extends StatelessWidget {
  const _Status({required this.tone, required this.icon, required this.title, required this.big, required this.hint, this.action});
  final Tone tone;
  final IconData icon;
  final String title;
  final String big;
  final String hint;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    return BCard(
      color: tone.soft,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [Icon(icon, color: tone.text), const SizedBox(width: 8), Expanded(child: Text(title, style: T.h3.copyWith(color: tone.text)))]),
        if (big.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Center(child: Text(big, style: T.number.copyWith(fontSize: 46, color: B.ink)))),
        Text(hint, style: T.small.copyWith(color: B.ink2)),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ]),
    );
  }
}

class _PollOption extends StatelessWidget {
  const _PollOption({required this.text, required this.votes, required this.total, required this.mine, required this.enabled, required this.onTap});
  final String text;
  final int votes;
  final int total;
  final bool mine;
  final bool enabled;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final share = total == 0 ? 0.0 : votes / total;
    return Press(
      onTap: enabled ? onTap : null,
      label: text,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: mine ? B.yellowSoft : Colors.white,
          borderRadius: BorderRadius.circular(B.r1),
          border: Border.all(color: B.ink, width: 1.5),
        ),
        child: Row(children: [
          Expanded(child: Text(text, style: T.label)),
          if (!enabled) Text('${(share * 100).round()}%', style: T.small),
        ]),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(children: [Text(value, style: T.number.copyWith(fontSize: 26)), const SizedBox(height: 4), Text(label, style: T.tiny)]);
}
