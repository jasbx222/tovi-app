import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../design/kit.dart';
import '../session.dart';
import 'common.dart';
import 'exams.dart';
import 'live.dart';
import 'summary.dart';
import 'teacher.dart';

const _subjectIcons = [Icons.calculate_rounded, Icons.science_rounded, Icons.translate_rounded, Icons.public_rounded, Icons.biotech_rounded, Icons.history_edu_rounded, Icons.computer_rounded, Icons.palette_rounded];

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, required this.session});
  final Session session;
  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  Map<String, dynamic>? data;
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
      final value = asMap(await session.api.get('/api/student/explore'));
      if (mounted) setState(() { data = value; error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, session); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final subjects = asMaps(data?['subjects']);
    final grade = asMap(data?['grade']);
    final forGrade = asMaps(data?['forGrade']);
    final popular = asMaps(data?['popular']);
    final fresh = asMaps(data?['fresh']);
    final teachers = asMaps(data?['teachers']);
    final institutes = asMaps(data?['institutes']);
    final links = [
      ('/api/student/learning-domains', 'name', copy.pick('المجالات', 'Domains'), Icons.category_rounded, Tone.purple),
      ('/api/student/sections', 'name', copy.pick('الأقسام', 'Sections'), Icons.account_tree_rounded, Tone.sky),
      ('/api/student/grades', 'name', copy.pick('المراحل', 'Grades'), Icons.school_rounded, Tone.green),
      ('/api/student/subjects', 'name', copy.pick('المواد', 'Subjects'), Icons.menu_book_rounded, Tone.yellow),
      ('/api/student/governorates', 'name', copy.pick('المحافظات', 'Governorates'), Icons.location_on_rounded, Tone.coral),
      ('/api/student/teachers', 'firstName', copy.pick('المعلمون', 'Teachers'), Icons.person_rounded, Tone.sky),
      ('/api/student/institutes', 'instituteName', copy.pick('المعاهد', 'Institutes'), Icons.apartment_rounded, Tone.navy),
      ('/api/student/courses', 'title', copy.pick('الدورات', 'Courses'), Icons.play_lesson_rounded, Tone.green),
      ('/api/student/summaries', 'title', copy.pick('الملخصات', 'Summaries'), Icons.description_rounded, Tone.yellow),
    ];
    final columns = MediaQuery.sizeOf(context).width > 640 ? 4 : 2;

    return RefreshIndicator(
      color: B.green,
      onRefresh: load,
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(B.gutter, 16, B.gutter, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(copy.pick('اكتشف', 'Discover'), style: T.display),
                const SizedBox(height: 4),
                Text(copy.pick('المواد والدورات والمعلّمون والملخصات.', 'Subjects, courses, teachers, and summaries.'), style: T.body),
                const SizedBox(height: 14),
                Press(
                  label: copy.search,
                  onTap: () => Navigator.push(context, bRoute(SearchPage(session: session))),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(B.r2), border: Border.all(color: B.line, width: 2)),
                    child: Row(children: [
                      const Icon(Icons.search_rounded, color: B.faint),
                      const SizedBox(width: 10),
                      Text(copy.pick('ابحث عن دورة أو معلّم أو ملخص', 'Search courses, teachers, summaries'), style: T.body.copyWith(color: B.faint)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
        if (loading)
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Column(children: [Bone(height: 110, radius: B.r3), SizedBox(height: 14), Bone(height: 230, radius: B.r3)]))))
        else if (data == null)
          SliverToBoxAdapter(child: ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again')))
        else ...[
          if (subjects.isNotEmpty) ...[
            SliverPadding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('المواد', 'Subjects'), top: 22))),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: B.gutter),
              sliver: SliverGrid.builder(
                itemCount: subjects.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 104),
                itemBuilder: (context, i) {
                  final row = subjects[i];
                  final name = asText(row['name']);
                  final tone = Tone.of(name);
                  return Press(
                    label: name,
                    onTap: () => Navigator.push(context, bRoute(CourseListPage(session: session, title: name, query: 'subjectId=${asText(row['id'])}'))),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: tone.solid, borderRadius: BorderRadius.circular(B.r3), boxShadow: [BoxShadow(color: tone.lip, offset: const Offset(0, 5))]),
                      child: Stack(children: [
                        PositionedDirectional(end: -6, bottom: -10, child: Icon(_subjectIcons[i % _subjectIcons.length], size: 64, color: Colors.white.withValues(alpha: 0.25))),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.h3.copyWith(color: tone.onSolid)),
                          const Spacer(),
                          Text(copy.pick('${asInt(row['courses'])} دورة', '${asInt(row['courses'])} courses'), style: T.tiny.copyWith(color: tone.onSolid.withValues(alpha: 0.8))),
                        ]),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ],
          if (forGrade.isNotEmpty) ...[
            SliverPadding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('لمرحلتك: ${asText(grade['name'])}', 'For your grade: ${asText(grade['name'])}'), action: copy.viewAll, onAction: () => Navigator.push(context, bRoute(CourseListPage(session: session, title: asText(grade['name']), query: 'gradeId=${asText(grade['id'])}')))))),
            SliverToBoxAdapter(child: CourseStrip(rows: forGrade, session: session)),
          ],
          if (popular.isNotEmpty) ...[
            SliverPadding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('الأكثر إعجاباً', 'Most liked'), action: copy.viewAll, onAction: () => Navigator.push(context, bRoute(CourseListPage(session: session, title: copy.pick('الأكثر إعجاباً', 'Most liked'), query: '', sort: 'popular')))))),
            SliverToBoxAdapter(child: CourseStrip(rows: popular, session: session)),
          ],
          if (fresh.isNotEmpty) ...[
            SliverPadding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('جديد', 'New'), action: copy.viewAll, onAction: () => Navigator.push(context, bRoute(CourseListPage(session: session, title: copy.pick('جديد', 'New'), query: '')))))),
            SliverToBoxAdapter(child: CourseStrip(rows: fresh, session: session)),
          ],
          if (teachers.isNotEmpty) ...[
            SliverPadding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('المعلّمون', 'Teachers'), action: copy.viewAll, onAction: () => Navigator.push(context, bRoute(TeachersPage(session: session)))))),
            SliverToBoxAdapter(child: TeacherStrip(rows: teachers, session: session)),
          ],
          if (institutes.isNotEmpty) ...[
            SliverPadding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('المعاهد', 'Institutes')))),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: B.gutter),
              sliver: SliverList.separated(
                itemCount: institutes.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _InstituteRow(row: institutes[i], session: session),
              ),
            ),
          ],
          SliverPadding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), sliver: SliverToBoxAdapter(child: SectionTitle(copy.pick('تصفّح الكتالوج', 'Browse the catalog')))),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: B.gutter),
            sliver: SliverGrid.builder(
              itemCount: links.length + 1,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns == 2 ? 3 : 5, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 96),
              itemBuilder: (context, i) {
                if (i == links.length) {
                  return _LinkTile(icon: Icons.quiz_rounded, tone: Tone.coral, label: copy.pick('اختباراتي', 'My exams'), onTap: () => Navigator.push(context, bRoute(ExamsPage(session: session))));
                }
                final link = links[i];
                return _LinkTile(icon: link.$4, tone: link.$5, label: link.$3, onTap: () => Navigator.push(context, bRoute(CatalogPage(session: session, path: link.$1, field: link.$2, title: link.$3))));
              },
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ]),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({required this.icon, required this.tone, required this.label, required this.onTap});
  final IconData icon;
  final Tone tone;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return BCard(
      onTap: onTap,
      label: label,
      padding: const EdgeInsets.all(10),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 40, height: 40, decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: tone.text, size: 22)),
        const SizedBox(height: 8),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.label.copyWith(fontSize: 12.5)),
      ]),
    );
  }
}

