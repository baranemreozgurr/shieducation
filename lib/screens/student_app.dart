import 'package:flutter/material.dart';

import '../format.dart';
import '../services/db.dart';
import '../services/models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';

// ===========================================================================
// ÖĞRENCİ PORTALI (veriler Supabase'den gelir)
// ===========================================================================

const _studentNav = [
  NavItem(Icons.home_outlined, 'Ana Sayfa'),
  NavItem(Icons.calendar_today_outlined, 'Program'),
  NavItem(Icons.menu_book_outlined, 'Denemeler'),
  NavItem(Icons.show_chart_rounded, 'Sonuçlar'),
  NavItem(Icons.person_outline_rounded, 'Profil'),
];

const _monthsShort = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

int _toMin(String t) {
  final p = t.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

/// Dersin zamana göre durumu: kind 0 tamamlandı, 1 şu an, 2 gelecek.
({int kind, String label}) _lessonState(int day, int slot) {
  final now = DateTime.now();
  final todayIdx = dayIndex(now);
  final start = kLessonTimes[slot].$1;
  final end = kLessonTimes[slot].$2;
  final nowMin = now.hour * 60 + now.minute;
  final s = _toMin(start), e = _toMin(end);
  if (day < todayIdx) return (kind: 0, label: 'Tamamlandı');
  if (day > todayIdx) return (kind: 2, label: start);
  if (nowMin >= e) return (kind: 0, label: 'Tamamlandı');
  if (nowMin >= s) return (kind: 1, label: 'Şu An');
  return (kind: 2, label: '$start’de');
}

String _termLabel() {
  final n = DateTime.now();
  final g = n.month >= 2 && n.month <= 6 ? 'Bahar' : 'Güz';
  final y = n.month >= 9 ? n.year : n.year - 1;
  return '$y–${((y + 1) % 100).toString().padLeft(2, '0')} $g';
}

String _examCountdown(int days) {
  if (days < 0) return 'TAMAMLANDI';
  if (days == 0) return 'BUGÜN';
  if (days == 1) return '1 GÜN KALDI';
  return '$days GÜN KALDI';
}

class StudentApp extends StatefulWidget {
  final Profile profile;
  final VoidCallback onLogout;
  const StudentApp({super.key, required this.profile, required this.onLogout});

  @override
  State<StudentApp> createState() => _StudentAppState();
}

class _StudentAppState extends State<StudentApp> {
  int _tab = 0;
  int _rev = 0;
  String? _overlayName;

  void _switchTab(int i) => setState(() {
        _tab = i;
        _overlayName = null;
        _rev++;
      });

  void _open(String name) => setState(() => _overlayName = name);

  void _close() => setState(() {
        _overlayName = null;
        _rev++;
      });

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    Widget? overlay;
    if (_overlayName == 'attendance') {
      overlay = StudentAttendance(key: ValueKey('att-$_rev'), profile: p, onTab: _switchTab, onBack: _close);
    } else if (_overlayName == 'appointment') {
      overlay = StudentAppointment(key: ValueKey('appt-$_rev'), profile: p, onTab: _switchTab, onBack: _close);
    }
    final pages = <Widget>[
      StudentHome(
        key: ValueKey('home-$_rev'),
        profile: p,
        onTab: _switchTab,
        onOpenAttendance: () => _open('attendance'),
        onOpenAppointment: () => _open('appointment'),
      ),
      StudentProgram(key: ValueKey('prog-$_rev'), profile: p, onTab: _switchTab),
      StudentExams(key: ValueKey('exam-$_rev'), profile: p, onTab: _switchTab),
      StudentResults(key: ValueKey('res-$_rev'), profile: p, onTab: _switchTab),
      StudentProfile(
        key: ValueKey('prof-$_rev'),
        profile: p,
        onTab: _switchTab,
        onOpenAppointment: () => _open('appointment'),
        onLogout: widget.onLogout,
      ),
    ];
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(child: PhoneFrame(child: overlay ?? pages[_tab])),
    );
  }
}

// ===========================================================================
// 1. ANA SAYFA
// ===========================================================================

class _HomeData {
  final StudentRow? student;
  final List<LessonRow> lessons;
  final List<AttendanceRow> attendance;
  final List<ExamRow> exams;
  final List<ResultRow> results;
  const _HomeData(this.student, this.lessons, this.attendance, this.exams, this.results);
}

