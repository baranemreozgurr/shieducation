import 'package:supabase_flutter/supabase_flutter.dart';

import '../format.dart';
import 'models.dart';

/// Kullanıcıya gösterilebilir uygulama hatası.
class AppException implements Exception {
  final String message;
  const AppException(this.message);
  @override
  String toString() => message;
}

/// Supabase / ağ hatalarını Türkçe mesaja çevirir.
String errorText(Object e) {
  final msg = switch (e) {
    AppException(:final message) => message,
    PostgrestException(:final message) => message,
    AuthException(:final message) => message,
    _ => e.toString(),
  };
  final low = msg.toLowerCase();
  if (low.contains('invalid login credentials')) return 'E-posta veya şifre hatalı.';
  if (low.contains('email not confirmed')) return 'E-posta adresi henüz onaylanmamış. Yöneticiye başvur.';
  if (low.contains('already registered') || low.contains('already been registered')) {
    return 'Bu e-posta ile kayıtlı bir kullanıcı var.';
  }
  if (low.contains('password should be at least')) return 'Şifre en az 6 karakter olmalı.';
  if (low.contains('unable to validate email') || low.contains('invalid email')) return 'Geçerli bir e-posta adresi gir.';
  if (low.contains('duplicate key') && low.contains('student_no')) return 'Bu öğrenci numarası zaten kayıtlı.';
  if (low.contains('email rate limit')) return 'Çok fazla kayıt denemesi yapıldı. Lütfen biraz sonra tekrar dene.';
  if (low.contains('duplicate key') && low.contains('profiles')) return 'Bu e-posta ile kayıtlı bir kullanıcı var.';
  if (low.contains('duplicate key') && low.contains('code')) return 'Bu öğretmen kodu zaten kayıtlı.';
  if (low.contains('duplicate key') && low.contains('etut_appointments')) return 'Bu seansa zaten randevun var.';
  if (low.contains('failed host lookup') || low.contains('socketexception') || low.contains('clientexception')) {
    return 'Sunucuya bağlanılamadı. İnternet bağlantını kontrol et.';
  }
  if (low.contains('jwt') || low.contains('not authenticated')) return 'Oturum süresi doldu. Tekrar giriş yap.';
  return msg;
}

SupabaseClient get sb => Supabase.instance.client;

String get currentUid => sb.auth.currentUser!.id;

class Db {
  // -------------------------------------------------------------------------
  // Oturum
  // -------------------------------------------------------------------------

  static Future<Profile?> currentProfile() async {
    final user = sb.auth.currentUser;
    if (user == null) return null;
    final row = await sb.from('profiles').select().eq('id', user.id).maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }

  static Future<Profile> signIn(String email, String password) async {
    await sb.auth.signInWithPassword(email: email.trim(), password: password);
    try {
      final p = await currentProfile();
      if (p == null) {
        await sb.auth.signOut();
        throw const AppException('Bu hesabın profili bulunamadı. Yöneticiye başvur.');
      }
      return p;
    } catch (e) {
      if (e is AppException) rethrow;
      await sb.auth.signOut();
      rethrow;
    }
  }

  static Future<void> signOut() => sb.auth.signOut();

  // -------------------------------------------------------------------------
  // Temel okumalar
  // -------------------------------------------------------------------------

  static Future<Map<String, String>> fetchProfileNames() async {
    final rows = await sb.from('profiles').select('id, full_name');
    return {for (final r in rows) r['id'] as String: r['full_name'] as String};
  }

  static Future<Map<String, Profile>> fetchProfiles() async {
    final rows = await sb.from('profiles').select();
    return {for (final r in rows) r['id'] as String: Profile.fromMap(r)};
  }

  static Future<List<ClassRow>> fetchClasses() async {
    final rows = await sb.from('classes').select().order('name');
    return rows.map(ClassRow.fromMap).toList();
  }