class _InstituteRow extends StatelessWidget {
  const _InstituteRow({required this.row, required this.session});
  final Map<String, dynamic> row;
  final Session session;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final name = firstMeta(row, const ['name', 'instituteName']);
    final logo = mediaUrl(row['logoUrl'] ?? (asText(row['logoFileId']).isEmpty ? null : '/api/files/${asText(row['logoFileId'])}'));
    return BCard(
      label: name,
      onTap: () => Navigator.push(context, bRoute(InstitutePage(session: session, id: asText(row['id'])))),
      child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 52, height: 52, child: NetPic(url: logo, seed: name))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h3),
            if (row.containsKey('teachers'))
              Text(copy.pick('${asInt(row['teachers'])} معلّم · ${asInt(row['courses'])} دورة', '${asInt(row['teachers'])} teachers · ${asInt(row['courses'])} courses'), style: T.small)
            else if (asText(row['address']).isNotEmpty)
              Text(asText(row['address']), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.small),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: B.faint),
      ]),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Course lists                                                        */
/* ------------------------------------------------------------------ */

/// Courses by subject or grade, sorted on the server.
class CourseListPage extends StatefulWidget {
  const CourseListPage({super.key, required this.session, required this.title, required this.query, this.sort = 'new'});
  final Session session;
  final String title;
  final String query;
  final String sort;
  @override
  State<CourseListPage> createState() => _CourseListPageState();
}