class StudentHome extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenAppointment;
  const StudentHome({
    super.key,
    required this.profile,
    required this.onTab,
    required this.onOpenAttendance,
    required this.onOpenAppointment,
  });

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() => setState(() => _future = _load());

  Future<_HomeData> _load() async {
    final uid = widget.profile.id;
    final student = await Db.fetchStudent(uid);
    final lessonsF = student?.classId == null ? Future.value(<LessonRow>[]) : Db.fetchLessons(classId: student!.classId);
    final attF = Db.fetchStudentAttendance(uid);
    final examsF = Db.fetchExams();
    final resF = Db.fetchResults(uid);
    return _HomeData(student, await lessonsF, await attF, await examsF, await resF);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Column(
      children: [
        TopBarStudent(title: 'Ana Sayfa', onBell: () => showToast(context, 'Yeni bildirim yok'), onAvatar: () => widget.onTab(4)),
        Expanded(
          child: AsyncSection<_HomeData>(
            future: _future,
            onRetry: _reload,
            builder: (d) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
              children: spaced([
                _welcome(context, p, d.student),
                _todayCard(d),
                if (_nextExam(d.exams) != null) _criticalExam(context, _nextExam(d.exams)!),
                _quickActions(context),
                _lessonFlow(d),
                if (d.results.isNotEmpty) _lastResult(d),
              ], 12),
            ),
          ),
        ),
        PortalNav(items: _studentNav, index: 0, onTap: widget.onTab),
      ],
    );
  }

  ExamRow? _nextExam(List<ExamRow> exams) {
    final up = exams.where((e) => !e.isDone).toList()..sort((a, b) => a.examDate.compareTo(b.examDate));
    return up.isEmpty ? null : up.first;
  }

  Widget _welcome(BuildContext context, Profile p, StudentRow? s) {
    return CardBox(
      color: C.greenSoft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(kStudentAvatar, width: 54, height: 54, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Merhaba, ${p.fullName}', style: tx(19, w: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(
                  [if (s != null && s.className.isNotEmpty) s.className, if (s?.examType != null) s!.examType!].join(' • '),
                  style: tx(13.5, w: FontWeight.w500, color: C.greenDark),
                ),
                const SizedBox(height: 2),
                Text('Bugün seni neler bekliyor?', style: tx(12.5, color: C.sub)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => showToast(context, 'Yeni bildirim yok'),
            child: const IconTile(icon: Icons.notifications_none_rounded, bg: Color(0xFFD4F7DC), fg: C.greenDark, size: 36),
          ),
        ],
      ),
    );
  }

  Widget _todayCard(_HomeData d) {
    final today = DateTime.now();
    final todayIdx = dayIndex(today);
    final todays = d.lessons.where((l) => l.day == todayIdx).toList()..sort((a, b) => a.slot.compareTo(b.slot));
    final total = d.attendance.length;
    final attended = d.attendance.where((a) => a.status == 0).length;
    final pct = total == 0 ? null : (attended / total * 100).round();
    final up = d.exams.where((e) => !e.isDone && e.daysFromToday >= 0).toList()..sort((a, b) => a.examDate.compareTo(b.examDate));
    final examTile = up.isEmpty
        ? const StatTile(value: '0', label: 'Yaklaşan\nDeneme', bg: C.lav, valueColor: C.ink, valueSize: 18)
        : StatTile(
            value: up.first.daysFromToday == 0 ? 'Bugün' : '${up.first.daysFromToday}',
            label: up.first.daysFromToday <= 1 ? 'Deneme\n(${up.first.daysFromToday == 0 ? 'Bugün' : 'Yarın'})' : 'Deneme\n(${up.first.daysFromToday} gün)',
            bg: C.redSoft,
            valueColor: C.red,
            valueSize: up.first.daysFromToday == 0 ? 14 : 18,
            labelColor: C.red,
          );
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_repeat_rounded, size: 20, color: C.green),
              const SizedBox(width: 8),
              Expanded(child: Text('Bugün, ${trDateLong(today)}', style: tx(16, w: FontWeight.w600))),
              SoftChip(text: _termLabel(), bg: C.lav, fg: C.sub, fontSize: 11.5, w: FontWeight.w500),
            ],
          ),
          const SizedBox(height: 12),
          TileRow(
            children: [
              StatTile(value: '${todays.length}', label: 'Ders Saatleri', bg: C.lav, valueColor: C.ink, valueSize: 18),
              examTile,
              StatTile(
                value: pct == null ? '–' : '%$pct',
                label: 'Yoklama\nKatılımı',
                bg: C.greenSoft,
                valueColor: C.greenDark,
                valueSize: 18,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _criticalExam(BuildContext context, ExamRow e) {
    final days = e.daysFromToday;
    return CardBox(
      color: C.redSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: SoftChip(text: 'KRİTİK SINAV', bg: Colors.white, fg: C.red, fontSize: 10.5, w: FontWeight.w700),
              ),
              const Spacer(),
              SoftChip(
                text: _examCountdown(days),
                bg: C.red,
                fg: Colors.white,
                fontSize: 10.5,
                w: FontWeight.w700,
                icon: Icons.alarm_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(color: C.redDark, shape: BoxShape.circle),
                child: const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(e.title, style: tx(19, w: FontWeight.w600))),
            ],
          ),
          const SizedBox(height: 12),
          CardBox(
            radius: 13,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 15, color: C.redDark),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('${trDateLong(e.examDate)} • ${e.startTime}', style: tx(14, w: FontWeight.w600), overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(Icons.apartment_rounded, size: 15, color: C.redDark),
                    const SizedBox(width: 6),
                    Expanded(child: Text(e.location, style: tx(13, color: C.sub))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActions(BuildContext context) {
    Widget tile(IconData icon, String label, VoidCallback onTap) {
      return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTile(icon: icon, size: 40),
                const SizedBox(height: 8),
                Text(label, textAlign: TextAlign.center, style: tx(12.5, w: FontWeight.w600, h: 1.25)),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        HeadRow('Hızlı İşlemler', trailing: Text('6 Modül', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.95,
          children: [
            tile(Icons.calendar_month_outlined, 'Ders\nProgramı', () => widget.onTab(1)),
            tile(Icons.receipt_long_outlined, 'Deneme\nTakvimim', () => widget.onTab(2)),
            tile(Icons.bar_chart_rounded, 'Sonuçlarım', () => widget.onTab(3)),
            tile(Icons.fact_check_outlined, 'Yoklama\nDurumum', widget.onOpenAttendance),
            tile(Icons.school_outlined, 'Etüt Al', widget.onOpenAppointment),
            tile(Icons.person_outline_rounded, 'Profilim', () => widget.onTab(4)),
          ],
        ),
      ],
    );
  }

  Widget _lessonFlow(_HomeData d) {
    final todayIdx = dayIndex(DateTime.now());
    final todays = d.lessons.where((l) => l.day == todayIdx).toList()..sort((a, b) => a.slot.compareTo(b.slot));
    return Column(
      children: [
        HeadRow(
          'Bugünkü Ders Akışı',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.schedule_rounded, size: 15, color: C.green),
              const SizedBox(width: 4),
              Text('${todays.length} Oturum', style: tx(12.5, w: FontWeight.w600, color: C.greenDark)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (todays.isEmpty)
          const EmptyBox(text: 'Bugün planlanmış ders yok. İyi dinlenmeler!', icon: Icons.event_available_outlined)
        else
          CardBox(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                for (var i = 0; i < todays.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _flowRow(todays[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _flowRow(LessonRow l) {
    final st = _lessonState(l.day, l.slot);
    final active = st.kind == 1;
    final timeBg = active ? C.greenDark : C.lav;
    final timeFg = active ? Colors.white : C.ink;
    final Widget statusChip;
    if (st.kind == 0) {
      statusChip = SoftChip(text: st.label, bg: C.greenSoft, fg: C.greenDark, fontSize: 11, icon: Icons.circle);
    } else if (st.kind == 1) {
      statusChip = SoftChip(text: st.label, bg: C.greenDark, fg: Colors.white, fontSize: 11);
    } else {
      statusChip = SoftChip(text: st.label, bg: C.lav, fg: C.sub2, fontSize: 11, icon: Icons.alarm_rounded);
    }
    final t = kLessonTimes[l.slot];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: active ? C.greenSoft : C.bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            decoration: BoxDecoration(color: timeBg, borderRadius: BorderRadius.circular(10)),
            child: Column(
              children: [
                Text(t.$1, style: tx(11, w: FontWeight.w700, color: timeFg)),
                const SizedBox(height: 2),
                Text(t.$2, style: tx(10.5, w: FontWeight.w500, color: timeFg)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: l.subject, style: tx(14.5, w: FontWeight.w600)),
                      if (l.topic.isNotEmpty) TextSpan(text: ' • ${l.topic}', style: tx(13, w: FontWeight.w500, color: C.sub)),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l.teacherName, style: tx(12, color: C.sub)),
                    if (l.room.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(color: active ? Colors.white : C.lav, borderRadius: BorderRadius.circular(7)),
                        child: Text(l.room, style: tx(10.5, w: FontWeight.w600, color: C.sub)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          statusChip,
        ],
      ),
    );
  }

  Widget _lastResult(_HomeData d) {
    final r = d.results.last;
    final hasPrev = d.results.length > 1;
    final diff = hasPrev ? r.net - d.results[d.results.length - 2].net : 0.0;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('SON DEĞERLENDİRME', style: tx(11.5, w: FontWeight.w700, color: C.greenDark, ls: 0.3))),
              if (hasPrev)
                SoftChip(
                  text: '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)} Net',
                  bg: diff >= 0 ? C.greenSoft : C.redSoft,
                  fg: diff >= 0 ? C.greenDark : C.red,
                  fontSize: 11,
                  icon: diff >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(r.examTitle, style: tx(19, w: FontWeight.w600)),
          const SizedBox(height: 12),
          TileRow(
            children: [
              StatTile(value: r.net.toStringAsFixed(2), label: 'Toplam Net', bg: C.lav, valueColor: C.greenDark, valueSize: 18),
              StatTile(value: r.score == null ? '–' : r.score!.toStringAsFixed(1), label: 'Puan', bg: C.lav, valueColor: C.ink, valueSize: 18),
              StatTile(value: r.rank == null ? '–' : '${r.rank}', label: 'Kurum Derecesi', bg: C.lav, valueColor: C.ink, valueSize: 15),
            ],
          ),
          const SizedBox(height: 12),
          PrimaryButton(label: 'Tüm Sonuçları ve Analizi Gör  →', onTap: () => widget.onTab(3)),
        ],
      ),
    );
  }
}

// ===========================================================================
// 2. PROGRAM
// ===========================================================================

class StudentProgram extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const StudentProgram({super.key, required this.profile, required this.onTab});

  @override
  State<StudentProgram> createState() => _StudentProgramState();
}

class _StudentProgramState extends State<StudentProgram> {
  late Future<({StudentRow? student, List<LessonRow> lessons})> _future;
  int _mode = 0;
  int _day = dayIndex(DateTime.now()).clamp(0, 5);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() => setState(() => _future = _load());

  Future<({StudentRow? student, List<LessonRow> lessons})> _load() async {
    final s = await Db.fetchStudent(widget.profile.id);
    final l = s?.classId == null ? <LessonRow>[] : await Db.fetchLessons(classId: s!.classId);
    return (student: s, lessons: l);
  }

  DateTime _dayDate(int idx) {
    final today = DateTime.now();
    return dateOnly(today).subtract(Duration(days: dayIndex(today))).add(Duration(days: idx));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBarStudent(title: 'Program', onBell: () => showToast(context, 'Yeni bildirim yok'), onAvatar: () => widget.onTab(4)),
        Expanded(
          child: AsyncSection<({StudentRow? student, List<LessonRow> lessons})>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              final dayLessons = d.lessons.where((l) => l.day == _day).toList()..sort((a, b) => a.slot.compareTo(b.slot));
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  SegToggle(
                    items: const [
                      SegItem('Günlük Akış', icon: Icons.view_stream_outlined),
                      SegItem('Haftalık Program', icon: Icons.calendar_view_week_outlined),
                    ],
                    selected: _mode,
                    onChanged: (i) => setState(() => _mode = i),
                  ),
                  if (_mode == 0) ...[
                    _weekCard(d.lessons),
                    _daySummary(d.lessons, _day),
                    if (dayLessons.isEmpty)
                      const EmptyBox(text: 'Bu gün planlanmış ders yok.', icon: Icons.free_breakfast_outlined)
                    else
                      for (final l in dayLessons) _lessonCard(l),
                  ] else
                    _weeklyCard(d.lessons),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _studentNav, index: 1, onTap: widget.onTab),
      ],
    );
  }

  Widget _weekCard(List<LessonRow> lessons) {
    final monday = _dayDate(0);
    return CardBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('${kMonths[monday.month - 1].toUpperCase()} ${monday.year}', style: tx(11.5, w: FontWeight.w600, color: C.sub, ls: 0.3))),
              Text('Hafta ${_weekNumber(monday)}', style: tx(11.5, w: FontWeight.w500, color: C.sub)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(child: _dayChip(i, lessons)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  int _weekNumber(DateTime d) {
    final firstDay = DateTime(d.year, 1, 1);
    return ((d.difference(firstDay).inDays + firstDay.weekday - 1) / 7).floor() + 1;
  }

  Widget _dayChip(int i, List<LessonRow> lessons) {
    final sel = i == _day;
    final d = _dayDate(i);
    final count = lessons.where((l) => l.day == i).length;
    return GestureDetector(
      onTap: () => setState(() => _day = i),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
        decoration: BoxDecoration(color: sel ? C.green : Colors.white, borderRadius: BorderRadius.circular(13)),
        child: Column(
          children: [
            Text(kDayShort[i], style: tx(11, w: FontWeight.w700, color: sel ? Colors.white : C.greenDark)),
            const SizedBox(height: 3),
            Text('${d.day}', style: tx(13, w: FontWeight.w600, color: sel ? Colors.white : C.ink)),
            const SizedBox(height: 2),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: count > 0 ? (sel ? Colors.white : C.green) : Colors.transparent, shape: BoxShape.circle),
            ),
          ],
        ),
      ),
    );
  }

  Widget _daySummary(List<LessonRow> lessons, int day) {
    final d = _dayDate(day);
    final count = lessons.where((l) => l.day == day).length;
    final today = dayIndex(DateTime.now()) == day;
    return CardBox(
      color: C.lav,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(trDateLong(d), style: tx(17, w: FontWeight.w600))),
              SoftChip(
                text: today ? 'Bugün' : kDayNames[day],
                bg: today ? C.greenBright : Colors.white,
                fg: C.greenDark,
                fontSize: 11,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(count == 0 ? 'Ders planlanmamış' : '$count Ders Saati planlandı', style: tx(13, color: C.sub)),
        ],
      ),
    );
  }

  Widget _lessonCard(LessonRow l) {
    final st = _lessonState(l.day, l.slot);
    final current = st.kind == 1;
    final t = kLessonTimes[l.slot];
    return CardBox(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${t.$1} – ${t.$2}  •  ${l.slot + 1}. Ders', style: tx(12, w: FontWeight.w500, color: C.sub)),
          const SizedBox(height: 6),
          Text(l.subject, style: tx(19, w: FontWeight.w600)),
          if (l.topic.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(l.topic, style: tx(14, color: C.sub)),
          ],
          const SizedBox(height: 9),
          if (current)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                const SoftChip(text: 'Devam Ediyor', bg: C.greenSoft, fg: C.greenDark, fontSize: 11.5),
                if (l.room.isNotEmpty) SoftChip(text: l.room, bg: C.greenSoft, fg: C.greenDark, fontSize: 11.5),
              ],
            )
          else
            Text(
              l.day == dayIndex(DateTime.now()) ? st.label : kDayNames[l.day],
              style: tx(12.5, w: FontWeight.w600, color: C.greenDark),
            ),
          const SizedBox(height: 9),
          Text(
            [if (l.teacherName.isNotEmpty) l.teacherName, if (l.room.isNotEmpty) l.room].join(' • '),
            style: tx(12.5, color: C.sub),
          ),
        ],
      ),
    );
  }

  Widget _weeklyCard(List<LessonRow> lessons) {
    return Column(
      children: spaced([
        for (var i = 0; i < 6; i++)
          GestureDetector(
            onTap: () => setState(() {
              _day = i;
              _mode = 0;
            }),
            child: CardBox(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(color: i == _day ? C.green : C.lav, borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      children: [
                        Text(kDayShort[i], style: tx(10.5, w: FontWeight.w700, color: i == _day ? Colors.white : C.greenDark)),
                        const SizedBox(height: 2),
                        Text('${_dayDate(i).day}', style: tx(13, w: FontWeight.w600, color: i == _day ? Colors.white : C.ink)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(trDateLong(_dayDate(i)), style: tx(15, w: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Text(_daySummaryText(lessons, i), style: tx(12.5, color: C.sub)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: C.sub),
                ],
              ),
            ),
          ),
      ], 10),
    );
  }

  String _daySummaryText(List<LessonRow> lessons, int day) {
    final list = lessons.where((l) => l.day == day).toList()..sort((a, b) => a.slot.compareTo(b.slot));
    if (list.isEmpty) return 'Ders yok';
    final first = kLessonTimes[list.first.slot].$1;
    final subjects = list.map((e) => e.subject).toSet().take(3).join(', ');
    return '${list.length} Ders • $first’te başlar • $subjects';
  }
}

// ===========================================================================
// 3. YOKLAMA DURUMUM (alt sayfa)
// ===========================================================================

class StudentAttendance extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  final VoidCallback onBack;
  const StudentAttendance({super.key, required this.profile, required this.onTab, required this.onBack});

  @override
  State<StudentAttendance> createState() => _StudentAttendanceState();
}

class _StudentAttendanceState extends State<StudentAttendance> {
  late Future<({StudentRow? student, List<AttendanceRow> rows})> _future;
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() => setState(() => _future = _load());

  Future<({StudentRow? student, List<AttendanceRow> rows})> _load() async {
    final s = await Db.fetchStudent(widget.profile.id);
    final r = await Db.fetchStudentAttendance(widget.profile.id);
    return (student: s, rows: r);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBarStudent(
          title: 'Yoklama Durumum',
          subtitle: '${widget.profile.title ?? ''} • HEDEF Özel',
          onBack: widget.onBack,
          onBell: () => showToast(context, 'Yeni bildirim yok'),
        ),
        Expanded(
          child: AsyncSection<({StudentRow? student, List<AttendanceRow> rows})>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              final total = d.rows.length;
              final attended = d.rows.where((r) => r.status == 0).length;
              final absent = d.rows.where((r) => r.status == 1).length;
              final excused = d.rows.where((r) => r.status == 2).length;
              final pct = total == 0 ? 0 : (attended / total * 100).round();
              final records = d.rows
                  .where((r) => _filter == 0 || (_filter == 1 && r.status == 1) || (_filter == 2 && r.status == 2))
                  .toList();
              const limit = 20;
              final remaining = (limit - absent).clamp(0, limit);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Genel Yoklama Durumu', style: tx(19, w: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(
                          '${_termLabel()} • ${d.student?.className ?? widget.profile.title ?? ''} • ${widget.profile.fullName}',
                          style: tx(13, color: C.sub),
                        ),
                        const SizedBox(height: 12),
                        TileRow(children: [
                          StatTile(value: total == 0 ? '–' : '%$pct', label: 'Katılım', bg: C.greenSoft, valueSize: 17),
                          StatTile(
                            value: total == 0 ? 'Kayıt yok' : (pct >= 90 ? 'Mükemmel Düzey' : pct >= 75 ? 'İyi Düzey' : 'Dikkat'),
                            label: '$attended / $total derse katılım',
                            bg: C.greenSoft,
                            valueSize: 14,
                          ),
                        ]),
                        const SizedBox(height: 8),
                        TileRow(children: [
                          StatTile(value: '$total', label: 'Toplam Kayıt', valueSize: 17),
                          StatTile(value: '$attended', label: 'Katıldığım', valueSize: 17),
                        ]),
                        const SizedBox(height: 8),
                        TileRow(children: [
                          StatTile(value: '$absent', label: 'Devamsızlık', bg: C.redSoft, valueColor: C.red, valueSize: 17),
                          StatTile(value: '$excused', label: 'İzinli / Raporlu', valueSize: 17),
                        ]),
                      ],
                    ),
                  ),
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Devamsızlık Hakları ve Limit Bilgisi', style: tx(19, w: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Text(
                          'Mevzuat gereği dönemlik toplam $limit ders devamsızlık hakkınızdan $absent ders kullanılmıştır.',
                          style: tx(13, color: C.sub, h: 1.45),
                        ),
                        const SizedBox(height: 12),
                        TileRow(children: [
                          StatTile(value: '$remaining Ders', label: 'Kalan Yasal Hak', bg: C.lav, valueSize: 16),
                          StatTile(value: '$absent Ders', label: 'Kullanılan Hak', bg: C.redSoft, valueColor: C.red, valueSize: 16),
                        ]),
                        const SizedBox(height: 12),
                        InfoNote(
                          text: remaining > 0
                              ? '$limit ders sınırına $remaining ders kaldı. Devamsızlık durumunda velinize otomatik SMS gönderilir.'
                              : 'Devamsızlık hakkınız doldu. Lütfen sınıf rehber öğretmeninizle görüşün.',
                        ),
                      ],
                    ),
                  ),
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Yoklama Kayıtları', style: tx(19, w: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('En son kayıtlar üstte', style: tx(13, color: C.sub)),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _filterChip('Tümü ($total)', 0),
                            const SizedBox(width: 8),
                            _filterChip('Devamsızlık ($absent)', 1),
                            const SizedBox(width: 8),
                            _filterChip('İzinli ($excused)', 2),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (records.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text('Bu filtrede kayıt yok.', style: tx(13, color: C.sub)),
                          )
                        else
                          for (final r in records) ...[
                            _recordCard(r),
                            if (r != records.last) const SizedBox(height: 10),
                          ],
                      ],
                    ),
                  ),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _studentNav, index: 0, onTap: widget.onTab),
      ],
    );
  }

  Widget _filterChip(String label, int idx) {
    final sel = _filter == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: BoxDecoration(color: sel ? C.greenBright : C.lav, borderRadius: BorderRadius.circular(13)),
          alignment: Alignment.center,
          child: Text(label, textAlign: TextAlign.center, style: tx(11.5, w: FontWeight.w600, color: C.greenDark, h: 1.25)),
        ),
      ),
    );
  }

  Widget _recordCard(AttendanceRow r) {
    final bg = r.status == 0 ? C.greenSoft : r.status == 1 ? C.redSoft : C.lav;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r.topic.isEmpty ? r.subject : '${r.subject} • ${r.topic}', style: tx(14.5, w: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
            [if (r.teacherName.isNotEmpty) r.teacherName, if (r.room.isNotEmpty) r.room].join(' • '),
            style: tx(12.5, color: C.sub),
          ),
          const SizedBox(height: 2),
          Text(trDateLong(r.date), style: tx(12.5, color: C.sub)),
          const SizedBox(height: 7),
          Row(
            children: [
              StatusChip(r.status, fontSize: 12),
              if (r.note.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(child: Text(r.note, style: tx(11.5, color: C.sub), overflow: TextOverflow.ellipsis)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// 4. ETÜT RANDEVUSU (alt sayfa)
// ===========================================================================

class _ApptData {
  final StudentRow? student;
  final List<EtutSlot> slots;
  final List<AppointmentRow> mine;
  const _ApptData(this.student, this.slots, this.mine);
}

class StudentAppointment extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  final VoidCallback onBack;
  const StudentAppointment({super.key, required this.profile, required this.onTab, required this.onBack});

  @override
  State<StudentAppointment> createState() => _StudentAppointmentState();
}

class _StudentAppointmentState extends State<StudentAppointment> {
  late Future<_ApptData> _future;
  String? _selectedSlot;
  final _note = TextEditingController();
  bool _busy = false;

  static const int _quota = 4;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
        _future = _load();
        _selectedSlot = null;
      });

  Future<_ApptData> _load() async {
    final uid = widget.profile.id;
    final student = await Db.fetchStudent(uid);
    final slots = await Db.fetchSlots();
    final mine = await Db.fetchAppointments(studentId: uid);
    return _ApptData(student, slots, mine);
  }

  int _usedThisWeek(List<AppointmentRow> mine) {
    final now = DateTime.now();
    final monday = dateOnly(now).subtract(Duration(days: dayIndex(now)));
    final sunday = monday.add(const Duration(days: 6));
    var used = 0;
    for (final a in mine) {
      final s = a.slot;
      if (s == null || a.status == 'cancelled') continue;
      final d = dateOnly(s.date);
      if (!d.isBefore(monday) && !d.isAfter(sunday)) used++;
    }
    return used;
  }

  Future<void> _book(EtutSlot slot) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await Db.bookSlot(slotId: slot.id, studentId: widget.profile.id, note: _note.text);
      if (!mounted) return;
      _note.clear();
      await showInfoDialog(
        context,
        title: 'Randevun Oluşturuldu',
        body: '${slot.teacherName} • ${trDateLong(slot.date)}\n${slot.timeRange} • ${slot.room}\n\nEtüt saatinden 5 dakika önce etüt odasında ol.',
        action: 'Harika',
      );
      if (mounted) _reload();
    } catch (e) {
      if (!mounted) return;
      await showInfoDialog(context, title: 'Randevu Oluşturulamadı', body: errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(AppointmentRow a) async {
    final ok = await confirmDialog(
      context,
      title: 'Randevuyu İptal Et',
      body: '${a.slot?.teacherName ?? ''} • ${a.slot == null ? '' : trDateLong(a.slot!.date)}\n${a.slot?.timeRange ?? ''}\n\nBu randevuyu iptal etmek istediğine emin misin?',
      confirm: 'İptal Et',
      cancel: 'Vazgeç',
    );
    if (!ok || !mounted) return;
    try {
      await Db.deleteAppointment(a.id);
      if (!mounted) return;
      showToast(context, 'Randevu iptal edildi');
      _reload();
    } catch (e) {
      if (mounted) showToast(context, errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBarStudent(
          title: 'Soru Çözüm Randevusu',
          subtitle: '${widget.profile.title ?? ''} • Birebir Etüt Sistemi',
          onBack: widget.onBack,
          onBell: () => showToast(context, 'Yeni bildirim yok'),
        ),
        Expanded(
          child: AsyncSection<_ApptData>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              final used = _usedThisWeek(d.mine);
              final remaining = (_quota - used).clamp(0, _quota);
              final now = DateTime.now();
              final nowMin = now.hour * 60 + now.minute;
              final today = dateOnly(now);
              final myActiveSlotIds = d.mine.where((a) => a.status != 'cancelled').map((a) => a.slotId).toSet();
              final open = d.slots.where((s) {
                if (!s.isOpen) return false;
                final sd = dateOnly(s.date);
                if (sd.isBefore(today)) return false;
                if (sd == today && _toMin(s.startTime) <= nowMin) return false;
                return true;
              }).toList()
                ..sort((a, b) {
                  final c = a.date.compareTo(b.date);
                  return c != 0 ? c : a.startTime.compareTo(b.startTime);
                });
              final active = d.mine.where((a) => a.status != 'cancelled').toList();
              EtutSlot? selected;
              for (final s in open) {
                if (s.id == _selectedSlot) selected = s;
              }
              final canBook = selected != null && remaining > 0 && !myActiveSlotIds.contains(selected.id) && !_busy;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  _quotaCard(used, remaining),
                  _sectionTitle('1', 'Uygun Etüt Seansları', '${open.length} Seans'),
                  if (open.isEmpty)
                    const EmptyBox(text: 'Şu an uygun etüt seansı yok. Yeni seanslar açıldığında burada görünür.', icon: Icons.event_busy_outlined)
                  else
                    for (final s in open) _slotCard(s, myActiveSlotIds.contains(s.id), remaining),
                  _sectionTitle('2', 'Ön Bilgi', null),
                  CardBox(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Etüte gelirken çözmek istediğin konu / not (isteğe bağlı)'),
                        AppInput(controller: _note, hint: 'Örn: Türev sorularında zorlanıyorum', maxLines: 2),
                      ],
                    ),
                  ),
                  PrimaryButton(
                    label: _busy
                        ? 'Randevu oluşturuluyor…'
                        : remaining == 0
                            ? 'Haftalık Kontenjanın Doldu'
                            : selected == null
                                ? 'Önce Bir Seans Seç'
                                : 'Randevuyu Onayla ve Oluştur',
                    height: 48,
                    onTap: canBook ? () => _book(selected!) : null,
                    bg: canBook ? C.green : C.lav2,
                    fg: canBook ? Colors.white : C.sub,
                  ),
                  _sectionTitle('3', 'Randevularım', '${active.length} Aktif'),
                  if (active.isEmpty)
                    const EmptyBox(text: 'Henüz etüt randevun yok.', icon: Icons.event_note_outlined)
                  else
                    for (final a in active) _appointmentCard(a),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _studentNav, index: 0, onTap: widget.onTab),
      ],
    );
  }

  Widget _quotaCard(int used, int remaining) {
    final ratio = (_quota - used) / _quota;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: Icons.confirmation_number_outlined, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('HAFTALIK KONTENJAN', style: tx(11, w: FontWeight.w600, color: C.sub, ls: 0.4)),
                    const SizedBox(height: 2),
                    Text('Soru Çözüm Hakkı', style: tx(17, w: FontWeight.w600)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: remaining > 0 ? C.greenBright : C.redSoft, borderRadius: BorderRadius.circular(14)),
                child: Column(
                  children: [
                    Text('$used / $_quota', style: tx(13.5, w: FontWeight.w700, color: remaining > 0 ? C.greenDark : C.red)),
                    Text(remaining > 0 ? '$remaining Kalan' : 'Doldu', style: tx(11.5, w: FontWeight.w500, color: remaining > 0 ? C.greenDark : C.red)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: C.lav2,
              valueColor: const AlwaysStoppedAnimation(C.green),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text('Kullanılan: $used randevu', style: tx(12, color: C.sub))),
              Text('Kalan: $remaining randevu', style: tx(12, w: FontWeight.w600, color: C.greenDark)),
            ],
          ),
          const SizedBox(height: 12),
          const InfoNote(
            text: 'Her öğrenci haftada en fazla 4 birebir etüt alabilir. Haklar her Pazartesi sıfırlanır. Kontenjan doluysa veya seans kapalıysa randevu alınamaz.',
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String no, String title, String? right) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          StepDot(text: no),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: tx(17, w: FontWeight.w600))),
          if (right != null)
            Flexible(
              child: Text(right, textAlign: TextAlign.right, style: tx(12, w: FontWeight.w500, color: C.greenDark)),
            ),
        ],
      ),
    );
  }

  Widget _slotCard(EtutSlot s, bool alreadyBooked, int remaining) {
    final sel = s.id == _selectedSlot && !alreadyBooked;
    final full = s.remaining <= 0;
    final disabled = alreadyBooked || full;
    return Material(
      color: alreadyBooked ? C.greenSoft : (full ? C.redSoft : Colors.white),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: disabled ? () => showToast(context, alreadyBooked ? 'Bu seansta randevun var' : 'Bu seansın kontenjanı dolu') : () => setState(() => _selectedSlot = s.id),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: sel ? C.green : Colors.transparent, width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                    decoration: BoxDecoration(color: sel ? C.green : C.lav, borderRadius: BorderRadius.circular(10)),
                    child: Column(
                      children: [
                        Text('${s.date.day}', style: tx(15, w: FontWeight.w700, color: sel ? Colors.white : C.ink)),
                        Text(_monthsShort[s.date.month - 1], style: tx(10, w: FontWeight.w600, color: sel ? Colors.white : C.sub)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.teacherName, style: tx(15.5, w: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('${trDateLong(s.date)} • ${s.timeRange}', style: tx(12.5, color: C.sub)),
                        if (s.topic.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(s.topic, style: tx(12.5, color: C.greenDark, w: FontWeight.w500), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ],
                        const SizedBox(height: 4),
                        Text([if (s.room.isNotEmpty) s.room, 'Kontenjan ${s.booked}/${s.capacity}'].join(' • '), style: tx(12, color: C.sub)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (alreadyBooked)
                    const SoftChip(text: 'Randevun Var', bg: C.greenBright, fg: C.greenDark, fontSize: 11, icon: Icons.check_circle_rounded)
                  else if (full && remaining > 0)
                    const SoftChip(text: 'Dolu', bg: C.red, fg: Colors.white, fontSize: 11)
                  else if (sel)
                    const Icon(Icons.check_circle_rounded, color: C.green, size: 22)
                  else
                    const Icon(Icons.radio_button_unchecked_rounded, color: C.sub, size: 22),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _appointmentCard(AppointmentRow a) {
    final s = a.slot;
    return CardBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: Icons.event_available_rounded, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s == null ? 'Etüt Seansı' : '${s.teacherName} • ${s.topic.isEmpty ? 'Birebir Etüt' : s.topic}', style: tx(14.5, w: FontWeight.w600)),
                    const SizedBox(height: 3),
                    if (s != null) Text('${trDateLong(s.date)} • ${s.timeRange}', style: tx(12.5, color: C.sub)),
                    if (s != null && s.room.isNotEmpty) Text(s.room, style: tx(12.5, color: C.sub)),
                  ],
                ),
              ),
              SoftChip(
                text: a.statusText,
                bg: a.status == 'completed' ? C.lav : C.greenSoft,
                fg: a.status == 'completed' ? C.sub : C.greenDark,
                fontSize: 11,
              ),
            ],
          ),
          if (s != null && s.date.isAfter(DateTime.now())) ...[
            const SizedBox(height: 10),
            PrimaryButton(label: 'Randevuyu İptal Et', bg: C.redSoft, fg: C.red, height: 40, onTap: () => _cancel(a)),
          ],
        ],
      ),
    );
  }
}

