import 'package:flutter/material.dart';

import '../format.dart';
import '../services/db.dart';
import '../services/models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';

// ===========================================================================
// YÖNETİCİ PORTALI (veriler Supabase'den gelir)
// ===========================================================================

const _adminNav = [
  NavItem(Icons.dashboard_outlined, 'Panel'),
  NavItem(Icons.person_add_alt_1_outlined, 'Kayıt'),
  NavItem(Icons.calendar_month_outlined, 'Program'),
  NavItem(Icons.insert_chart_outlined, 'Raporlar'),
  NavItem(Icons.person_outline_rounded, 'Profil'),
];

const _kExamTypes = ['YKS – Sayısal', 'YKS – EA', 'YKS – Sözel', 'LGS – 8. Sınıf'];
const _kPackages = ['YKS VIP Tam Hazırlık', 'YKS Tam Hazırlık', 'YKS Yaz Kampı'];
const _kSubjects = ['Matematik', 'Fizik', 'Kimya', 'Biyoloji', 'Geometri', 'Türkçe / Edebiyat'];
const _kRooms = ['Derslik 204', 'Derslik 102', 'Fizik Lab 1', 'Derslik 301'];

class AdminApp extends StatefulWidget {
  final Profile profile;
  final VoidCallback onLogout;
  const AdminApp({super.key, required this.profile, required this.onLogout});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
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
      AdminPanel(key: ValueKey('ap-$_rev'), profile: p, onTab: _switchTab),
      AdminRegister(key: ValueKey('ar-$_rev'), profile: p, onTab: _switchTab),
      AdminProgram(key: ValueKey('apr-$_rev'), profile: p, onTab: _switchTab),
      AdminReports(key: ValueKey('arp-$_rev'), profile: p, onTab: _switchTab),
      AdminProfile(key: ValueKey('apf-$_rev'), profile: p, onTab: _switchTab, onLogout: widget.onLogout),
    ];
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(child: PhoneFrame(child: pages[_tab])),
    );
  }
}

Widget _adminBar(BuildContext context, Profile p, ValueChanged<int> onTab) => TopBarStaff(
      badge: 'YÖNETİCİ',
      subtitle: p.title ?? 'Kurum Yöneticisi',
      badgeBg: C.lav,
      badgeFg: C.greenDark,
      onBell: () => showToast(context, 'Yeni bildirim yok'),
      onAvatar: () => onTab(4),
    );

// ===========================================================================
// 1. PANEL
// ===========================================================================

class _PanelData {
  final List<StudentRow> students;
  final List<TeacherRow> teachers;
  final List<ClassRow> classes;
  final List<LessonRow> lessons;
  final List<AppointmentRow> appointments;
  const _PanelData(this.students, this.teachers, this.classes, this.lessons, this.appointments);
}

