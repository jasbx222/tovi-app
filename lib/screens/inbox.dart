import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';

class InboxPage extends StatefulWidget {
  const InboxPage({super.key, required this.session, required this.onUnread});
  final Session session;
  final ValueChanged<int> onUnread;
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  List<Map<String, dynamic>> items = [];
  var unread = 0;
  var onlyUnread = false;
  String error = '';
  var loading = true;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final page = asMap(await session.api.get('/api/student/inbox?pageSize=50${onlyUnread ? '&unread=true' : ''}'));
      if (!mounted) return;
      setState(() { items = asMaps(page['items']); unread = asInt(page['unread']); error = ''; loading = false; });
      widget.onUnread(unread);
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, session); loading = false; });
    }
  }

  Future<void> open(Map<String, dynamic> row) async {
    if (row['read'] != true) {
      try {
        final result = asMap(await session.api.post('/api/student/inbox/${asText(row['id'])}/read'));
        if (!mounted) return;
        setState(() { row['read'] = true; unread = asInt(result['unread']); });
        widget.onUnread(unread);
      } catch (_) {}
    }
    if (!mounted) return;
    await openTarget(context, session, asText(row['targetType']), asText(row['targetId']));
  }

  Future<void> readAll() async {
    try {
      await session.api.post('/api/student/inbox/read-all');
      if (!mounted) return;
      toast(context, session.copy.pick('عُلّمت كل الإشعارات كمقروءة', 'All marked as read'), tone: ToastTone.ok);
      await load();
    } catch (reason) {
      if (mounted) toast(context, failText(reason, session), tone: ToastTone.bad);
    }
  }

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
              padding: const EdgeInsets.fromLTRB(B.gutter, 16, B.gutter, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(copy.inbox, style: T.display)),
                  if (unread > 0) BButton(label: copy.pick('قراءة الكل', 'Read all'), icon: Icons.done_all_rounded, small: true, expand: false, variant: BVariant.white, onPressed: readAll),
                ]),
                const SizedBox(height: 14),
                Segments(
                  labels: [copy.pick('الكل', 'All'), copy.pick('غير المقروءة', 'Unread')],
                  counts: [null, unread],
                  index: onlyUnread ? 1 : 0,
                  onSelect: (i) { setState(() { onlyUnread = i == 1; loading = true; }); load(); },
                ),
              ]),
            ),
          ),
        ),
        if (loading)
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Column(children: [Bone(height: 84, radius: B.r3), SizedBox(height: 10), Bone(height: 84, radius: B.r3)]))))
        else if (error.isNotEmpty)
          SliverToBoxAdapter(child: ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again')))
        else if (items.isEmpty)
          SliverToBoxAdapter(child: EmptyView(scene: Scene.inbox, title: onlyUnread ? copy.pick('قرأت كل شيء!', 'All caught up!') : copy.pick('لا إشعارات بعد', 'No notifications yet'), hint: copy.pick('تصلك هنا أخبار دوراتك وحصصك.', 'News about your courses and classes lands here.')))
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(B.gutter, 0, B.gutter, 32),
            sliver: SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _Note(row: items[i], session: session, onTap: () => open(items[i])),
            ),
          ),
      ]),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.row, required this.session, required this.onTap});
  final Map<String, dynamic> row;
  final Session session;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final read = row['read'] == true;
    final (icon, tone) = switch (asText(row['type'])) {
      'Warning' => (Icons.warning_amber_rounded, Tone.coral),
      'Ads' => (Icons.campaign_rounded, Tone.purple),
      _ => (Icons.notifications_active_rounded, Tone.sky),
    };
    final when = asDate(row['createdAt']);
    final hasTarget = asText(row['targetId']).isNotEmpty;
    return BCard(
      onTap: onTap,
      label: asText(row['title']),
      color: read ? Colors.white : tone.soft,
      border: read ? null : tone.solid.withValues(alpha: 0.35),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: read ? B.lineSoft : tone.solid, borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: read ? B.faint : tone.onSolid, size: 22)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(asText(row['title']), maxLines: 2, overflow: TextOverflow.ellipsis, style: T.h3.copyWith(fontWeight: read ? FontWeight.w600 : FontWeight.w700))),
              if (!read) Container(width: 10, height: 10, margin: const EdgeInsetsDirectional.only(start: 8), decoration: BoxDecoration(color: tone.solid, shape: BoxShape.circle)),
            ]),
            if (asText(row['body']).isNotEmpty) ...[const SizedBox(height: 4), Text(asText(row['body']), style: T.body.copyWith(fontSize: 14))],
            const SizedBox(height: 6),
            Row(children: [
              if (when != null) Text(ago(when, copy.arabic), style: T.tiny),
              const Spacer(),
              if (hasTarget) Text(copy.pick('فتح', 'Open'), style: T.tiny.copyWith(color: tone.text)),
            ]),
          ]),
        ),
      ]),
    );
  }
}