// ===========================================================================
// 5. DENEMELER
// ===========================================================================

class StudentExams extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const StudentExams({super.key, required this.profile, required this.onTab});

  @override
  State<StudentExams> createState() => _StudentExamsState();
}

class _StudentExamsState extends State<StudentExams> {
  late Future<({List<ExamRow> exams, List<ResultRow> results})> _future;
  int _mode = 0;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() => setState(() => _future = _load());

  Future<({List<ExamRow> exams, List<ResultRow> results})> _load() async {
    final exams = await Db.fetchExams();
    final results = await Db.fetchResults(widget.profile.id);
    return (exams: exams, results: results);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBarStudent(title: 'Denemeler', onBell: () => showToast(context, 'Yeni bildirim yok'), onAvatar: () => widget.onTab(4)),
        Expanded(
          child: AsyncSection<({List<ExamRow> exams, List<ResultRow> results})>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              final byExam = {for (final r in d.results) r.examId: r};
              final list = d.exams.where((e) => _mode == 0 ? !e.isDone : e.isDone).toList()
                ..sort((a, b) => _mode == 0 ? a.examDate.compareTo(b.examDate) : b.examDate.compareTo(a.examDate));
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  SegToggle(
                    items: [
                      SegItem('Yaklaşan (${d.exams.where((e) => !e.isDone).length})', icon: Icons.upcoming_outlined),
                      SegItem('Geçmiş (${d.exams.where((e) => e.isDone).length})', icon: Icons.history_rounded),
                    ],
                    selected: _mode,
                    onChanged: (i) => setState(() => _mode = i),
                  ),
                  if (list.isEmpty)
                    EmptyBox(
                      text: _mode == 0 ? 'Yaklaşan deneme yok.' : 'Geçmiş deneme yok.',
                      icon: Icons.event_note_outlined,
                    )
                  else
                    for (final e in list) _examCard(e, byExam[e.id]),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _studentNav, index: 2, onTap: widget.onTab),
      ],
    );
  }

  Widget _examCard(ExamRow e, ResultRow? result) {
    final up = !e.isDone;
    final days = e.daysFromToday;
    return CardBox(
      color: up && days >= 0 && days <= 2 ? C.redSoft : Colors.white,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(e.title, style: tx(18, w: FontWeight.w600))),
              const SizedBox(width: 8),
              if (up)
                SoftChip(
                  text: _examCountdown(days),
                  bg: days <= 2 ? C.red : C.lav,
                  fg: days <= 2 ? Colors.white : C.greenDark,
                  fontSize: 10.5,
                  w: FontWeight.w700,
                )
              else
                const SoftChip(text: 'Yapıldı', bg: C.lav, fg: C.sub, fontSize: 11),
            ],
          ),
          const SizedBox(height: 4),
          Text(e.examType, style: tx(12.5, w: FontWeight.w500, color: C.greenDark)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _meta(Icons.calendar_today_outlined, '${trDateLong(e.examDate)} • ${e.startTime}'),
              _meta(Icons.apartment_rounded, e.location),
              _meta(Icons.timer_outlined, '${e.durationMin} dk'),
            ],
          ),
          if (result != null) ...[
            const SizedBox(height: 12),
            TileRow(children: [
              StatTile(value: result.net.toStringAsFixed(2), label: 'Net', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 16),
              StatTile(value: result.score == null ? '–' : result.score!.toStringAsFixed(1), label: 'Puan', bg: C.lav, valueSize: 16),
              StatTile(value: result.rank == null ? '–' : '${result.rank}', label: 'Sıra', bg: C.lav, valueSize: 16),
            ]),
          ] else if (!up) ...[
            const SizedBox(height: 10),
            Text('Sonuç henüz açıklanmadı.', style: tx(12.5, color: C.sub)),
          ],
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: C.sub),
        const SizedBox(width: 4),
        Text(text, style: tx(12.5, color: C.sub)),
      ],
    );
  }
}

