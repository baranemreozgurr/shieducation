import 'package:flutter/material.dart';

import '../format.dart';
import '../services/db.dart';
import '../services/models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';

// ===========================================================================
// ÖĞRETMEN PORTALI (veriler Supabase'den gelir)
// ===========================================================================

const _teacherNav = [
  NavItem(Icons.home_outlined, 'Ana Sayfa'),
  NavItem(Icons.calendar_today_outlined, 'Programım'),
  NavItem(Icons.fact_check_outlined, 'Yoklama'),
  NavItem(Icons.school_outlined, 'Etütler'),
  NavItem(Icons.person_outline_rounded, 'Profil'),
];

const _monthsShort = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

class TeacherApp extends StatefulWidget {
  final Profile profile;
  final VoidCallback onLogout;
  const TeacherApp({super.key, required this.profile, required this.onLogout});

  @override
  State<TeacherApp> createState() => _TeacherAppState();
}

class _TeacherAppState extends State<TeacherApp> {
  int _tab = 0;
  int _rev = 0;

  void _switchTab(int i) => setState(() {
        _tab = i;
        _rev++;
      });

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final pages = <Widget>[
      TeacherHome(key: ValueKey('th-$_rev'), profile: p, onTab: _switchTab),
      TeacherProgram(key: ValueKey('tp-$_rev'), profile: p, onTab: _switchTab),
      TeacherAttendance(key: ValueKey('ta-$_rev'), profile: p, onTab: _switchTab),
      TeacherEtut(key: ValueKey('te-$_rev'), profile: p, onTab: _switchTab),
      TeacherProfile(key: ValueKey('tpr-$_rev'), profile: p, onTab: _switchTab, onLogout: widget.onLogout),
    ];
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(child: PhoneFrame(child: pages[_tab])),
    );
  }
}

// ===========================================================================
// 1. ANA SAYFA
// ===========================================================================

class _TData {
  final TeacherRow? teacher;
  final List<LessonRow> lessons;
  final List<AppointmentRow> appointments;
  final List<StudentRow> students;
  const _TData(this.teacher, this.lessons, this.appointments, this.students);
}