class _CourseListPageState extends State<CourseListPage> {
  late var sort = widget.sort;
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
      final value = asMap(await widget.session.api.get('/api/student/explore/courses?${widget.query}${widget.query.isEmpty ? '' : '&'}sort=$sort&pageSize=50'));
      if (mounted) setState(() { rows = asMaps(value['items']); error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, widget.session); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    const sorts = ['new', 'popular', 'title'];
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: widget.title),
        Padding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 0, B.gutter, 12),
          child: Segments(labels: [copy.pick('الأحدث', 'Newest'), copy.pick('الأكثر إعجاباً', 'Most liked'), copy.pick('أبجدياً', 'A–Z')], index: sorts.indexOf(sort), onSelect: (i) { setState(() => sort = sorts[i]); load(); }),
        ),
        Expanded(child: _CourseGrid(session: widget.session, rows: rows, loading: loading, error: error, onRetry: load)),
      ]),
    );
  }
}

class _CourseGrid extends StatelessWidget {
  const _CourseGrid({required this.session, required this.rows, required this.loading, required this.error, required this.onRetry});
  final Session session;
  final List<Map<String, dynamic>> rows;
  final bool loading;
  final String error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    if (loading) return const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 260, radius: B.r3)));
    if (error.isNotEmpty) return ErrorView(message: error, onRetry: onRetry, retryLabel: copy.pick('إعادة المحاولة', 'Try again'));
    if (rows.isEmpty) return EmptyView(scene: Scene.books, title: copy.pick('لا توجد دورات هنا بعد', 'No courses here yet'));
    final width = MediaQuery.sizeOf(context).width;
    final columns = width > 980 ? 3 : (width > 620 ? 2 : 1);
    return RefreshIndicator(
      color: B.green,
      onRefresh: () async => onRetry(),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 24),
        itemCount: rows.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisSpacing: 14, crossAxisSpacing: 14, mainAxisExtent: columns == 1 ? (width - 40) * 9 / 16 + 120 : 290),
        itemBuilder: (context, i) => CourseCard(row: rows[i], session: session),
      ),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Search                                                              */