// ===========================================================================
// 6. SONUÇLAR
// ===========================================================================

class StudentResults extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const StudentResults({super.key, required this.profile, required this.onTab});

  @override
  State<StudentResults> createState() => _StudentResultsState();
}

class _StudentResultsState extends State<StudentResults> {
  late Future<List<ResultRow>> _future;

  @override
  void initState() {
    super.initState();
    _future = Db.fetchResults(widget.profile.id);
  }

  void _reload() => setState(() => _future = Db.fetchResults(widget.profile.id));

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBarStudent(title: 'Sonuçlar', onBell: () => showToast(context, 'Yeni bildirim yok'), onAvatar: () => widget.onTab(4)),
        Expanded(
          child: AsyncSection<List<ResultRow>>(
            future: _future,
            onRetry: _reload,
            builder: (rows) {
              if (rows.isEmpty) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                  children: const [EmptyBox(text: 'Henüz açıklanmış deneme sonucun yok.', icon: Icons.bar_chart_rounded)],
                );
              }
              final latest = rows.last;
              final best = rows.reduce((a, b) => a.net >= b.net ? a : b);
              final avg = rows.map((r) => r.net).reduce((a, b) => a + b) / rows.length;
              final maxNet = rows.map((r) => r.net).reduce((a, b) => a > b ? a : b);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SON SONUÇ', style: tx(11.5, w: FontWeight.w700, color: C.greenDark, ls: 0.3)),
                        const SizedBox(height: 6),
                        Text(latest.examTitle, style: tx(19, w: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(trDateLong(latest.examDate), style: tx(13, color: C.sub)),
                        const SizedBox(height: 12),
                        TileRow(children: [
                          StatTile(value: latest.net.toStringAsFixed(2), label: 'Toplam Net', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 18),
                          StatTile(value: latest.score == null ? '–' : latest.score!.toStringAsFixed(1), label: 'Puan', bg: C.lav, valueSize: 18),
                          StatTile(value: latest.rank == null ? '–' : '${latest.rank}', label: 'Kurum Derecesi', bg: C.lav, valueSize: 16),
                        ]),
                      ],
                    ),
                  ),
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Net Gelişimi', style: tx(17, w: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('Deneme bazında toplam net', style: tx(12.5, color: C.sub)),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 150,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final r in rows) ...[
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text(r.net.toStringAsFixed(1), style: tx(11.5, w: FontWeight.w700, color: C.greenDark)),
                                      const SizedBox(height: 5),
                                      Container(
                                        height: (maxNet <= 0 ? 0 : (r.net / maxNet) * 96).clamp(8, 96).toDouble(),
                                        decoration: BoxDecoration(
                                          color: r == latest ? C.green : C.greenBright,
                                          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        r.examTitle.replaceAll(RegExp(r'[^0-9]'), ' ').trim().split(' ').last,
                                        style: tx(10.5, w: FontWeight.w600, color: C.sub),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        TileRow(children: [
                          StatTile(value: avg.toStringAsFixed(2), label: 'Ortalama Net', bg: C.lav, valueSize: 16),
                          StatTile(value: best.net.toStringAsFixed(2), label: 'En İyi Net', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 16),
                        ]),
                      ],
                    ),
                  ),
                  HeadRow('Tüm Sonuçlar', trailing: Text('${rows.length} Deneme', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
                  for (var i = rows.length - 1; i >= 0; i--) _resultCard(rows[i], i > 0 ? rows[i - 1] : null),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _studentNav, index: 3, onTap: widget.onTab),
      ],
    );
  }

  Widget _resultCard(ResultRow r, ResultRow? prev) {
    final diff = prev == null ? null : r.net - prev.net;
    return CardBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.examTitle, style: tx(15.5, w: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(trDateLong(r.examDate), style: tx(12.5, color: C.sub)),
                  ],
                ),
              ),
              if (diff != null)
                SoftChip(
                  text: '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)} Net',
                  bg: diff >= 0 ? C.greenSoft : C.redSoft,
                  fg: diff >= 0 ? C.greenDark : C.red,
                  fontSize: 11,
                  icon: diff >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                ),
            ],
          ),
          const SizedBox(height: 10),
          TileRow(children: [
            StatTile(value: r.net.toStringAsFixed(2), label: 'Net', bg: C.lav, valueColor: C.greenDark, valueSize: 16),
            StatTile(value: r.score == null ? '–' : r.score!.toStringAsFixed(1), label: 'Puan', bg: C.lav, valueSize: 16),
            StatTile(value: r.rank == null ? '–' : '${r.rank}', label: 'Kurum Sırası', bg: C.lav, valueSize: 16),
          ]),
        ],
      ),
    );
  }
}