class TeacherHome extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const TeacherHome({super.key, required this.profile, required this.onTab});

  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  late Future<_TData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() => setState(() => _future = _load());

  Future<_TData> _load() async {
    final uid = widget.profile.id;
    final teacher = await Db.fetchTeacher(uid);
    final lessons = await Db.fetchLessons(teacherId: uid);
    final appts = await Db.fetchAppointments();
    final classIds = lessons.map((l) => l.classId).toSet();
    final all = await Db.fetchStudents();
    final students = all.where((s) => s.classId != null && classIds.contains(s.classId)).toList();
    return _TData(teacher, lessons, appts, students);
  }

  Future<void> _showStudents(_TData d) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Öğrencilerim (${d.students.length})', style: tx(18, w: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('Dersine girdiğin sınıflardaki öğrenciler', style: tx(12.5, color: C.sub)),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: d.students.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text('Sınıflarında kayıtlı öğrenci yok.', style: tx(13, color: C.sub)),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: d.students.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final s = d.students[i];
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(13)),
                            child: Row(
                              children: [
                                InitialsBadge(text: initialsOf(s.fullName), size: 34),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.fullName, style: tx(14, w: FontWeight.w600)),
                                      Text('${s.className} • No: ${s.studentNo}', style: tx(12, color: C.sub)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(label: 'Kapat', onTap: () => Navigator.of(ctx).pop()),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Column(
      children: [
        TopBarStaff(
          badge: 'ÖĞRETMEN',
          subtitle: p.title ?? 'Öğretmen',
          onBell: () => showToast(context, 'Yeni bildirim yok'),
          onAvatar: () => widget.onTab(4),
        ),
        Expanded(
          child: AsyncSection<_TData>(
            future: _future,
            onRetry: _reload,
            builder: (d) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
              children: spaced([
                _greetingCard(d),
                _stats(d),
                _quickActions(d),
                _todayFlow(d),
                _appointments(d),
              ], 12),
            ),
          ),
        ),
        PortalNav(items: _teacherNav, index: 0, onTap: widget.onTab),
      ],
    );
  }

  List<LessonRow> _todays(List<LessonRow> lessons) {
    final idx = dayIndex(DateTime.now());
    return lessons.where((l) => l.day == idx).toList()..sort((a, b) => a.slot.compareTo(b.slot));
  }

  Widget _greetingCard(_TData d) {
    final p = widget.profile;
    final first = p.fullName.trim().split(RegExp(r'\s+')).first;
    final now = DateTime.now();
    final todays = _todays(d.lessons);
    return CardBox(
      color: C.greenSoft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipOval(child: Image.asset(kTeacherAvatar, width: 50, height: 50, fit: BoxFit.cover)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${greetingForHour(now.hour)}, $first Hocam 👋', style: tx(18, w: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(d.teacher?.title ?? p.title ?? 'Öğretmen', style: tx(13.5, w: FontWeight.w500, color: C.greenDark)),
                const SizedBox(height: 2),
                Text('${trDateLong(now)} • Bugün ${todays.length} ders', style: tx(12.5, color: C.sub)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stats(_TData d) {
    final todays = _todays(d.lessons).length;
    final activeAppts = d.appointments.where((a) => a.status == 'confirmed' || a.status == 'pending').length;
    final doneAppts = d.appointments.where((a) => a.status == 'completed').length;
    return Column(
      children: [
        TileRow(children: [
          StatTile(value: '$todays', label: 'Bugünkü Ders', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 18),
          StatTile(value: '${d.lessons.length}', label: 'Haftalık Ders', bg: C.lav, valueColor: C.ink, valueSize: 18),
          StatTile(value: '${d.students.length}', label: 'Öğrencim', bg: C.lav, valueColor: C.ink, valueSize: 18),
        ]),
        const SizedBox(height: 8),
        TileRow(children: [
          StatTile(value: '$activeAppts', label: 'Aktif Etüt\nRandevusu', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 16),
          StatTile(value: '$doneAppts', label: 'Tamamlanan\nEtüt', bg: C.lav, valueColor: C.ink, valueSize: 16),
          StatTile(value: '${d.appointments.length}', label: 'Toplam\nRandevu', bg: C.lav, valueColor: C.ink, valueSize: 16),
        ]),
      ],
    );
  }

  Widget _quickActions(_TData d) {
    Widget tile(IconData icon, String label, VoidCallback onTap) {
      return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTile(icon: icon, size: 40),
                const SizedBox(height: 7),
                Text(label, textAlign: TextAlign.center, style: tx(12, w: FontWeight.w600, h: 1.2)),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        HeadRow('Hızlı İşlemler', trailing: Text('4 Modül', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: tile(Icons.fact_check_outlined, 'Yoklama\nAl', () => widget.onTab(2))),
            const SizedBox(width: 10),
            Expanded(child: tile(Icons.calendar_month_outlined, 'Programım', () => widget.onTab(1))),
            const SizedBox(width: 10),
            Expanded(child: tile(Icons.school_outlined, 'Etütler', () => widget.onTab(3))),
            const SizedBox(width: 10),
            Expanded(child: tile(Icons.groups_outlined, 'Öğrenciler', () => _showStudents(d))),
          ],
        ),
      ],
    );
  }

  Widget _todayFlow(_TData d) {
    final todays = _todays(d.lessons);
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
          const EmptyBox(text: 'Bugün dersin yok. Etüt seanslarını kontrol edebilirsin.', icon: Icons.free_breakfast_outlined)
        else
          for (final l in todays) ...[
            _lessonTile(l, today: true),
            if (l != todays.last) const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _lessonTile(LessonRow l, {bool today = false}) {
    final st = lessonState(l.day, l.slot);
    final active = st.kind == 1;
    final t = kLessonTimes[l.slot];
    final timeBg = active ? C.greenDark : C.lav;
    final timeFg = active ? Colors.white : C.ink;
    return CardBox(
      padding: const EdgeInsets.all(12),
      color: active ? C.greenSoft : Colors.white,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                Text(
                  l.topic.isEmpty ? l.subject : '${l.subject} • ${l.topic}',
                  style: tx(14.5, w: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SoftChip(text: l.className, bg: C.lav, fg: C.greenDark, fontSize: 11, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                    if (l.room.isNotEmpty) Text(l.room, style: tx(12, color: C.sub)),
                    Text('${l.capacity} kişilik', style: tx(12, color: C.sub)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (today)
            st.kind == 0
                ? const SoftChip(text: 'Tamamlandı', bg: C.greenSoft, fg: C.greenDark, fontSize: 11, icon: Icons.circle)
                : st.kind == 1
                    ? const SoftChip(text: 'Şu An', bg: C.greenDark, fg: Colors.white, fontSize: 11)
                    : SoftChip(text: st.label, bg: C.lav, fg: C.sub2, fontSize: 11, icon: Icons.alarm_rounded)
          else
            SoftChip(text: kDayNames[l.day], bg: C.lav, fg: C.sub2, fontSize: 11),
        ],
      ),
    );
  }

  Widget _appointments(_TData d) {
    final now = DateTime.now();
    final today = dateOnly(now);
    final upcoming = d.appointments
        .where((a) => (a.status == 'confirmed' || a.status == 'pending') && a.slot != null && !dateOnly(a.slot!.date).isBefore(today))
        .toList()
      ..sort((a, b) {
        final c = a.slot!.date.compareTo(b.slot!.date);
        return c != 0 ? c : a.slot!.startTime.compareTo(b.slot!.startTime);
      });
    return Column(
      children: [
        HeadRow(
          'Etüt Randevularım',
          trailing: GestureDetector(
            onTap: () => widget.onTab(3),
            child: Text('Tümü →', style: tx(12.5, w: FontWeight.w600, color: C.greenDark)),
          ),
        ),
        const SizedBox(height: 10),
        if (upcoming.isEmpty)
          const EmptyBox(text: 'Yaklaşan etüt randevun yok.', icon: Icons.event_available_outlined)
        else
          for (final a in upcoming.take(4)) ...[
            CardBox(
              padding: const EdgeInsets.all(13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InitialsBadge(text: initialsOf(a.studentName), size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.studentName.isEmpty ? 'Öğrenci' : a.studentName, style: tx(14.5, w: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('${trDateLong(a.slot!.date)} • ${a.slot!.timeRange}', style: tx(12.5, color: C.sub)),
                        const SizedBox(height: 2),
                        Text(
                          [if (a.slot!.topic.isNotEmpty) a.slot!.topic, if (a.slot!.room.isNotEmpty) a.slot!.room].join(' • '),
                          style: tx(12, color: C.greenDark, w: FontWeight.w500),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  SoftChip(text: a.statusText, bg: a.status == 'pending' ? C.redSoft : C.greenSoft, fg: a.status == 'pending' ? C.red : C.greenDark, fontSize: 11),
                ],
              ),
            ),
            if (a != upcoming.take(4).last) const SizedBox(height: 10),
          ],
      ],
    );
  }
}

// ===========================================================================
// 2. PROGRAMIM
// ===========================================================================

class TeacherProgram extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const TeacherProgram({super.key, required this.profile, required this.onTab});

  @override
  State<TeacherProgram> createState() => _TeacherProgramState();
}

class _TeacherProgramState extends State<TeacherProgram> {
  late Future<List<LessonRow>> _future;
  int _mode = 0;
  int _day = dayIndex(DateTime.now()).clamp(0, 5);

  @override
  void initState() {
    super.initState();
    _future = Db.fetchLessons(teacherId: widget.profile.id);
  }

  void _reload() => setState(() => _future = Db.fetchLessons(teacherId: widget.profile.id));

  DateTime _dayDate(int idx) {
    final today = DateTime.now();
    return dateOnly(today).subtract(Duration(days: dayIndex(today))).add(Duration(days: idx));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBarStaff(
          badge: 'ÖĞRETMEN',
          subtitle: 'Haftalık Ders Programım',
          onBell: () => showToast(context, 'Yeni bildirim yok'),
          onAvatar: () => widget.onTab(4),
        ),
        Expanded(
          child: AsyncSection<List<LessonRow>>(
            future: _future,
            onRetry: _reload,
            builder: (lessons) {
              final dayLessons = lessons.where((l) => l.day == _day).toList()..sort((a, b) => a.slot.compareTo(b.slot));
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  SegToggle(
                    items: const [
                      SegItem('Günlük Akış', icon: Icons.view_stream_outlined),
                      SegItem('Haftalık Tablo', icon: Icons.calendar_view_week_outlined),
                    ],
                    selected: _mode,
                    onChanged: (i) => setState(() => _mode = i),
                  ),
                  if (_mode == 0) ...[
                    _weekCard(lessons),
                    CardBox(
                      color: C.lav,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(trDateLong(_dayDate(_day)), style: tx(17, w: FontWeight.w600))),
                              SoftChip(
                                text: _day == dayIndex(DateTime.now()).clamp(0, 5) ? 'Bugün' : kDayNames[_day],
                                bg: _day == dayIndex(DateTime.now()).clamp(0, 5) ? C.greenBright : Colors.white,
                                fg: C.greenDark,
                                fontSize: 11,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(dayLessons.isEmpty ? 'Dersin yok' : '${dayLessons.length} Ders Saati • ${dayLessons.map((e) => e.className).toSet().length} farklı sınıf', style: tx(13, color: C.sub)),
                        ],
                      ),
                    ),
                    if (dayLessons.isEmpty)
                      const EmptyBox(text: 'Bu gün planlanmış dersin yok.', icon: Icons.free_breakfast_outlined)
                    else
                      for (final l in dayLessons) _lessonCard(l),
                  ] else
                    _weeklyCard(lessons),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _teacherNav, index: 1, onTap: widget.onTab),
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
          Text('${kMonths[monday.month - 1].toUpperCase()} ${monday.year}', style: tx(11.5, w: FontWeight.w600, color: C.sub, ls: 0.3)),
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

  Widget _lessonCard(LessonRow l) {
    final st = lessonState(l.day, l.slot);
    final current = st.kind == 1;
    final t = kLessonTimes[l.slot];
    return CardBox(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('${t.$1} – ${t.$2}  •  ${l.slot + 1}. Ders', style: tx(12, w: FontWeight.w500, color: C.sub))),
              if (current) const SoftChip(text: 'Devam Ediyor', bg: C.greenSoft, fg: C.greenDark, fontSize: 11),
            ],
          ),
          const SizedBox(height: 6),
          Text(l.subject, style: tx(19, w: FontWeight.w600)),
          if (l.topic.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(l.topic, style: tx(14, color: C.sub)),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SoftChip(text: l.className, bg: C.lav, fg: C.greenDark, fontSize: 11.5),
              if (l.room.isNotEmpty) SoftChip(text: l.room, bg: C.lav, fg: C.sub, fontSize: 11.5),
              Text('${l.capacity} kişilik', style: tx(12, color: C.sub)),
            ],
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
    final classes = list.map((e) => e.className).toSet().join(', ');
    return '${list.length} Ders • $first’te başlar • $classes';
  }
}

// ===========================================================================
// 3. YOKLAMA
// ===========================================================================

class TeacherAttendance extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const TeacherAttendance({super.key, required this.profile, required this.onTab});

  @override
  State<TeacherAttendance> createState() => _TeacherAttendanceState();
}

class _TeacherAttendanceState extends State<TeacherAttendance> {
  List<LessonRow> _lessons = [];
  LessonRow? _lesson;
  DateTime _date = dateOnly(DateTime.now());
  List<StudentRow> _students = [];
  Map<String, int> _statuses = {};
  Set<String> _savedIds = {};
  bool _loading = true;
  bool _loadingRoster = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lessons = await Db.fetchLessons(teacherId: widget.profile.id);
      final allStudents = await Db.fetchStudents();
      if (!mounted) return;
      final classIdsWithStudents = allStudents.map((s) => s.classId).whereType<String>().toSet();
      LessonRow? pick;
      final idx = dayIndex(DateTime.now());
      // Önce bugünkü ve öğrencisi olan bir ders, sonra öğrencisi olan herhangi bir ders.
      for (final l in lessons) {
        if (l.day == idx && classIdsWithStudents.contains(l.classId)) {
          pick = l;
          break;
        }
      }
      if (pick == null) {
        for (final l in lessons) {
          if (classIdsWithStudents.contains(l.classId)) {
            pick = l;
            break;
          }
        }
      }
      pick ??= lessons.isEmpty ? null : lessons.first;
      setState(() {
        _lessons = lessons;
        _lesson = pick;
        _loading = false;
      });
      if (pick != null) await _loadRoster();
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = errorText(e);
        });
      }
    }
  }

  Future<void> _loadRoster() async {
    final lesson = _lesson;
    if (lesson == null) return;
    setState(() => _loadingRoster = true);
    try {
      final students = await Db.fetchStudents(classId: lesson.classId);
      final existing = await Db.fetchLessonAttendance(lesson.id, isoDate(_date));
      if (!mounted) return;
      setState(() {
        _students = students;
        _savedIds = existing.keys.toSet();
        _statuses = {for (final s in students) s.id: existing[s.id] ?? 0};
        _loadingRoster = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingRoster = false);
      showToast(context, errorText(e));
    }
  }

  Future<void> _save() async {
    final lesson = _lesson;
    if (lesson == null || _students.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await Db.saveAttendance(lessonId: lesson.id, date: isoDate(_date), statuses: _statuses);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _savedIds = _statuses.keys.toSet();
      });
      showToast(context, 'Yoklama kaydedildi (${_students.length} öğrenci)');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await showInfoDialog(context, title: 'Yoklama Kaydedilemedi', body: errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBarStaff(
          badge: 'ÖĞRETMEN',
          subtitle: 'Yoklama Al',
          onBell: () => showToast(context, 'Yeni bildirim yok'),
          onAvatar: () => widget.onTab(4),
        ),
        Expanded(child: _content()),
        PortalNav(items: _teacherNav, index: 2, onTap: widget.onTab),
      ],
    );
  }

  Widget _content() {
    if (_loading) return const LoadingBox(label: 'Dersler yükleniyor…');
    if (_error != null) return Padding(padding: const EdgeInsets.all(16), child: ErrorBox(message: _error!, onRetry: _init));
    if (_lessons.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: EmptyBox(text: 'Sana atanmış ders yok. Yönetici programda ders atadığında burada görünür.', icon: Icons.event_busy_outlined),
      );
    }
    final lesson = _lesson!;
    final attended = _statuses.values.where((v) => v == 0).length;
    final absent = _statuses.values.where((v) => v == 1).length;
    final excused = _statuses.values.where((v) => v == 2).length;
    final isSaved = _students.isNotEmpty && _students.every((s) => _savedIds.contains(s.id));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
      children: spaced([
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FieldLabel('Ders Seç', required: true),
              AppDropdown<LessonRow>(
                value: lesson,
                items: _lessons,
                label: (l) => '${kDayNames[l.day]} ${l.timeRange} • ${l.className} • ${l.subject}',
                onChanged: (l) {
                  setState(() => _lesson = l);
                  _loadRoster();
                },
              ),
              const SizedBox(height: 12),
              const FieldLabel('Tarih'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(12)),
                child: DateStepper(
                  date: _date,
                  onChanged: (d) {
                    setState(() => _date = dateOnly(d));
                    _loadRoster();
                  },
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${lesson.subject}${lesson.topic.isEmpty ? '' : ' • ${lesson.topic}'} • ${lesson.room.isEmpty ? 'Derslik yok' : lesson.room}',
                style: tx(12.5, color: C.sub, w: FontWeight.w500),
              ),
            ],
          ),
        ),
        if (_loadingRoster)
          const LoadingBox(label: 'Öğrenci listesi yükleniyor…')
        else if (_students.isEmpty)
          const EmptyBox(text: 'Bu sınıfta kayıtlı öğrenci yok.', icon: Icons.group_off_outlined)
        else ...[
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('${lesson.className} • ${_students.length} Öğrenci', style: tx(16, w: FontWeight.w600))),
                    SoftChip(
                      text: isSaved ? 'Kayıtlı' : 'Kaydedilmedi',
                      bg: isSaved ? C.greenSoft : C.redSoft,
                      fg: isSaved ? C.greenDark : C.red,
                      fontSize: 11,
                      icon: isSaved ? Icons.check_circle_rounded : Icons.edit_note_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TileRow(children: [
                  StatTile(value: '$attended', label: 'Katıldı', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 17),
                  StatTile(value: '$absent', label: 'Devamsız', bg: C.redSoft, valueColor: C.red, valueSize: 17),
                  StatTile(value: '$excused', label: 'İzinli', bg: C.blueSoft, valueColor: C.blue, valueSize: 17),
                ]),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Tümünü Katıldı Yap',
                        bg: C.lav,
                        fg: C.greenDark,
                        height: 42,
                        onTap: () => setState(() => _statuses = {for (final s in _students) s.id: 0}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Tümünü Devamsız Yap',
                        bg: C.redSoft,
                        fg: C.red,
                        height: 42,
                        onTap: () => setState(() => _statuses = {for (final s in _students) s.id: 1}),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          for (final s in _students) _studentCard(s),
          PrimaryButton(
            label: _saving ? 'Kaydediliyor…' : 'Yoklamayı Kaydet',
            height: 48,
            onTap: _saving ? null : _save,
            bg: _saving ? C.lav2 : C.green,
            fg: _saving ? C.sub : Colors.white,
            icon: Icons.save_outlined,
          ),
          const InfoNote(
            text: 'Yoklama kaydedildiğinde öğrencinin velisine devamsızlık bildirimi için kayıt oluşur. Aynı gün tekrar kaydedersen mevcut kayıt güncellenir.',
          ),
        ],
      ], 12),
    );
  }

  Widget _studentCard(StudentRow s) {
    final status = _statuses[s.id] ?? 0;
    final saved = _savedIds.contains(s.id);
    return CardBox(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              InitialsBadge(text: initialsOf(s.fullName), size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.fullName, style: tx(14.5, w: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('No: ${s.studentNo}', style: tx(12, color: C.sub)),
                  ],
                ),
              ),
              if (saved)
                const SoftChip(text: 'Kayıtlı', bg: C.greenSoft, fg: C.greenDark, fontSize: 10.5, padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(child: _statusBtn(s.id, status, 0, 'Katıldı', C.green)),
              const SizedBox(width: 6),
              Expanded(child: _statusBtn(s.id, status, 1, 'Devamsız', C.red)),
              const SizedBox(width: 6),
              Expanded(child: _statusBtn(s.id, status, 2, 'İzinli', C.blue)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBtn(String studentId, int current, int value, String label, Color activeColor) {
    final sel = current == value;
    return GestureDetector(
      onTap: () => setState(() => _statuses[studentId] = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: sel ? activeColor : C.lav,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: tx(12, w: FontWeight.w600, color: sel ? Colors.white : C.sub),
        ),
      ),
    );
  }
}

// ===========================================================================
// 4. ETÜTLER
// ===========================================================================

class _EtutData {
  final TeacherRow? teacher;
  final List<EtutSlot> slots;
  final List<AppointmentRow> appointments;
  const _EtutData(this.teacher, this.slots, this.appointments);
}

class TeacherEtut extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const TeacherEtut({super.key, required this.profile, required this.onTab});

  @override
  State<TeacherEtut> createState() => _TeacherEtutState();
}