/* ------------------------------------------------------------------ */

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.session});
  final Session session;
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final query = TextEditingController();
  Map<String, dynamic>? data;
  String error = '';
  var loading = false;
  var tab = 0;
  Timer? _debounce;

  static const _types = ['all', 'courses', 'teachers', 'summaries', 'institutes'];

  @override
  void dispose() {
    _debounce?.cancel();
    query.dispose();
    super.dispose();
  }

  Future<void> run() async {
    if (query.text.trim().isEmpty) {
      setState(() { data = null; error = ''; });
      return;
    }
    setState(() => loading = true);
    try {
      final value = asMap(await widget.session.api.get('/api/student/find?q=${Uri.encodeQueryComponent(query.text.trim())}&type=${_types[tab]}&pageSize=30'));
      if (mounted) setState(() { data = value; error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, widget.session); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final results = asMap(data?['results']);
    final totals = asMap(data?['totals']);
    final courses = asMaps(results['courses']);
    final teachers = asMaps(results['teachers']);
    final summaries = asMaps(results['summaries']);
    final places = asMaps(results['institutes']);
    final none = courses.isEmpty && teachers.isEmpty && summaries.isEmpty && places.isEmpty;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: copy.search),
        Padding(
          padding: const EdgeInsets.fromLTRB(B.gutter, 0, B.gutter, 10),
          child: Column(children: [
            BField(
              label: copy.pick('ماذا تريد أن تتعلّم؟', 'What do you want to learn?'),
              controller: query,
              icon: Icons.search_rounded,
              hint: copy.pick('اسم دورة، معلّم، ملخص، معهد', 'Course, teacher, summary, institute'),
              autofocus: true,
              action: TextInputAction.search,
              onSubmitted: (_) => run(),
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 450), run);
              },
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (var i = 0; i < _types.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Press(
                      onTap: () { setState(() => tab = i); run(); },
                      label: _label(i, copy.arabic),
                      child: AnimatedContainer(
                        duration: B.motion(context, B.fast),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(color: tab == i ? B.navy : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: tab == i ? B.navy : B.line, width: 1.5)),
                        child: Text(i == 0 || data == null ? _label(i, copy.arabic) : '${_label(i, copy.arabic)} ${asInt(totals[_types[i]])}', style: T.label.copyWith(fontSize: 13, color: tab == i ? Colors.white : B.ink2)),
                      ),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 200, radius: B.r3)))
              : error.isNotEmpty
                  ? ErrorView(message: error, onRetry: run, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : data == null
                      ? EmptyView(scene: Scene.search, title: copy.pick('اكتب ما تبحث عنه', 'Type what you are looking for'))
                      : none
                          ? EmptyView(scene: Scene.search, title: copy.pick('لا نتائج', 'No results'), hint: copy.pick('جرّب كلمة أخرى.', 'Try a different word.'))
                          : ListView(padding: const EdgeInsets.fromLTRB(B.gutter, 6, B.gutter, 24), children: [
                              if (courses.isNotEmpty) ...[
                                _ResultHead(copy.pick('الدورات', 'Courses'), asInt(totals['courses'])),
                                for (final row in courses) Padding(padding: const EdgeInsets.only(bottom: 12), child: CourseCard(row: row, session: widget.session)),
                              ],
                              if (teachers.isNotEmpty) ...[
                                _ResultHead(copy.pick('المعلّمون', 'Teachers'), asInt(totals['teachers'])),
                                SizedBox(height: 252, child: ListView.separated(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, itemCount: teachers.length, separatorBuilder: (_, _) => const SizedBox(width: 12), itemBuilder: (context, i) => Align(alignment: Alignment.topCenter, child: TeacherCard(row: teachers[i], session: widget.session)))),
                              ],
                              if (summaries.isNotEmpty) ...[
                                _ResultHead(copy.pick('الملخصات', 'Summaries'), asInt(totals['summaries'])),
                                for (final row in summaries) Padding(padding: const EdgeInsets.only(bottom: 10), child: SummaryRow(row: row, session: widget.session)),
                              ],
                              if (places.isNotEmpty) ...[
                                _ResultHead(copy.pick('المعاهد', 'Institutes'), asInt(totals['institutes'])),
                                for (final row in places) Padding(padding: const EdgeInsets.only(bottom: 10), child: _InstituteRow(row: row, session: widget.session)),
                              ],
                            ]),
        ),
      ]),
    );
  }

  String _label(int i, bool arabic) => switch (i) {
        0 => arabic ? 'الكل' : 'All',
        1 => arabic ? 'دورات' : 'Courses',
        2 => arabic ? 'معلّمون' : 'Teachers',
        3 => arabic ? 'ملخصات' : 'Summaries',
        _ => arabic ? 'معاهد' : 'Institutes',
      };
}

class _ResultHead extends StatelessWidget {
  const _ResultHead(this.title, this.total);
  final String title;
  final int total;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 10), child: Row(children: [Text(title, style: T.h2), const SizedBox(width: 8), Tag('$total', tone: Tone.navy)]));
}