  static Future<List<LessonRow>> fetchLessons({String? classId, String? teacherId}) async {
    final base = sb.from('lessons').select();
    final query = classId != null ? base.eq('class_id', classId) : (teacherId != null ? base.eq('teacher_id', teacherId) : base);
    final rows = await query.order('day').order('slot');
    final classes = await fetchClasses();
    final names = await fetchProfileNames();
    final cmap = {for (final c in classes) c.id: c.name};
    return rows.map((r) => LessonRow.fromMap(r, classNames: cmap, profileNames: names)).toList();
  }

  static Future<List<StudentRow>> fetchStudents({String? classId}) async {
    final base = sb.from('students').select();
    final rows = await (classId != null ? base.eq('class_id', classId) : base).order('student_no');
    final profiles = await fetchProfiles();
    final classes = {for (final c in await fetchClasses()) c.id: c.name};
    return rows.map((r) => StudentRow.fromMap(r, classNames: classes, profile: profiles[r['id']])).toList();
  }

  static Future<StudentRow?> fetchStudent(String id) async {
    final row = await sb.from('students').select().eq('id', id).maybeSingle();
    if (row == null) return null;
    final profiles = await fetchProfiles();
    final classes = {for (final c in await fetchClasses()) c.id: c.name};
    return StudentRow.fromMap(row, classNames: classes, profile: profiles[id]);
  }

  static Future<List<TeacherRow>> fetchTeachers() async {
    final rows = await sb.from('teachers').select().order('code');
    final profiles = await fetchProfiles();
    return rows.map((r) => TeacherRow.fromMap(r, profile: profiles[r['id']])).toList();
  }

  static Future<TeacherRow?> fetchTeacher(String id) async {
    final row = await sb.from('teachers').select().eq('id', id).maybeSingle();
    if (row == null) return null;
    final profiles = await fetchProfiles();
    return TeacherRow.fromMap(row, profile: profiles[id]);
  }

  // -------------------------------------------------------------------------
  // Yoklama
  // -------------------------------------------------------------------------

  static Future<List<AttendanceRow>> fetchStudentAttendance(String studentId) async {
    final rows = await sb.from('attendance').select().eq('student_id', studentId).order('date', ascending: false);
    final lessons = {for (final l in await fetchLessons()) l.id: l};
    final names = await fetchProfileNames();
    return rows.map((r) => AttendanceRow.fromMap(r, lessons: lessons, profileNames: names)).toList();
  }

  static Future<Map<String, int>> fetchLessonAttendance(String lessonId, String date) async {
    final rows = await sb.from('attendance').select('student_id, status').eq('lesson_id', lessonId).eq('date', date);
    return {for (final r in rows) r['student_id'] as String: r['status'] as int};
  }