class _TeacherEtutState extends State<TeacherEtut> {
  late Future<_EtutData> _future;
  DateTime _date = dateOnly(DateTime.now()).add(const Duration(days: 1));
  String _start = '15:00';
  String _end = '16:00';
  int _capacity = 4;
  final _room = TextEditingController(text: 'Etüt Odası B–04');
  final _topic = TextEditingController(text: 'Soru Çözümü & Birebir Etüt');
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _room.dispose();
    _topic.dispose();
    super.dispose();
  }

  Future<_EtutData> _load() async {
    final uid = widget.profile.id;
    final teacher = await Db.fetchTeacher(uid);
    final all = await Db.fetchSlots();
    final slots = all.where((s) => s.teacherId == uid).toList()
      ..sort((a, b) {
        final c = a.date.compareTo(b.date);
        return c != 0 ? c : a.startTime.compareTo(b.startTime);
      });
    final ids = slots.map((s) => s.id).toSet();
    final appts = (await Db.fetchAppointments()).where((a) => ids.contains(a.slotId)).toList();
    return _EtutData(teacher, slots, appts);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _createSlot() async {
    if (_saving) return;
    if (toMinutes(_end) <= toMinutes(_start)) {
      await showInfoDialog(context, title: 'Saat Hatası', body: 'Bitiş saati, başlangıç saatinden sonra olmalı.');
      return;
    }
    setState(() => _saving = true);
    try {
      await Db.createSlot(
        teacherId: widget.profile.id,
        date: _date,
        startTime: _start,
        endTime: _end,
        room: _room.text,
        topic: _topic.text,
        capacity: _capacity,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, 'Etüt seansı açıldı: ${trDateLong(_date)} $_start–$_end');
      _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await showInfoDialog(context, title: 'Seans Açılamadı', body: errorText(e));
    }
  }

  Future<void> _toggleSlot(EtutSlot s) async {
    try {
      await Db.setSlotStatus(s.id, s.isOpen ? 'closed' : 'open');
      if (!mounted) return;
      showToast(context, s.isOpen ? 'Seans kapatıldı' : 'Seans yeniden açıldı');
      _reload();
    } catch (e) {
      if (mounted) showToast(context, errorText(e));
    }
  }

  Future<void> _setApptStatus(AppointmentRow a, String status) async {
    try {
      if (status == 'cancelled') {
        await Db.deleteAppointment(a.id);
      } else {
        await Db.updateAppointmentStatus(a.id, status);
      }
      if (!mounted) return;
      showToast(context, status == 'completed' ? 'Etüt tamamlandı olarak işaretlendi' : 'Randevu iptal edildi');
      _reload();
    } catch (e) {
      if (mounted) showToast(context, errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TopBarStaff(
          badge: 'ÖĞRETMEN',
          subtitle: 'Etüt Seansları',
          onBell: () => showToast(context, 'Yeni bildirim yok'),
          onAvatar: () => widget.onTab(4),
        ),
        Expanded(
          child: AsyncSection<_EtutData>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              final openCount = d.slots.where((s) => s.isOpen).length;
              final active = d.appointments.where((a) => a.status == 'confirmed' || a.status == 'pending').length;
              final done = d.appointments.where((a) => a.status == 'completed').length;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  TileRow(children: [
                    StatTile(value: '$openCount', label: 'Açık Seans', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 17),
                    StatTile(value: '$active', label: 'Aktif Randevu', bg: C.lav, valueColor: C.ink, valueSize: 17),
                    StatTile(value: '$done', label: 'Tamamlanan', bg: C.lav, valueColor: C.ink, valueSize: 17),
                  ]),
                  _createCard(),
                  HeadRow('Seanslarım', trailing: Text('${d.slots.length} Seans', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
                  if (d.slots.isEmpty)
                    const EmptyBox(text: 'Henüz etüt seansı açmadın. Yukarıdaki formdan yeni seans açabilirsin.', icon: Icons.event_available_outlined)
                  else
                    for (final s in d.slots)
                      _slotCard(s, d.appointments.where((a) => a.slotId == s.id).toList()),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _teacherNav, index: 3, onTap: widget.onTab),
      ],
    );
  }

  Widget _createCard() {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTile(icon: Icons.add_circle_outline_rounded, size: 36),
              const SizedBox(width: 10),
              Expanded(child: Text('Yeni Etüt Seansı Aç', style: tx(17, w: FontWeight.w600))),
            ],
          ),
          const SizedBox(height: 12),
          const FieldLabel('Tarih', required: true),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(12)),
            child: DateStepper(
              date: _date,
              allowFuture: true,
              onChanged: (d) => setState(() => _date = dateOnly(d)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Başlangıç', required: true),
                    AppDropdown<String>(
                      value: _start,
                      items: kTimeOptions,
                      label: (t) => t,
                      onChanged: (v) => setState(() => _start = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Bitiş', required: true),
                    AppDropdown<String>(
                      value: _end,
                      items: kTimeOptions,
                      label: (t) => t,
                      onChanged: (v) => setState(() => _end = v),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const FieldLabel('Derslik / Oda'),
          AppInput(controller: _room, hint: 'Etüt Odası B–04'),
          const SizedBox(height: 12),
          const FieldLabel('Konu'),
          AppInput(controller: _topic, hint: 'Soru Çözümü & Birebir Etüt'),
          const SizedBox(height: 12),
          const FieldLabel('Kontenjan', required: true),
          AppDropdown<int>(
            value: _capacity,
            items: const [1, 2, 3, 4, 5, 6, 8],
            label: (n) => '$n öğrenci',
            onChanged: (v) => setState(() => _capacity = v),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: _saving ? 'Seans açılıyor…' : 'Seansı Aç',
            height: 46,
            onTap: _saving ? null : _createSlot,
            icon: Icons.event_available_rounded,
          ),
        ],
      ),
    );
  }

  Widget _slotCard(EtutSlot s, List<AppointmentRow> appts) {
    final active = appts.where((a) => a.status == 'confirmed' || a.status == 'pending' || a.status == 'completed').toList()
      ..sort((a, b) => a.status.compareTo(b.status));
    final past = dateOnly(s.date).isBefore(dateOnly(DateTime.now()));
    return CardBox(
      padding: const EdgeInsets.all(14),
      color: s.isOpen ? Colors.white : C.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(color: s.isOpen ? C.greenSoft : C.lav, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    Text('${s.date.day}', style: tx(15, w: FontWeight.w700, color: s.isOpen ? C.greenDark : C.ink)),
                    Text(_monthsShort[s.date.month - 1], style: tx(10, w: FontWeight.w600, color: C.sub)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${trDateLong(s.date)} • ${s.timeRange}', style: tx(14.5, w: FontWeight.w600)),
                    const SizedBox(height: 2),
                    if (s.topic.isNotEmpty) Text(s.topic, style: tx(12.5, w: FontWeight.w500, color: C.greenDark), maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 3),
                    Text(
                      [if (s.room.isNotEmpty) s.room, '${s.booked}/${s.capacity} dolu', '${s.remaining} yer'].join(' • '),
                      style: tx(12, color: C.sub),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              SoftChip(
                text: s.isOpen ? 'Açık' : 'Kapalı',
                bg: s.isOpen ? C.greenBright : C.lav,
                fg: s.isOpen ? C.greenDark : C.sub,
                fontSize: 11,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (appts.where((a) => a.status != 'cancelled').isEmpty)
            Text('Bu seansa henüz randevu alan yok.', style: tx(12.5, color: C.sub))
          else
            for (final a in active) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    InitialsBadge(text: initialsOf(a.studentName), size: 30, bg: C.lav, fg: C.greenDark),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.studentName.isEmpty ? 'Öğrenci' : a.studentName, style: tx(13, w: FontWeight.w600)),
                          if (a.note.isNotEmpty) Text(a.note, style: tx(11.5, color: C.sub), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    if (a.status == 'confirmed' || a.status == 'pending') ...[
                      SoftChip(
                        text: a.status == 'pending' ? 'Bekliyor' : 'Onaylı',
                        bg: a.status == 'pending' ? C.redSoft : C.greenSoft,
                        fg: a.status == 'pending' ? C.red : C.greenDark,
                        fontSize: 10.5,
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => _setApptStatus(a, 'completed'),
                        child: const Tooltip(
                          message: 'Tamamlandı olarak işaretle',
                          child: Icon(Icons.check_circle_outline_rounded, color: C.green, size: 21),
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => _setApptStatus(a, 'cancelled'),
                        child: const Tooltip(
                          message: 'Randevuyu iptal et',
                          child: Icon(Icons.cancel_outlined, color: C.red, size: 21),
                        ),
                      ),
                    ] else
                      SoftChip(
                        text: a.statusText,
                        bg: C.lav,
                        fg: C.sub,
                        fontSize: 10.5,
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      ),
                  ],
                ),
              ),
            ],
          if (!past || s.isOpen) ...[
            const SizedBox(height: 4),
            PrimaryButton(
              label: s.isOpen ? 'Seansı Kapat' : 'Seansı Yeniden Aç',
              bg: s.isOpen ? C.redSoft : C.greenSoft,
              fg: s.isOpen ? C.red : C.greenDark,
              height: 40,
              onTap: () => _toggleSlot(s),
            ),
          ],
        ],
      ),
    );
  }
}