class AdminPanel extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const AdminPanel({super.key, required this.profile, required this.onTab});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  late Future<_PanelData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() => setState(() => _future = _load());

  Future<_PanelData> _load() async {
    final students = await Db.fetchStudents();
    final teachers = await Db.fetchTeachers();
    final classes = await Db.fetchClasses();
    final lessons = await Db.fetchLessons();
    final appts = await Db.fetchAppointments();
    return _PanelData(students, teachers, classes, lessons, appts);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Column(
      children: [
        _adminBar(context, p, widget.onTab),
        Expanded(
          child: AsyncSection<_PanelData>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              final todayIdx = dayIndex(DateTime.now());
              final todays = d.lessons.where((l) => l.day == todayIdx && todayIdx < 6).length;
              final activeAppts = d.appointments.where((a) => a.status == 'confirmed' || a.status == 'pending').length;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  _welcome(p),
                  TileRow(children: [
                    StatTile(value: '${d.students.length}', label: 'Öğrenci', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 19),
                    StatTile(value: '${d.teachers.length}', label: 'Öğretmen', bg: C.lav, valueColor: C.ink, valueSize: 19),
                    StatTile(value: '${d.classes.length}', label: 'Sınıf', bg: C.lav, valueColor: C.ink, valueSize: 19),
                  ]),
                  TileRow(children: [
                    StatTile(value: '${d.lessons.length}', label: 'Haftalık Ders', bg: C.lav, valueColor: C.ink, valueSize: 17),
                    StatTile(value: '$todays', label: 'Bugünkü Ders', bg: C.lav, valueColor: C.ink, valueSize: 17),
                    StatTile(value: '$activeAppts', label: 'Aktif Etüt', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 17),
                  ]),
                  HeadRow('Yönetim Modülleri', trailing: Text('3 Modül', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
                  _moduleTile(
                    context,
                    Icons.person_add_alt_1_outlined,
                    'Kayıt',
                    'Öğrenci ve öğretmen hesabı oluştur',
                    () => widget.onTab(1),
                  ),
                  _moduleTile(
                    context,
                    Icons.calendar_month_outlined,
                    'Program',
                    'Haftalık ders programını düzenle',
                    () => widget.onTab(2),
                  ),
                  _moduleTile(
                    context,
                    Icons.insert_chart_outlined,
                    'Raporlar',
                    'Devamsızlık ve deneme sonuçları özeti',
                    () => widget.onTab(3),
                  ),
                  HeadRow('Kayıtlı Öğrenciler', trailing: Text('${d.students.length} Öğrenci', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
                  if (d.students.isEmpty)
                    const EmptyBox(text: 'Henüz kayıtlı öğrenci yok.', icon: Icons.group_outlined)
                  else
                    for (final s in d.students.take(4)) _studentRow(s),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _adminNav, index: 0, onTap: widget.onTab),
      ],
    );
  }

  Widget _welcome(Profile p) {
    return CardBox(
      color: C.greenSoft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(kAdminAvatar, width: 54, height: 54, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hoş geldiniz,', style: tx(13, w: FontWeight.w500, color: C.greenDark)),
                const SizedBox(height: 2),
                Text(p.fullName, style: tx(19, w: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(p.title ?? 'Kurum Yöneticisi', style: tx(12.5, color: C.sub)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _moduleTile(BuildContext context, IconData icon, String title, String sub, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              IconTile(icon: icon, size: 42, iconSize: 21, radius: 13),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: tx(15.5, w: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(sub, style: tx(12.5, color: C.sub)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: C.sub),
            ],
          ),
        ),
      ),
    );
  }

  Widget _studentRow(StudentRow s) {
    return CardBox(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          InitialsBadge(text: initialsOf(s.fullName), size: 38, bg: C.greenBright, fg: C.greenDark),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.fullName, style: tx(14.5, w: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('${s.className.isEmpty ? 'Sınıf atanmadı' : s.className} • ${s.package ?? s.examType ?? ''}', style: tx(12, color: C.sub), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(s.studentNo, style: tx(11.5, w: FontWeight.w600, color: C.sub)),
        ],
      ),
    );
  }
}

// ===========================================================================
// 2. KAYIT (öğrenci / öğretmen hesabı oluştur)
// ===========================================================================

class _RegData {
  final List<ClassRow> classes;
  final List<StudentRow> students;
  final List<TeacherRow> teachers;
  const _RegData(this.classes, this.students, this.teachers);
}

class AdminRegister extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const AdminRegister({super.key, required this.profile, required this.onTab});

  @override
  State<AdminRegister> createState() => _AdminRegisterState();
}

class _AdminRegisterState extends State<AdminRegister> {
  late Future<_RegData> _future;
  int _mode = 0; // 0 öğrenci, 1 öğretmen
  bool _busy = false;
  String? _error;

  // Öğrenci formu
  final _sName = TextEditingController();
  final _sEmail = TextEditingController();
  final _sPass = TextEditingController();
  final _sNo = TextEditingController();
  final _sParent = TextEditingController();
  final _sParentPhone = TextEditingController();
  String? _sClassId;
  String _sExamType = _kExamTypes.first;
  String _sPackage = _kPackages[1];

  // Öğretmen formu
  final _tName = TextEditingController();
  final _tEmail = TextEditingController();
  final _tPass = TextEditingController();
  final _tTitle = TextEditingController();
  final _tCode = TextEditingController();
  final _tHours = TextEditingController();
  String _tBranch = _kSubjects.first;

  static const _placeholderClass = ClassRow(id: '', name: 'Sınıf Seçilmedi');

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    for (final c in [_sName, _sEmail, _sPass, _sNo, _sParent, _sParentPhone, _tName, _tEmail, _tPass, _tTitle, _tCode, _tHours]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<_RegData> _load() async {
    final classes = await Db.fetchClasses();
    final students = await Db.fetchStudents();
    final teachers = await Db.fetchTeachers();
    return _RegData(classes, students, teachers);
  }

  void _reload() => setState(() => _future = _load());

  bool _validEmail(String e) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e);

  Future<void> _submitStudent(List<ClassRow> classes) async {
    if (_busy) return;
    final name = _sName.text.trim();
    final email = _sEmail.text.trim().toLowerCase();
    final pass = _sPass.text;
    if (name.isEmpty || email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Ad soyad, e-posta ve şifre zorunlu.');
      return;
    }
    if (!_validEmail(email)) {
      setState(() => _error = 'Geçerli bir e-posta adresi gir.');
      return;
    }
    if (pass.length < 6) {
      setState(() => _error = 'Şifre en az 6 karakter olmalı.');
      return;
    }
    ClassRow? cls;
    for (final c in classes) {
      if (c.id == _sClassId) cls = c;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Db.createStudentAccount(
        fullName: name,
        email: email,
        password: pass,
        classId: cls?.id,
        className: cls?.name,
        studentNo: _sNo.text,
        examType: _sExamType,
        package: _sPackage,
        parentName: _sParent.text,
        parentPhone: _sParentPhone.text,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _sName.clear();
        _sEmail.clear();
        _sPass.clear();
        _sNo.clear();
        _sParent.clear();
        _sParentPhone.clear();
      });
      FocusScope.of(context).unfocus();
      await showInfoDialog(
        context,
        title: 'Öğrenci Kaydı Tamamlandı',
        body: '$name artık uygulamaya giriş yapabilir.\n\nE-posta: $email\nŞifre: $pass\nSınıf: ${cls?.name ?? 'Atanmadı'}',
        action: 'Tamam',
      );
      _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  Future<void> _submitTeacher() async {
    if (_busy) return;
    final name = _tName.text.trim();
    final email = _tEmail.text.trim().toLowerCase();
    final pass = _tPass.text;
    if (name.isEmpty || email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Ad soyad, e-posta ve şifre zorunlu.');
      return;
    }
    if (!_validEmail(email)) {
      setState(() => _error = 'Geçerli bir e-posta adresi gir.');
      return;
    }
    if (pass.length < 6) {
      setState(() => _error = 'Şifre en az 6 karakter olmalı.');
      return;
    }
    final hours = int.tryParse(_tHours.text.trim()) ?? 0;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Db.createTeacherAccount(
        fullName: name,
        email: email,
        password: pass,
        branch: _tBranch,
        title: _tTitle.text,
        code: _tCode.text,
        weeklyHours: hours,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _tName.clear();
        _tEmail.clear();
        _tPass.clear();
        _tTitle.clear();
        _tCode.clear();
        _tHours.clear();
      });
      FocusScope.of(context).unfocus();
      await showInfoDialog(
        context,
        title: 'Öğretmen Kaydı Tamamlandı',
        body: '$name artık uygulamaya giriş yapabilir.\n\nE-posta: $email\nŞifre: $pass\nBranş: $_tBranch',
        action: 'Tamam',
      );
      _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  Widget _errorBox() {
    if (_error == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: C.redSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: C.red, size: 17),
          const SizedBox(width: 7),
          Expanded(child: Text(_error!, style: tx(12.5, w: FontWeight.w500, color: C.red, h: 1.35))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _adminBar(context, widget.profile, widget.onTab),
        Expanded(
          child: AsyncSection<_RegData>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  SegToggle(
                    items: const [
                      SegItem('Öğrenci Kaydı', icon: Icons.school_outlined),
                      SegItem('Öğretmen Kaydı', icon: Icons.groups_outlined),
                    ],
                    selected: _mode,
                    onChanged: (i) => setState(() {
                      _mode = i;
                      _error = null;
                    }),
                  ),
                  if (_mode == 0) _studentForm(d) else _teacherForm(),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _adminNav, index: 1, onTap: widget.onTab),
      ],
    );
  }

  Widget _studentForm(_RegData d) {
    return Column(
      children: spaced([
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const IconTile(icon: Icons.person_add_alt_1_outlined, size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Yeni Öğrenci Hesabı', style: tx(17, w: FontWeight.w600)),
                        Text('Giriş bilgileri hemen geçerli olur', style: tx(12, color: C.sub)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const FieldLabel('Ad Soyad', required: true),
              AppInput(controller: _sName, hint: 'Örn: Deniz Yılmaz'),
              const SizedBox(height: 12),
              const FieldLabel('E-posta', required: true),
              AppInput(controller: _sEmail, hint: 'ogrenci@hedefakademi.com', keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 12),
              const FieldLabel('Şifre', required: true),
              AppInput(controller: _sPass, hint: 'En az 6 karakter', obscureText: true),
              const SizedBox(height: 12),
              const FieldLabel('Sınıf'),
              AppDropdown<ClassRow>(
                value: selClassOr(_placeholderClass, d.classes),
                items: [_placeholderClass, ...d.classes],
                label: (c) => c.name,
                onChanged: (c) => setState(() => _sClassId = c.id.isEmpty ? null : c.id),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Sınav Türü'),
                        AppDropdown<String>(
                          value: _sExamType,
                          items: _kExamTypes,
                          label: (s) => s,
                          onChanged: (v) => setState(() => _sExamType = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Paket'),
                        AppDropdown<String>(
                          value: _sPackage,
                          items: _kPackages,
                          label: (s) => s,
                          onChanged: (v) => setState(() => _sPackage = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const FieldLabel('Öğrenci Numarası (boş bırakılırsa otomatik atanır)'),
              AppInput(controller: _sNo, hint: 'Örn: 20261500', keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Veli Adı'),
                        AppInput(controller: _sParent, hint: 'Örn: Ayşe Yılmaz'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Veli Telefonu'),
                        AppInput(controller: _sParentPhone, hint: '05xx xxx xx xx', keyboardType: TextInputType.phone),
                      ],
                    ),
                  ),
                ],
              ),
              _errorBox(),
              const SizedBox(height: 14),
              PrimaryButton(
                label: _busy ? 'Kayıt oluşturuluyor…' : 'Öğrenci Kaydı Oluştur',
                height: 48,
                icon: Icons.person_add_alt_1_rounded,
                onTap: _busy ? null : () => _submitStudent(d.classes),
              ),
            ],
          ),
        ),
        HeadRow('Kayıtlı Öğrenciler', trailing: Text('${d.students.length} Öğrenci', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
        if (d.students.isEmpty)
          const EmptyBox(text: 'Henüz kayıtlı öğrenci yok.', icon: Icons.group_outlined)
        else
          for (final s in d.students) _personTile(s.fullName, '${s.className.isEmpty ? 'Sınıf atanmadı' : s.className} • No: ${s.studentNo}', s.email, C.greenBright, C.greenDark),
      ], 12),
    );
  }

  ClassRow selClassOr(ClassRow placeholder, List<ClassRow> classes) {
    for (final c in classes) {
      if (c.id == _sClassId) return c;
    }
    return placeholder;
  }

  Widget _teacherForm() {
    return Column(
      children: spaced([
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const IconTile(icon: Icons.groups_outlined, size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Yeni Öğretmen Hesabı', style: tx(17, w: FontWeight.w600)),
                        Text('Giriş bilgileri hemen geçerli olur', style: tx(12, color: C.sub)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const FieldLabel('Ad Soyad', required: true),
              AppInput(controller: _tName, hint: 'Örn: Ayşe Demir'),
              const SizedBox(height: 12),
              const FieldLabel('E-posta', required: true),
              AppInput(controller: _tEmail, hint: 'ogretmen@hedefakademi.com', keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 12),
              const FieldLabel('Şifre', required: true),
              AppInput(controller: _tPass, hint: 'En az 6 karakter', obscureText: true),
              const SizedBox(height: 12),
              const FieldLabel('Branş', required: true),
              AppDropdown<String>(
                value: _tBranch,
                items: _kSubjects,
                label: (s) => s,
                onChanged: (v) => setState(() => _tBranch = v),
              ),
              const SizedBox(height: 12),
              const FieldLabel('Ünvan (isteğe bağlı)'),
              AppInput(controller: _tTitle, hint: 'Örn: Matematik Öğretmeni'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Öğretmen Kodu (otomatik olabilir)'),
                        AppInput(controller: _tCode, hint: 'Örn: T-130'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Haftalık Norm Saat'),
                        AppInput(controller: _tHours, hint: 'Örn: 20', keyboardType: TextInputType.number),
                      ],
                    ),
                  ),
                ],
              ),
              _errorBox(),
              const SizedBox(height: 14),
              PrimaryButton(
                label: _busy ? 'Kayıt oluşturuluyor…' : 'Öğretmen Kaydı Oluştur',
                height: 48,
                icon: Icons.person_add_alt_1_rounded,
                onTap: _busy ? null : _submitTeacher,
              ),
            ],
          ),
        ),
        _teacherList(),
        _studentListSummary(),
      ], 12),
    );
  }

  Widget _teacherList() {
    return FutureBuilder<_RegData>(
      future: _future,
      builder: (context, snap) {
        final teachers = snap.data?.teachers ?? const <TeacherRow>[];
        return Column(
          children: [
            HeadRow('Kayıtlı Öğretmenler', trailing: Text('${teachers.length} Öğretmen', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
            const SizedBox(height: 12),
            if (teachers.isEmpty)
              const EmptyBox(text: 'Henüz kayıtlı öğretmen yok.', icon: Icons.groups_outlined)
            else
              for (final t in teachers) ...[
                _personTile(t.fullName, '${t.branch} • Kod: ${t.code}', t.email, C.lav, C.greenDark),
                if (t != teachers.last) const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }

  Widget _studentListSummary() {
    return FutureBuilder<_RegData>(
      future: _future,
      builder: (context, snap) {
        final students = snap.data?.students ?? const <StudentRow>[];
        return Column(
          children: [
            HeadRow('Öğrenci Listesi', trailing: Text('${students.length} Öğrenci', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
            const SizedBox(height: 12),
            if (students.isEmpty)
              const EmptyBox(text: 'Henüz kayıtlı öğrenci yok.', icon: Icons.group_outlined)
            else
              for (final s in students) ...[
                _personTile(s.fullName, '${s.className.isEmpty ? 'Sınıf atanmadı' : s.className} • No: ${s.studentNo}', s.email, C.greenBright, C.greenDark),
                if (s != students.last) const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }

  Widget _personTile(String name, String sub, String email, Color bg, Color fg) {
    return CardBox(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          InitialsBadge(text: initialsOf(name), size: 38, bg: bg, fg: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: tx(14.5, w: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(sub, style: tx(12, color: C.sub)),
                Text(email, style: tx(11.5, color: C.sub), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// 3. PROGRAM YÖNETİMİ
// ===========================================================================

class _ProgData {
  final List<ClassRow> classes;
  final List<TeacherRow> teachers;
  final List<LessonRow> lessons;
  const _ProgData(this.classes, this.teachers, this.lessons);
}

class AdminProgram extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const AdminProgram({super.key, required this.profile, required this.onTab});

  @override
  State<AdminProgram> createState() => _AdminProgramState();
}

class _AdminProgramState extends State<AdminProgram> {
  late Future<_ProgData> _future;
  String? _classId;
  int _day = dayIndex(DateTime.now()).clamp(0, 5);
  bool _busy = false;
  String? _error;

  int _newDay = dayIndex(DateTime.now()).clamp(0, 5);
  int _newSlot = 0;
  String _newSubject = _kSubjects.first;
  String _newRoom = _kRooms.first;
  String? _newTeacherId;
  final _newTopic = TextEditingController();
  final _newCapacity = TextEditingController(text: '24');

  static const _placeholderTeacher = TeacherRow(id: '', fullName: 'Öğretmen Seçilmedi', email: '', branch: '', title: '', code: '');

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _newTopic.dispose();
    _newCapacity.dispose();
    super.dispose();
  }

  Future<_ProgData> _load() async {
    final classes = await Db.fetchClasses();
    final teachers = await Db.fetchTeachers();
    final lessons = await Db.fetchLessons();
    return _ProgData(classes, teachers, lessons);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _addLesson(_ProgData d, ClassRow cls) async {
    if (_busy) return;
    final cap = int.tryParse(_newCapacity.text.trim()) ?? 24;
    if (cap < 1 || cap > 200) {
      setState(() => _error = 'Kontenjan 1 ile 200 arasında olmalı.');
      return;
    }
    final duplicate = d.lessons.any((l) => l.classId == cls.id && l.day == _newDay && l.slot == _newSlot);
    if (duplicate) {
      setState(() => _error = 'Bu sınıfın ${kDayNames[_newDay]} günü ${kLessonTimes[_newSlot].$1} saatinde zaten bir dersi var. Önce mevcut dersi sil.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Db.createLesson(
        day: _newDay,
        slot: _newSlot,
        classId: cls.id,
        subject: _newSubject,
        topic: _newTopic.text,
        teacherId: _newTeacherId,
        room: _newRoom,
        capacity: cap,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _newTopic.clear();
        _newCapacity.text = '24';
      });
      FocusScope.of(context).unfocus();
      showToast(context, 'Ders programa eklendi: $_newSubject • ${cls.name}');
      _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  Future<void> _deleteLesson(LessonRow l) async {
    final ok = await confirmDialog(
      context,
      title: 'Dersi Sil',
      body: '${kDayNames[l.day]} ${l.timeRange} • ${l.className}\n${l.subject}${l.topic.isEmpty ? '' : ' • ${l.topic}'}\n\nBu dersi programdan silmek istediğine emin misin? Yoklama kayıtları da silinir.',
      confirm: 'Sil',
      cancel: 'Vazgeç',
    );
    if (!ok || !mounted) return;
    try {
      await Db.deleteLesson(l.id);
      if (!mounted) return;
      showToast(context, 'Ders silindi');
      _reload();
    } catch (e) {
      if (mounted) showToast(context, errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _adminBar(context, widget.profile, widget.onTab),
        Expanded(
          child: AsyncSection<_ProgData>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              if (d.classes.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: EmptyBox(text: 'Sistemde sınıf tanımlı değil.', icon: Icons.meeting_room_outlined),
                );
              }
              ClassRow selClass = d.classes.first;
              for (final c in d.classes) {
                if (c.id == _classId) selClass = c;
              }
              final classId = selClass.id;
              final dayLessons = d.lessons.where((l) => l.classId == classId && l.day == _day).toList()..sort((a, b) => a.slot.compareTo(b.slot));
              TeacherRow selTeacher = _placeholderTeacher;
              for (final t in d.teachers) {
                if (t.id == _newTeacherId) selTeacher = t;
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Sınıf Seç', required: true),
                        AppDropdown<ClassRow>(
                          value: selClass,
                          items: d.classes,
                          label: (c) => c.name,
                          onChanged: (c) => setState(() => _classId = c.id),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            for (var i = 0; i < 6; i++) ...[
                              if (i > 0) const SizedBox(width: 5),
                              Expanded(child: _dayChip(i, selClass.id, d.lessons)),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  HeadRow(
                    '${selClass.name} • ${kDayNames[_day]}',
                    trailing: Text('${dayLessons.length} Ders', style: tx(12.5, w: FontWeight.w500, color: C.sub)),
                  ),
                  if (dayLessons.isEmpty)
                    const EmptyBox(text: 'Bu gün için ders yok. Aşağıdan yeni ders ekleyebilirsin.', icon: Icons.event_busy_outlined)
                  else
                    for (final l in dayLessons) _lessonRow(l),
                  _addCard(d, selTeacher),
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _adminNav, index: 2, onTap: widget.onTab),
      ],
    );
  }

  Widget _dayChip(int i, String classId, List<LessonRow> lessons) {
    final sel = i == _day;
    final count = lessons.where((l) => l.classId == classId && l.day == i).length;
    return GestureDetector(
      onTap: () => setState(() => _day = i),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
        decoration: BoxDecoration(color: sel ? C.green : C.lav, borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Text(kDayShort[i], style: tx(10.5, w: FontWeight.w700, color: sel ? Colors.white : C.greenDark)),
            const SizedBox(height: 3),
            Text('$count', style: tx(13, w: FontWeight.w600, color: sel ? Colors.white : C.ink)),
          ],
        ),
      ),
    );
  }

  Widget _lessonRow(LessonRow l) {
    final t = kLessonTimes[l.slot];
    return CardBox(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(10)),
            child: Column(
              children: [
                Text(t.$1, style: tx(11, w: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(t.$2, style: tx(10.5, w: FontWeight.w500, color: C.sub)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.subject, style: tx(15, w: FontWeight.w600)),
                if (l.topic.isNotEmpty) Text(l.topic, style: tx(12.5, color: C.sub)),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SoftChip(
                      text: l.teacherName.isEmpty ? 'Öğretmen atanmadı' : l.teacherName,
                      bg: l.teacherName.isEmpty ? C.redSoft : C.greenSoft,
                      fg: l.teacherName.isEmpty ? C.red : C.greenDark,
                      fontSize: 11,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                    if (l.room.isNotEmpty) Text(l.room, style: tx(12, color: C.sub)),
                    Text('${l.capacity} kişi', style: tx(12, color: C.sub)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => _deleteLesson(l),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Tooltip(message: 'Dersi sil', child: Icon(Icons.delete_outline_rounded, color: C.red, size: 21)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _addCard(_ProgData d, TeacherRow selTeacher) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTile(icon: Icons.add_circle_outline_rounded, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Yeni Ders Ekle', style: tx(17, w: FontWeight.w600)),
                    Text('Seçili sınıfın programına eklenir', style: tx(12, color: C.sub)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Gün', required: true),
                    AppDropdown<int>(
                      value: _newDay,
                      items: List<int>.generate(6, (i) => i),
                      label: (i) => kDayNames[i],
                      onChanged: (v) => setState(() => _newDay = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Ders Saati', required: true),
                    AppDropdown<int>(
                      value: _newSlot,
                      items: List<int>.generate(6, (i) => i),
                      label: (i) => kLessonTimes[i].$1,
                      onChanged: (v) => setState(() => _newSlot = v),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const FieldLabel('Ders', required: true),
          AppDropdown<String>(
            value: _newSubject,
            items: _kSubjects,
            label: (s) => s,
            onChanged: (v) => setState(() => _newSubject = v),
          ),
          const SizedBox(height: 12),
          const FieldLabel('Konu'),
          AppInput(controller: _newTopic, hint: 'Örn: Türev Uygulamaları'),
          const SizedBox(height: 12),
          const FieldLabel('Öğretmen'),
          AppDropdown<TeacherRow>(
            value: selTeacher,
            items: [_placeholderTeacher, ...d.teachers],
            label: (t) => t.id.isEmpty ? t.fullName : '${t.fullName} • ${t.branch}',
            onChanged: (t) => setState(() => _newTeacherId = t.id.isEmpty ? null : t.id),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Derslik', required: true),
                    AppDropdown<String>(
                      value: _newRoom,
                      items: _kRooms,
                      label: (r) => r,
                      onChanged: (v) => setState(() => _newRoom = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Kontenjan'),
                    AppInput(controller: _newCapacity, hint: '24', keyboardType: TextInputType.number),
                  ],
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: C.redSoft, borderRadius: BorderRadius.circular(12)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline_rounded, color: C.red, size: 17),
                  const SizedBox(width: 7),
                  Expanded(child: Text(_error!, style: tx(12.5, w: FontWeight.w500, color: C.red, h: 1.35))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          PrimaryButton(
            label: _busy ? 'Ekleniyor…' : 'Saati Kaydet ve Ekle',
            height: 46,
            icon: Icons.save_outlined,
            onTap: _busy
                ? null
                : () {
                    ClassRow sel = d.classes.first;
                    for (final c in d.classes) {
                      if (c.id == _classId) sel = c;
                    }
                    _addLesson(d, sel);
                  },
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// 4. RAPORLAR
// ===========================================================================

class _RepData {
  final List<AttendanceRow> log;
  final List<StudentRow> students;
  final List<ClassRow> classes;
  final List<({String studentName, String examTitle, DateTime examDate, double net, double? score, int? rank})> results;
  const _RepData(this.log, this.students, this.classes, this.results);
}

class AdminReports extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  const AdminReports({super.key, required this.profile, required this.onTab});

  @override
  State<AdminReports> createState() => _AdminReportsState();
}

class _AdminReportsState extends State<AdminReports> {
  late Future<_RepData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() => setState(() => _future = _load());

  Future<_RepData> _load() async {
    final log = await Db.fetchAttendanceLog(limit: 1000);
    final students = await Db.fetchStudents();
    final classes = await Db.fetchClasses();
    final results = await Db.fetchAllResults();
    return _RepData(log, students, classes, results);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _adminBar(context, widget.profile, widget.onTab),
        Expanded(
          child: AsyncSection<_RepData>(
            future: _future,
            onRetry: _reload,
            builder: (d) {
              final total = d.log.length;
              final attended = d.log.where((r) => r.status == 0).length;
              final absent = d.log.where((r) => r.status == 1).length;
              final excused = d.log.where((r) => r.status == 2).length;
              final rate = total == 0 ? 0 : (attended / total * 100).round();
              final studentClass = {for (final s in d.students) s.id: s.classId};
              final classStats = <String, ({int records, int absent})>{};
              for (final r in d.log) {
                final cid = studentClass[r.studentId];
                if (cid == null) continue;
                final cur = classStats[cid] ?? (records: 0, absent: 0);
                classStats[cid] = (records: cur.records + 1, absent: cur.absent + (r.status == 1 ? 1 : 0));
              }
              final classesSorted = [...d.classes]..sort((a, b) => (classStats[b.id]?.absent ?? 0).compareTo(classStats[a.id]?.absent ?? 0));
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                children: spaced([
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Devamsızlık & Yoklama', style: tx(19, w: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('Tüm yoklama kayıtlarının özeti ($total kayıt)', style: tx(13, color: C.sub)),
                        const SizedBox(height: 12),
                        TileRow(children: [
                          StatTile(value: total == 0 ? '–' : '%$rate', label: 'Genel Katılım', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 18),
                          StatTile(value: '$attended', label: 'Katıldı', bg: C.lav, valueSize: 16),
                          StatTile(value: '$absent', label: 'Devamsız', bg: C.redSoft, valueColor: C.red, valueSize: 16),
                          StatTile(value: '$excused', label: 'İzinli', bg: C.blueSoft, valueColor: C.blue, valueSize: 16),
                        ]),
                      ],
                    ),
                  ),
                  HeadRow('Sınıf Bazlı Devamsızlık', trailing: Text('${d.classes.length} Sınıf', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
                  if (d.classes.isEmpty)
                    const EmptyBox(text: 'Sınıf kaydı yok.', icon: Icons.meeting_room_outlined)
                  else
                    CardBox(
                      child: Column(
                        children: [
                          for (var i = 0; i < classesSorted.length; i++) ...[
                            if (i > 0) const SizedBox(height: 12),
                            _classStatRow(classesSorted[i], classStats[classesSorted[i].id], d.students.where((s) => s.classId == classesSorted[i].id).length),
                          ],
                        ],
                      ),
                    ),
                  HeadRow('Deneme Sonuçları', trailing: Text('${d.results.length} Sonuç', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
                  if (d.results.isEmpty)
                    const EmptyBox(text: 'Henüz deneme sonucu girilmemiş.', icon: Icons.bar_chart_rounded)
                  else
                    for (final r in d.results.take(10)) ...[
                      CardBox(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            InitialsBadge(text: '${r.rank ?? '–'}', size: 36, bg: C.greenSoft, fg: C.greenDark),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.studentName, style: tx(14, w: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Text('${r.examTitle} • ${trDateShort(r.examDate)}', style: tx(12, color: C.sub)),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('${r.net.toStringAsFixed(2)} Net', style: tx(13, w: FontWeight.w700, color: C.greenDark)),
                                if (r.score != null) Text('${r.score!.toStringAsFixed(1)} Puan', style: tx(11.5, color: C.sub)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (r != d.results.take(10).last) const SizedBox(height: 8),
                    ],
                  HeadRow('Son Yoklama Kayıtları', trailing: Text('Son ${d.log.length > 15 ? 15 : d.log.length}', style: tx(12.5, w: FontWeight.w500, color: C.sub))),
                  if (d.log.isEmpty)
                    const EmptyBox(text: 'Henüz yoklama kaydı yok.', icon: Icons.fact_check_outlined)
                  else
                    for (final r in d.log.take(15)) ...[
                      CardBox(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            InitialsBadge(text: initialsOf(r.studentName), size: 36),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.studentName.isEmpty ? 'Öğrenci' : r.studentName, style: tx(14, w: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${r.subject}${r.topic.isEmpty ? '' : ' • ${r.topic}'} · ${trDateShort(r.date)}',
                                    style: tx(12, color: C.sub),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            StatusChip(r.status, fontSize: 11),
                          ],
                        ),
                      ),
                      if (r != d.log.take(15).last) const SizedBox(height: 8),
                    ],
                ], 12),
              );
            },
          ),
        ),
        PortalNav(items: _adminNav, index: 3, onTap: widget.onTab),
      ],
    );
  }

  Widget _classStatRow(ClassRow c, ({int records, int absent})? stat, int studentCount) {
    final records = stat?.records ?? 0;
    final absent = stat?.absent ?? 0;
    final ratio = records == 0 ? 0.0 : (absent / records).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(c.name, style: tx(14, w: FontWeight.w600))),
            Text('$absent devamsızlık / $records kayıt', style: tx(12, w: FontWeight.w500, color: absent > 0 ? C.red : C.sub)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: C.lav2,
            valueColor: AlwaysStoppedAnimation(absent > 0 ? C.red : C.green),
          ),
        ),
        const SizedBox(height: 5),
        Text('$studentCount öğrenci', style: tx(11.5, color: C.sub)),
      ],
    );
  }
}

// ===========================================================================
// 5. PROFİL
// ===========================================================================

class AdminProfile extends StatefulWidget {
  final Profile profile;
  final ValueChanged<int> onTab;
  final VoidCallback onLogout;
  const AdminProfile({super.key, required this.profile, required this.onTab, required this.onLogout});

  @override
  State<AdminProfile> createState() => _AdminProfileState();
}

class _AdminProfileState extends State<AdminProfile> {
  late Future<({int students, int teachers, int lessons})> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() => setState(() => _future = _load());

  Future<({int students, int teachers, int lessons})> _load() async {
    final s = await Db.fetchStudents();
    final t = await Db.fetchTeachers();
    final l = await Db.fetchLessons();
    return (students: s.length, teachers: t.length, lessons: l.length);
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
        _adminBar(context, p, widget.onTab),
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
                      child: Image.asset(kAdminAvatar, width: 78, height: 78, fit: BoxFit.cover),
                    ),
                    const SizedBox(height: 10),
                    Text(p.fullName, style: tx(19, w: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text(p.title ?? 'Kurum Yöneticisi', style: tx(13, w: FontWeight.w500, color: C.greenDark)),
                    const SizedBox(height: 3),
                    Text(p.email, style: tx(12.5, color: C.sub)),
                  ],
                ),
              ),
              AsyncSection<({int students, int teachers, int lessons})>(
                future: _future,
                onRetry: _reload,
                builder: (d) => TileRow(children: [
                  StatTile(value: '${d.students}', label: 'Öğrenci', bg: C.greenSoft, valueColor: C.greenDark, valueSize: 17),
                  StatTile(value: '${d.teachers}', label: 'Öğretmen', bg: C.lav, valueColor: C.ink, valueSize: 17),
                  StatTile(value: '${d.lessons}', label: 'Haftalık Ders', bg: C.lav, valueColor: C.ink, valueSize: 17),
                ]),
              ),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Yönetici Bilgileri', style: tx(17, w: FontWeight.w600)),
                    const SizedBox(height: 10),
                    _row('Ad Soyad', p.fullName),
                    _row('Ünvan', p.title ?? '–'),
                    _row('E-posta', p.email),
                    _row('Telefon', p.phone ?? '–'),
                    _row('Rol', 'Yönetici'),
                  ],
                ),
              ),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Hesap', style: tx(17, w: FontWeight.w600)),
                    const SizedBox(height: 10),
                    PrimaryButton(label: 'Çıkış Yap', icon: Icons.logout_rounded, bg: C.redSoft, fg: C.red, height: 46, onTap: _logout),
                  ],
                ),
              ),
              Center(child: Text('Hedef Akademi Mobil Portal • v1.0', style: tx(11.5, color: C.sub))),
            ], 12),
          ),
        ),
        PortalNav(items: _adminNav, index: 4, onTap: widget.onTab),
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