// ===========================================================================
// 7. PROFİL
// ===========================================================================

class StudentProfile extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  final VoidCallback onOpenAppointment;
  final VoidCallback onLogout;
  const StudentProfile({
    super.key,
    required this.profile,
    required this.onTab,
    required this.onOpenAppointment,
    required this.onLogout,
  });

  @override
  State<StudentProfile> createState() => _StudentProfileState();
}

class _StudentProfileState extends State<StudentProfile> {
  late Future<StudentRow?> _future;

  @override
  void initState() {
    super.initState();
    _future = Db.fetchStudent(widget.profile.id);
  }

  void _reload() => setState(() => _future = Db.fetchStudent(widget.profile.id));

  Future<void> _logout() async {
    final ok = await confirmDialog(context, title: 'Çıkış Yap', body: 'Hesabından çıkmak istediğine emin misin?', confirm: 'Çıkış Yap');
    if (ok) widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Column(
      children: [
        TopBarStudent(title: 'Profil', onBell: () => showToast(context, 'Yeni bildirim yok'), onAvatar: () => widget.onTab(4)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
            children: spaced([
              CardBox(
                color: C.greenSoft,
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(kStudentAvatar, width: 78, height: 78, fit: BoxFit.cover),
                    ),
                    const SizedBox(height: 10),
                    Text(p.fullName, style: tx(19, w: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text(p.title ?? 'Öğrenci', style: tx(13, w: FontWeight.w500, color: C.greenDark)),
                    const SizedBox(height: 3),
                    Text(p.email, style: tx(12.5, color: C.sub)),
                  ],
                ),
              ),
              AsyncSection<StudentRow?>(
                future: _future,
                onRetry: _reload,
                builder: (s) => Column(
                  children: spaced([
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Öğrenci Bilgileri', style: tx(17, w: FontWeight.w600)),
                          const SizedBox(height: 10),
                          _row('Öğrenci No', s?.studentNo ?? '–'),
                          _row('Sınıf', s?.className.isNotEmpty == true ? s!.className : '–'),
                          _row('Alan / Sınav Türü', s?.examType ?? '–'),
                          _row('Paket', s?.package ?? '–'),
                          _row('Danışman', s?.advisorName ?? '–'),
                        ],
                      ),
                    ),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Veli Bilgileri', style: tx(17, w: FontWeight.w600)),
                          const SizedBox(height: 10),
                          _row('Veli Adı', s?.parentName ?? '–'),
                          _row('Veli Telefonu', s?.parentPhone ?? '–'),
                          _row('İletişim', p.phone ?? '–'),
                        ],
                      ),
                    ),
                  ], 12),
                ),
              ),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Hızlı İşlemler', style: tx(17, w: FontWeight.w600)),
                    const SizedBox(height: 10),
                    PrimaryButton(label: 'Etüt Randevusu Al', icon: Icons.school_outlined, bg: C.greenSoft, fg: C.greenDark, onTap: widget.onOpenAppointment),
                    const SizedBox(height: 8),
                    PrimaryButton(label: 'Çıkış Yap', icon: Icons.logout_rounded, bg: C.redSoft, fg: C.red, onTap: _logout),
                  ],
                ),
              ),
              Center(child: Text('Hedef Akademi Mobil Portal • v1.0', style: tx(11.5, color: C.sub))),
            ], 12),
          ),
        ),
        PortalNav(items: _studentNav, index: 4, onTap: widget.onTab),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: tx(12.5, color: C.sub))),
          Expanded(child: Text(value, style: tx(13.5, w: FontWeight.w500))),
        ],
      ),
    );
  }
}
