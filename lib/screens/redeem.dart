import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import '../student_rules.dart';

/// Asks for a 16-digit code and redeems it. Returns the server's result, or null.
Future<Map<String, dynamic>?> askRedeem(BuildContext context, Session session) {
  return showBSheet<Map<String, dynamic>>(context, (context) => _RedeemSheet(session: session));
}

class _RedeemSheet extends StatefulWidget {
  const _RedeemSheet({required this.session});
  final Session session;
  @override
  State<_RedeemSheet> createState() => _RedeemSheetState();
}

class _RedeemSheetState extends State<_RedeemSheet> {
  final code = TextEditingController();
  var error = '';
  var busy = false;
  Map<String, dynamic>? done;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final copy = widget.session.copy;
    final digits = digitsOf(code.text);
    if (!activationCodeShape(digits)) {
      setState(() => error = copy.pick('الكود 16 رقماً.', 'The code is 16 digits.'));
      return;
    }
    setState(() { busy = true; error = ''; });
    try {
      final result = asMap(await widget.session.api.post('/api/student/codes/redeem', {'code': digits}));
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => done = result);
    } on ApiException catch (reason) {
      if (mounted) setState(() => error = studentMessage(reason.code, reason.message, copy.arabic));
    } catch (_) {
      if (mounted) setState(() => error = copy.pick('تعذّر الاتصال. تحقّق من الإنترنت.', 'Could not connect. Check your internet.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _kind(String type) {
    final copy = widget.session.copy;
    return switch (type) {
      'Course' => copy.pick('دورة', 'Course'),
      'Summary' => copy.pick('ملخص', 'Summary'),
      'Exam' => copy.pick('اختبار', 'Exam'),
      _ => copy.pick('صف مباشر', 'Live classroom'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final result = done;
    if (result != null) {
      final type = asText(result['targetType']);
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 18),
          const Sprout(size: 150, mood: Mood.cheer),
          const SizedBox(height: 8),
          Text(copy.pick('تم التفعيل!', 'Unlocked!'), style: T.display.copyWith(color: B.greenText)),
          const SizedBox(height: 6),
          Text(copy.pick('فُتح لك: ${_kind(type)}', 'You unlocked: ${_kind(type)}'), style: T.body, textAlign: TextAlign.center),
          const SizedBox(height: 22),
          BButton(label: type == 'VirtualClassroom' ? copy.pick('تم', 'Done') : copy.pick('افتح الآن', 'Open it now'), icon: Icons.arrow_forward_rounded, onPressed: () => Navigator.pop(context, result)),
        ]),
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetTitle(copy.redeem, hint: copy.pick('16 رقماً لكورس أو ملخص أو اختبار أو صف.', '16 digits for a course, summary, exam, or classroom.')),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: B.yellowSoft, borderRadius: BorderRadius.circular(B.r3), border: Border.all(color: B.yellow, width: 2)),
            child: Row(children: [
              const SceneArt(Scene.ticket, size: 70),
              const SizedBox(width: 12),
              Expanded(child: Text(copy.pick('تجد الكود على البطاقة التي استلمتها من معلّمك أو معهدك.', 'The code is on the card your teacher or institute gave you.'), style: T.small.copyWith(color: B.yellowText, fontSize: 13.5))),
            ]),
          ),
          const SizedBox(height: 18),
          BField(
            label: copy.code,
            controller: code,
            icon: Icons.confirmation_number_rounded,
            keyboard: TextInputType.number,
            hint: '0000 0000 0000 0000',
            ltr: true,
            autofocus: true,
            maxLength: 19,
            error: error,
            action: TextInputAction.done,
            onSubmitted: (_) => submit(),
            onChanged: (value) {
              final digits = digitsOf(value);
              final grouped = [for (var i = 0; i < digits.length; i += 4) digits.substring(i, i + 4 > digits.length ? digits.length : i + 4)].join(' ');
              if (grouped != value) {
                code.value = TextEditingValue(text: grouped, selection: TextSelection.collapsed(offset: grouped.length));
              }
              setState(() {});
            },
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: ProgressLine(value: digitsOf(code.text).length / 16, tone: digitsOf(code.text).length == 16 ? Tone.green : Tone.sky, height: 6)),
            const SizedBox(width: 10),
            Text('${digitsOf(code.text).length}/16', style: T.tiny),
          ]),
          const SizedBox(height: 18),
          BButton(label: copy.pick('تفعيل', 'Redeem'), icon: Icons.lock_open_rounded, busy: busy, onPressed: submit),
        ]),
      ),
    ]);
  }
}