// ===========================================================================
// 5. PROFİL
// ===========================================================================

class TeacherProfile extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  final VoidCallback onLogout;
  const TeacherProfile({super.key, required this.profile, required this.onTab, required this.onLogout});

  @override
  State<TeacherProfile> createState() => _TeacherProfileState();
}

class _TeacherProfileState extends State<TeacherProfile> {
  late Future<({TeacherRow? teacher, List<LessonRow> lessons})> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() => setState(() => _future = _load());

  Future<({TeacherRow? teacher, List<LessonRow> lessons})> _load() async {
    final t = await Db.fetchTeacher(widget.profile.id);
    final l = await Db.fetchLessons(teacherId: widget.profile.id);
    return (teacher: t, lessons: l);
  }

  Future<void> _logout() async {
    final ok = await confirmDialog(context, title: 'Çıkış Yap', body: 'Hesabından çıkmak istediğine emin misin?', confirm: 'Çıkış Yap');
    if (ok) widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Column(
      children: [
        TopBarStaff(
          badge: 'ÖĞRETMEN',
          subtitle: 'Profil',
          onBell: () => showToast(context, 'Yeni bildirim yok'),
          onAvatar: () => widget.onTab(4),
        ),
        Expanded(
          child: AsyncSection<({TeacherRow? teacher, List<LessonRow> lessons})>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              final t = d.teacher;
              final classes = d.lessons.map((l) => l.className).toSet().toList();
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  CardBox(
                    color: C.greenSoft,
                    child: Column(
                      children: [
                        ClipOval(child: Image.asset(kTeacherAvatar, width: 76, height: 76, fit: BoxFit.cover)),
                        const SizedBox(height: 10),
                        Text(p.fullName, style: tx(19, w: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Text(t?.title.isNotEmpty == true ? t!.title : (p.title ?? 'Öğretmen'), style: tx(13, w: FontWeight.w500, color: C.greenDark)),
                        const SizedBox(height: 3),
                        Text(p.email, style: tx(12.5, color: C.sub)),
                      ],
                    ),
                  ),
                  TileRow(children: [
                    StatTile(value: '${d.lessons.length}', label: 'Haftalık Ders', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 17),
                    StatTile(value: '${classes.length}', label: 'Sınıf', bg: C.lav, valueColor: C.ink, valueSize: 17),
                    StatTile(value: '${t?.weeklyHours ?? 0}', label: 'Norm Saat', bg: C.lav, valueColor: C.ink, valueSize: 17),
                  ]),
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Öğretmen Bilgileri', style: tx(17, w: FontWeight.w600)),
                        const SizedBox(height: 10),
                        _row('Branş', t?.branch.isNotEmpty == true ? t!.branch : '–'),
                        _row('Ünvan', t?.title.isNotEmpty == true ? t!.title : '–'),
                        _row('Öğretmen Kodu', t?.code.isNotEmpty == true ? t!.code : '–'),
                        _row('Haftalık Norm', '${t?.weeklyHours ?? 0} saat'),
                        _row('Telefon', p.phone ?? '–'),
                        _row('E-posta', p.email),
                      ],
                    ),
                  ),
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Girdiğim Sınıflar', style: tx(17, w: FontWeight.w600)),
                        const SizedBox(height: 10),
                        if (classes.isEmpty)
                          Text('Henüz ders atanmamış.', style: tx(13, color: C.sub))
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [for (final c in classes) SoftChip(text: c, bg: C.lav, fg: C.greenDark, fontSize: 12)],
                          ),
                      ],
                    ),
                  ),
                  PrimaryButton(label: 'Çıkış Yap', icon: Icons.logout_rounded, bg: C.redSoft, fg: C.red, height: 46, onTap: _logout),
                  Center(child: Text('Hedef Akademi Mobil Portal • v1.0', style: tx(11.5, color: C.sub))),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _teacherNav, index: 4, onTap: widget.onTab),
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
