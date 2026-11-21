import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';
import 'redeem.dart';
import 'teacher.dart';

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key, required this.session, required this.id});
  final Session session;
  final String id;
  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  Map<String, dynamic>? data;
  String error = '';
  var loading = true;
  var size = 18.0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final value = asMap(await widget.session.api.get('/api/student/summaries/${widget.id}'));
      if (mounted) setState(() { data = value; error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, widget.session); loading = false; });
    }
  }

  Future<void> redeem() async {
    final result = await askRedeem(context, widget.session);
    if (!mounted || result == null) return;
    if (asText(result['targetType']) == 'Summary' && asText(result['targetId']) == widget.id) {
      await load();
    } else {
      toast(context, widget.session.copy.pick('تم التفعيل. تجده من الرئيسية.', 'Redeemed. Open it from home.'), tone: ToastTone.ok);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final title = asText(data?['title']);
    final body = asText(data?['body']);
    final teacherId = asText(data?['teacherId']);
    final words = body.isEmpty ? 0 : body.split(RegExp(r'\s+')).length;
    final minutes = (words / 180).ceil();
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(children: [
        BHeader(
          onBack: () => Navigator.pop(context),
          title: copy.pick('الملخص', 'Summary'),
          actions: body.isEmpty
              ? const []
              : [
                  RoundIcon(icon: Icons.text_decrease_rounded, tooltip: copy.pick('تصغير الخط', 'Smaller text'), onTap: size > 15 ? () => setState(() => size -= 1.5) : null, size: 40),
                  const SizedBox(width: 8),
                  RoundIcon(icon: Icons.text_increase_rounded, tooltip: copy.pick('تكبير الخط', 'Larger text'), onTap: size < 26 ? () => setState(() => size += 1.5) : null, size: 40),
                ],
        ),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Bone(height: 30, width: 240), SizedBox(height: 20), Bone(), SizedBox(height: 10), Bone(), SizedBox(height: 10), Bone(width: 200)])))
              : data == null
                  ? ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Row(children: [
                                Tag(copy.pick('ملخص', 'Summary'), tone: Tone.yellow, icon: Icons.description_rounded),
                                const SizedBox(width: 6),
                                if (minutes > 0) Tag(copy.pick('قراءة $minutes د', '$minutes min read'), tone: Tone.sky, icon: Icons.schedule_rounded),
                              ]),
                              const SizedBox(height: 14),
                              Text(title, style: T.display.copyWith(fontSize: 28)),
                              if (teacherId.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: BButton(
                                    small: true,
                                    expand: false,
                                    variant: BVariant.white,
                                    icon: Icons.person_rounded,
                                    label: copy.pick('ملف المعلّم', "Teacher's profile"),
                                    onPressed: () => Navigator.push(context, bRoute(TeacherPage(session: widget.session, id: teacherId))),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 22),
                              if (body.isEmpty)
                                BCard(
                                  color: B.purpleSoft,
                                  child: EmptyView(
                                    scene: Scene.lock,
                                    title: copy.pick('فعّل كود الملخص لقراءة النص.', 'Redeem a summary code to read it.'),
                                    compact: true,
                                    action: BButton(label: copy.redeem, icon: Icons.lock_open_rounded, variant: BVariant.yellow, expand: false, onPressed: redeem),
                                  ),
                                )
                              else
                                SelectableText(body, style: T.reading.copyWith(fontSize: size)),
                            ]),
                          ),
                        ),
                      ],
                    ),
        ),
      ]),
    );
  }
}