class SummaryRow extends StatelessWidget {
  const SummaryRow({super.key, required this.row, required this.session});
  final Map<String, dynamic> row;
  final Session session;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    final title = asText(row['title']);
    final unlocked = row['unlocked'] == true;
    return BCard(
      label: title,
      onTap: () => Navigator.push(context, bRoute(SummaryPage(session: session, id: asText(row['id'])))),
      child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: B.yellowSoft, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.description_rounded, color: B.yellowText)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.h3),
            if (asText(row['teacherName']).isNotEmpty) Text(asText(row['teacherName']), style: T.small),
          ]),
        ),
        if (row.containsKey('unlocked')) Tag(unlocked ? copy.pick('مفتوح', 'Open') : copy.pick('مقفل', 'Locked'), tone: unlocked ? Tone.green : Tone.navy, icon: unlocked ? Icons.lock_open_rounded : Icons.lock_rounded),
      ]),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Catalog lists (every list the Learn tab offered)                    */
/* ------------------------------------------------------------------ */

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, required this.session, required this.path, required this.field, required this.title});
  final Session session;
  final String path;
  final String field;
  final String title;
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  List<Map<String, dynamic>> items = [];
  List<Map<String, dynamic>> grades = [];
  List<Map<String, dynamic>> subjects = [];
  String? gradeId;
  String? subjectId;
  String error = '';
  var loading = true;

  bool get courses => widget.path.endsWith('/courses');
  bool get teachers => widget.path.endsWith('/teachers');
  bool get summaries => widget.path.endsWith('/summaries');
  bool get institutes => widget.path.endsWith('/institutes');

  @override
  void initState() {
    super.initState();
    load();
    if (courses) loadFilters();
  }

  Future<void> loadFilters() async {
    final loaded = await Future.wait([guard(widget.session.api.get('/api/student/grades')), guard(widget.session.api.get('/api/student/subjects'))]);
    if (!mounted) return;
    setState(() {
      grades = loaded[0] is List ? asMaps(loaded[0]) : [];
      subjects = loaded[1] is List ? asMaps(loaded[1]) : [];
    });
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final data = await widget.session.api.get(_path());
      if (!mounted) return;
      setState(() { items = data is List ? asMaps(data) : asMaps(asMap(data)['items']); error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, widget.session); loading = false; });
    }
  }

  String _path() {
    if (!courses) return widget.path;
    final query = <String>[if (gradeId != null) 'gradeId=$gradeId', if (subjectId != null) 'subjectId=$subjectId'];
    return query.isEmpty ? widget.path : '${widget.path}?${query.join('&')}';
  }

  String _label(Map<String, dynamic> row) {
    final named = asText(row[widget.field]);
    if (named.isNotEmpty && !teachers) return named;
    final fallback = firstMeta(row, const ['name', 'title', 'instituteName', 'firstName']);
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    Widget body;
    if (loading) {
      body = const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 200, radius: B.r3)));
    } else if (error.isNotEmpty) {
      body = ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'));
    } else if (items.isEmpty) {
      body = EmptyView(scene: Scene.inbox, title: copy.empty);
    } else if (courses) {
      body = _CourseGrid(session: widget.session, rows: items, loading: false, error: '', onRetry: load);
    } else if (teachers) {
      final columns = MediaQuery.sizeOf(context).width > 640 ? 3 : 2;
      body = GridView.builder(
        padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 24),
        itemCount: items.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 240),
        itemBuilder: (context, i) => TeacherCard(row: items[i], session: widget.session, width: double.infinity),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(B.gutter, 4, B.gutter, 24),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final row = items[i];
          if (summaries) return SummaryRow(row: row, session: widget.session);
          if (institutes) return _InstituteRow(row: row, session: widget.session);
          final label = _label(row);
          final tone = Tone.of(label);
          return BCard(
            label: label,
            child: Row(children: [
              Container(width: 42, height: 42, decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(12)), alignment: Alignment.center, child: Text(label.isEmpty ? '؟' : label.characters.first, style: T.h3.copyWith(color: tone.text))),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: T.h3)),
            ]),
          );
        },
      );
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: widget.title),
        if (courses)
          Padding(
            padding: const EdgeInsets.fromLTRB(B.gutter, 0, B.gutter, 12),
            child: Row(children: [
              Expanded(child: PickField(label: copy.pick('المرحلة', 'Grade'), value: gradeId, placeholder: copy.pick('كل المراحل', 'All grades'), options: [PickOption(null, copy.pick('كل المراحل', 'All grades')), for (final row in grades) PickOption(asText(row['id']), asText(row['name']))], onChanged: (value) { setState(() => gradeId = value); load(); })),
              const SizedBox(width: 10),
              Expanded(child: PickField(label: copy.pick('المادة', 'Subject'), value: subjectId, placeholder: copy.pick('كل المواد', 'All subjects'), options: [PickOption(null, copy.pick('كل المواد', 'All subjects')), for (final row in subjects) PickOption(asText(row['id']), asText(row['name']))], onChanged: (value) { setState(() => subjectId = value); load(); })),
            ]),
          ),
        Expanded(child: body),
      ]),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Institute                                                           */