  static Future<void> saveAttendance({
    required String lessonId,
    required String date,
    required Map<String, int> statuses,
  }) async {
    final rows = [
      for (final e in statuses.entries)
        {
          'lesson_id': lessonId,
          'student_id': e.key,
          'date': date,
          'status': e.value,
          'recorded_by': currentUid,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
    ];
    if (rows.isEmpty) return;
    await sb.from('attendance').upsert(rows, onConflict: 'lesson_id,student_id,date');
  }

  /// Yönetici / öğretmen için (RLS hangi kayıtları görebiliyorsa onları döner).
  static Future<List<AttendanceRow>> fetchAttendanceLog({int limit = 500}) async {
    final rows = await sb.from('attendance').select().order('date', ascending: false).limit(limit);
    final lessons = {for (final l in await fetchLessons()) l.id: l};
    final names = await fetchProfileNames();
    return rows.map((r) => AttendanceRow.fromMap(r, lessons: lessons, profileNames: names)).toList();
  }

  // -------------------------------------------------------------------------
  // Etüt
  // -------------------------------------------------------------------------

  static Future<List<EtutSlot>> fetchSlots() async {
    final rows = await sb.from('etut_slot_availability').select().order('date').order('start_time');
    return rows.map(EtutSlot.fromMap).toList();
  }

  static Future<List<AppointmentRow>> fetchAppointments({String? studentId}) async {
    final base = sb.from('etut_appointments').select();
    final rows = await (studentId != null ? base.eq('student_id', studentId) : base).order('created_at', ascending: false);
    final slots = {for (final s in await fetchSlots()) s.id: s};
    final names = await fetchProfileNames();
    return rows.map((r) => AppointmentRow.fromMap(r, slots: slots, profileNames: names)).toList();
  }

  static Future<void> bookSlot({required String slotId, required String studentId, String? note}) async {
    await sb.from('etut_appointments').insert({
      'slot_id': slotId,
      'student_id': studentId,
      'status': 'confirmed',
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
  }

  static Future<void> updateAppointmentStatus(String appointmentId, String status) async {
    await sb.from('etut_appointments').update({'status': status}).eq('id', appointmentId);
  }

  /// İptal edilen randevuyu siler; böylece öğrenci aynı seansa yeniden randevu alabilir.
  static Future<void> deleteAppointment(String appointmentId) async {
    await sb.from('etut_appointments').delete().eq('id', appointmentId);
  }

  static Future<void> createSlot({
    required String teacherId,
    required DateTime date,
    required String startTime,
    required String endTime,
    required String room,
    required String topic,
    required int capacity,
  }) async {
    await sb.from('etut_slots').insert({
      'teacher_id': teacherId,
      'date': isoDate(date),
      'start_time': startTime,
      'end_time': endTime,
      'room': room.trim(),
      'topic': topic.trim(),
      'capacity': capacity,
      'status': 'open',
    });
  }

  static Future<void> setSlotStatus(String slotId, String status) async {
    await sb.from('etut_slots').update({'status': status}).eq('id', slotId);
  }

  // -------------------------------------------------------------------------
  // Denemeler / sonuçlar
  // -------------------------------------------------------------------------

  static Future<List<ExamRow>> fetchExams() async {
    final rows = await sb.from('exams').select().order('exam_date');
    return rows.map(ExamRow.fromMap).toList();
  }

  static Future<List<ResultRow>> fetchResults(String studentId) async {
    final rows = await sb.from('exam_results').select().eq('student_id', studentId);
    final exams = {for (final e in await fetchExams()) e.id: e};
    final list = rows.map((r) => ResultRow.fromMap(r, exams: exams)).toList();
    list.sort((a, b) => a.examDate.compareTo(b.examDate));
    return list;
  }

  /// Yönetici raporu: tüm sonuçlar (öğrenci adıyla).
  static Future<List<({String studentName, String examTitle, DateTime examDate, double net, double? score, int? rank})>>
      fetchAllResults() async {
    final rows = await sb.from('exam_results').select();
    final exams = {for (final e in await fetchExams()) e.id: e};
    final names = await fetchProfileNames();
    final list = [
      for (final r in rows)
        if (exams[r['exam_id']] != null)
          (
            studentName: names[r['student_id']] ?? '',
            examTitle: exams[r['exam_id']]!.title,
            examDate: exams[r['exam_id']]!.examDate,
            net: (r['net'] as num?)?.toDouble() ?? 0,
            score: (r['score'] as num?)?.toDouble(),
            rank: (r['rank'] as num?)?.toInt(),
          ),
    ];
    list.sort((a, b) => a.rank == null || b.rank == null ? 0 : a.rank!.compareTo(b.rank!));
    return list;
  }

  // -------------------------------------------------------------------------
  // Yönetici: kullanıcı oluşturma
  // -------------------------------------------------------------------------

  static String _autoNo(String prefix, int digits) {
    final n = DateTime.now().millisecondsSinceEpoch % (1 << (digits * 3));
    return '$prefix${n.toString().padLeft(digits, '0')}';
  }

  /// Yeni auth kullanıcısını veritabanı fonksiyonuyla açar (e-posta gönderilmez, anında onaylıdır).
  static Future<String> _createAuthUser(String email, String password, String fullName) async {
    final res = await sb.rpc('admin_create_user', params: {
      'p_email': email,
      'p_password': password,
      'p_full_name': fullName,
    });
    final id = res?.toString() ?? '';
    if (id.isEmpty) throw const AppException('Kullanıcı hesabı oluşturulamadı.');
    return id;
  }

  static Future<void> createStudentAccount({
    required String fullName,
    required String email,
    required String password,
    String? classId,
    String? className,
    String? studentNo,
    String? examType,
    String? package,
    String? parentName,
    String? parentPhone,
  }) async {
    final e = email.trim().toLowerCase();
    final existing = await sb.from('profiles').select('id').eq('email', e).maybeSingle();
    if (existing != null) throw const AppException('Bu e-posta ile kayıtlı bir kullanıcı var.');
    final no = (studentNo == null || studentNo.trim().isEmpty) ? _autoNo('2026', 4) : studentNo.trim();
    final noCheck = await sb.from('students').select('id').eq('student_no', no).maybeSingle();
    if (noCheck != null) throw const AppException('Bu öğrenci numarası zaten kayıtlı.');
    final uid = await _createAuthUser(e, password, fullName.trim());
    try {
      await sb.from('profiles').insert({
        'id': uid,
        'role': 'student',
        'full_name': fullName.trim(),
        'email': e,
        'title': className,
      });
      await sb.from('students').insert({
        'id': uid,
        'student_no': no,
        'class_id': classId,
        'exam_type': examType,
        'package': package,
        'parent_name': (parentName ?? '').trim().isEmpty ? null : parentName!.trim(),
        'parent_phone': (parentPhone ?? '').trim().isEmpty ? null : parentPhone!.trim(),
      });
    } catch (_) {
      try {
        await sb.from('profiles').delete().eq('id', uid);
      } catch (_) {}
      rethrow;
    }
  }

  static Future<void> createTeacherAccount({
    required String fullName,
    required String email,
    required String password,
    required String branch,
    String? title,
    String? code,
    int weeklyHours = 0,
  }) async {
    final e = email.trim().toLowerCase();
    final existing = await sb.from('profiles').select('id').eq('email', e).maybeSingle();
    if (existing != null) throw const AppException('Bu e-posta ile kayıtlı bir kullanıcı var.');
    final t = (title == null || title.trim().isEmpty) ? branch.trim() : title.trim();
    final c = (code == null || code.trim().isEmpty) ? _autoNo('T-', 3) : code.trim().toUpperCase();
    final codeCheck = await sb.from('teachers').select('id').eq('code', c).maybeSingle();
    if (codeCheck != null) throw const AppException('Bu öğretmen kodu zaten kayıtlı.');
    final uid = await _createAuthUser(e, password, fullName.trim());
    try {
      await sb.from('profiles').insert({
        'id': uid,
        'role': 'teacher',
        'full_name': fullName.trim(),
        'email': e,
        'title': t,
      });
      await sb.from('teachers').insert({
        'id': uid,
        'branch': branch.trim(),
        'title': t,
        'code': c,
        'weekly_hours': weeklyHours,
        'is_active': true,
      });
    } catch (_) {
      try {
        await sb.from('profiles').delete().eq('id', uid);
      } catch (_) {}
      rethrow;
    }
  }

  // -------------------------------------------------------------------------
  // Yönetici: ders programı
  // -------------------------------------------------------------------------

  static Future<void> createLesson({
    required int day,
    required int slot,
    required String classId,
    required String subject,
    required String topic,
    String? teacherId,
    required String room,
    int capacity = 24,
  }) async {
    await sb.from('lessons').insert({
      'day': day,
      'slot': slot,
      'class_id': classId,
      'subject': subject.trim(),
      'topic': topic.trim(),
      'teacher_id': teacherId,
      'room': room.trim(),
      'capacity': capacity,
    });
  }

  static Future<void> deleteLesson(String id) async {
    await sb.from('lessons').delete().eq('id', id);
  }
}
