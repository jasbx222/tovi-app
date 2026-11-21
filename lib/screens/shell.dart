import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../design/kit.dart';
import '../push.dart';
import '../session.dart';
import 'explore.dart';
import 'home.dart';
import 'inbox.dart';
import 'profile.dart';
import 'schedule.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.session});
  final Session session;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  var index = 0;
  var unread = 0;
  final _visited = <int>{0};
  final _keys = List.generate(5, (_) => GlobalKey());

  @override
  void initState() {
    super.initState();
    registerDeviceToken(widget.session);
    refreshUnread();
  }

  Future<void> refreshUnread() async {
    try {
      final value = asMap(await widget.session.api.get('/api/student/inbox/unread'));
      if (mounted) setState(() => unread = asInt(value['unread']));
    } catch (_) {}
  }

  void go(int value) {
    setState(() { index = value; _visited.add(value); });
    refreshUnread();
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final tabs = [
      _Tab(Icons.home_rounded, Icons.home_outlined, copy.home, Tone.green),
      _Tab(Icons.event_rounded, Icons.event_outlined, copy.schedule, Tone.coral),
      _Tab(Icons.explore_rounded, Icons.explore_outlined, copy.pick('اكتشف', 'Explore'), Tone.sky),
      _Tab(Icons.notifications_rounded, Icons.notifications_none_rounded, copy.inbox, Tone.yellow),
      _Tab(Icons.person_rounded, Icons.person_outline_rounded, copy.profile, Tone.purple),
    ];
    Widget page(int i) {
      if (!_visited.contains(i)) return const SizedBox.shrink();
      return KeyedSubtree(
        key: _keys[i],
        child: switch (i) {
          0 => HomePage(session: widget.session, onOpenSchedule: () => go(1), onOpenInbox: () => go(3), onOpenExplore: () => go(2), unread: unread),
          1 => SchedulePage(session: widget.session),
          2 => ExplorePage(session: widget.session),
          3 => InboxPage(session: widget.session, onUnread: (value) => setState(() => unread = value)),
          _ => ProfilePage(session: widget.session),
        },
      );
    }

    final stack = IndexedStack(index: index, children: [for (var i = 0; i < 5; i++) page(i)]);
    final wide = MediaQuery.sizeOf(context).width >= 860;
    if (wide) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Row(children: [
          _Rail(tabs: tabs, index: index, onSelect: go, brand: copy.brand, unread: unread),
          Expanded(child: stack),
        ]),
      );
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: stack,
      bottomNavigationBar: _BottomBar(tabs: tabs, index: index, onSelect: go, unread: unread),
    );
  }
}

class _Tab {
  const _Tab(this.on, this.off, this.label, this.tone);
  final IconData on;
  final IconData off;
  final String label;
  final Tone tone;
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.tabs, required this.index, required this.onSelect, required this.unread});
  final List<_Tab> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final int unread;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: B.navy, borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: Row(children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == index,
                  button: true,
                  label: tabs[i].label,
                  excludeSemantics: true,
                  child: Press(
                    onTap: () => onSelect(i),
                    scale: 0.88,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AnimatedContainer(
                        duration: B.motion(context, B.normal),
                        curve: B.ease,
                        padding: EdgeInsets.symmetric(horizontal: i == index ? 18 : 10, vertical: 5),
                        decoration: BoxDecoration(color: i == index ? B.yellow : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                        child: Stack(clipBehavior: Clip.none, children: [
                          Icon(i == index ? tabs[i].on : tabs[i].off, size: 26, color: i == index ? B.navy : const Color(0xFFAEB7DD)),
                          if (i == 3 && unread > 0)
                            PositionedDirectional(top: -2, end: -6, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: B.coral, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
                        ]),
                      ),
                      const SizedBox(height: 3),
                      Text(tabs[i].label, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny.copyWith(fontSize: 11, color: i == index ? B.yellow : const Color(0xFFAEB7DD), fontWeight: i == index ? FontWeight.w700 : FontWeight.w600)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.tabs, required this.index, required this.onSelect, required this.brand, required this.unread});
  final List<_Tab> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final String brand;
  final int unread;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 248,
      decoration: const BoxDecoration(color: Colors.white, border: BorderDirectional(end: BorderSide(color: B.ink, width: 1.5))),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [const Mark(size: 42), const SizedBox(width: 10), Text(brand, style: T.h1)]),
            const SizedBox(height: 28),
            for (var i = 0; i < tabs.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Press(
                  onTap: () => onSelect(i),
                  label: tabs[i].label,
                  child: AnimatedContainer(
                    duration: B.motion(context, B.fast),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: i == index ? B.yellow : Colors.transparent,
                      borderRadius: BorderRadius.circular(B.r2),
                      border: Border.all(color: i == index ? B.ink : Colors.transparent, width: 1.5),
                    ),
                    child: Row(children: [
                      Icon(i == index ? tabs[i].on : tabs[i].off, color: i == index ? B.navy : B.muted),
                      const SizedBox(width: 12),
                      Expanded(child: Text(tabs[i].label, style: T.label.copyWith(color: i == index ? B.navy : B.ink2))),
                      if (i == 3 && unread > 0) Tag('$unread', tone: Tone.coral, solid: true),
                    ]),
                  ),
                ),
              ),
            const Spacer(),
            const Center(child: Sprout(size: 120, mood: Mood.happy)),
          ]),
        ),
      ),
    );
  }
}