/* ------------------------------------------------------------------ */

class InstitutePage extends StatefulWidget {
  const InstitutePage({super.key, required this.session, required this.id});
  final Session session;
  final String id;
  @override
  State<InstitutePage> createState() => _InstitutePageState();
}

class _InstitutePageState extends State<InstitutePage> {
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
      final value = asMap(await widget.session.api.get('/api/student/institutes/${widget.id}'));
      if (mounted) setState(() { data = value; error = ''; loading = false; });
    } catch (reason) {
      if (mounted) setState(() { error = failText(reason, widget.session); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final place = asMap(data?['institute']);
    final name = asText(place['name']);
    final teachers = asMaps(data?['teachers']);
    final courses = asMaps(data?['courses']);
    final upcoming = asMaps(data?['upcoming']);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        BHeader(onBack: () => Navigator.pop(context), title: name.isEmpty ? copy.pick('المعهد', 'Institute') : name),
        Expanded(
          child: loading
              ? const Padding(padding: EdgeInsets.all(B.gutter), child: Shimmer(child: Bone(height: 200, radius: B.r4)))
              : data == null
                  ? ErrorView(message: error, onRetry: load, retryLabel: copy.pick('إعادة المحاولة', 'Try again'))
                  : ListView(padding: const EdgeInsets.only(bottom: 32), children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: B.gutter),
                        child: BCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Row(children: [
                              ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(width: 72, height: 72, child: NetPic(url: mediaUrl(place['logoUrl']), seed: name))),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(name, style: T.h1),
                                  if (asText(place['governorate']).isNotEmpty || asText(place['address']).isNotEmpty)
                                    Text([asText(place['governorate']), asText(place['address'])].where((s) => s.isNotEmpty).join(' · '), style: T.small),
                                ]),
                              ),
                            ]),
                            if (asText(place['description']).isNotEmpty) ...[const SizedBox(height: 12), Text(asText(place['description']), style: T.body)],
                            const SizedBox(height: 12),
                            Row(children: [
                              Tag(copy.pick('${asInt(place['teachers'])} معلّم', '${asInt(place['teachers'])} teachers'), tone: Tone.sky, icon: Icons.person_rounded),
                              const SizedBox(width: 8),
                              Tag(copy.pick('${asInt(place['courses'])} دورة', '${asInt(place['courses'])} courses'), tone: Tone.green, icon: Icons.play_lesson_rounded),
                            ]),
                          ]),
                        ),
                      ),
                      if (teachers.isNotEmpty) ...[
                        Padding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), child: SectionTitle(copy.pick('معلّمو المعهد', 'Teachers'))),
                        TeacherStrip(rows: teachers, session: widget.session),
                      ],
                      if (courses.isNotEmpty) ...[
                        Padding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), child: SectionTitle(copy.pick('الدورات', 'Courses'))),
                        CourseStrip(rows: courses, session: widget.session),
                      ],
                      if (upcoming.isNotEmpty) ...[
                        Padding(padding: const EdgeInsets.symmetric(horizontal: B.gutter), child: SectionTitle(copy.pick('الحصص القادمة', 'Upcoming classes'))),
                        for (final row in upcoming)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(B.gutter, 0, B.gutter, 10),
                            child: SessionCard(row: row, session: widget.session, onJoin: () => Navigator.push(context, bRoute(LiveRoomPage(session: widget.session, sessionId: asText(row['id']))))),
                          ),
                      ],
                    ]),
        ),
      ]),
    );
  }
}
