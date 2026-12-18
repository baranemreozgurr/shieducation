import '../format.dart';

String _s(dynamic v) => v?.toString() ?? '';
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
DateTime _date(dynamic v) => DateTime.parse(v.toString());

class Profile {
  final String id;
  final String role; // admin | teacher | student
  final String fullName;
  final String email;
  final String? title;
  final String? phone;
  const Profile({
    required this.id,
    required this.role,
    required this.fullName,
    required this.email,
    this.title,
    this.phone,
  });

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: _s(m['id']),
        role: _s(m['role']),
        fullName: _s(m['full_name']),
        email: _s(m['email']),
        title: m['title'] as String?,
        phone: m['phone'] as String?,
      );
}

class ClassRow {
  final String id;
  final String name;
  final String? grade;
  final int capacity;
  const ClassRow({required this.id, required this.name, this.grade, this.capacity = 24});

  factory ClassRow.fromMap(Map<String, dynamic> m) => ClassRow(
        id: _s(m['id']),
        name: _s(m['name']),
        grade: m['grade'] as String?,
        capacity: _i(m['capacity']),
      );
}

class LessonRow {
  final String id;
  final int day;
  final int slot;
  final String classId;
  final String className;
  final String subject;
  final String topic;
  final String? teacherId;
  final String teacherName;
  final String room;
  final int capacity;

  const LessonRow({
    required this.id,
    required this.day,
    required this.slot,
    required this.classId,
    required this.className,
    required this.subject,
    required this.topic,
    this.teacherId,
    required this.teacherName,
    required this.room,
    this.capacity = 24,
  });

  String get timeRange => slotRange(slot);

  factory LessonRow.fromMap(
    Map<String, dynamic> m, {
    Map<String, String> classNames = const {},
    Map<String, String> profileNames = const {},
  }) =>
      LessonRow(
        id: _s(m['id']),
        day: _i(m['day']),
        slot: _i(m['slot']),
        classId: _s(m['class_id']),
        className: classNames[_s(m['class_id'])] ?? '',
        subject: _s(m['subject']),
        topic: _s(m['topic']),
        teacherId: m['teacher_id'] as String?,
        teacherName: profileNames[_s(m['teacher_id'])] ?? '',
        room: _s(m['room']),
        capacity: _i(m['capacity']),
      );
}

class StudentRow {
  final String id;
  final String fullName;
  final String email;
  final String studentNo;
  final String? classId;
  final String className;
  final String? examType;
  final String? package;
  final String? parentName;
  final String? parentPhone;
  final String? advisorName;

  const StudentRow({
    required this.id,
    required this.fullName,
    required this.email,
    required this.studentNo,
    this.classId,
    this.className = '',
    this.examType,
    this.package,
    this.parentName,
    this.parentPhone,
    this.advisorName,
  });

  factory StudentRow.fromMap(
    Map<String, dynamic> m, {
    Map<String, String> classNames = const {},
    Profile? profile,
  }) =>
      StudentRow(
        id: _s(m['id']),
        fullName: profile?.fullName ?? '',
        email: profile?.email ?? '',
        studentNo: _s(m['student_no']),
        classId: m['class_id'] as String?,
        className: classNames[_s(m['class_id'])] ?? profile?.title ?? '',
        examType: m['exam_type'] as String?,
        package: m['package'] as String?,
        parentName: m['parent_name'] as String?,
        parentPhone: m['parent_phone'] as String?,
        advisorName: m['advisor_name'] as String?,
      );
}

class TeacherRow {
  final String id;
  final String fullName;
  final String email;
  final String branch;
  final String title;
  final String code;
  final int weeklyHours;
  final bool isActive;

  const TeacherRow({
    required this.id,
    required this.fullName,
    required this.email,
    required this.branch,
    required this.title,
    required this.code,
    this.weeklyHours = 0,
    this.isActive = true,
  });

  factory TeacherRow.fromMap(Map<String, dynamic> m, {Profile? profile}) => TeacherRow(
        id: _s(m['id']),
        fullName: profile?.fullName ?? '',
        email: profile?.email ?? '',
        branch: _s(m['branch']),
        title: _s(m['title']),
        code: _s(m['code']),
        weeklyHours: _i(m['weekly_hours']),
        isActive: m['is_active'] as bool? ?? true,
      );
}

class AttendanceRow {
  final String id;
  final String lessonId;
  final String studentId;
  final String studentName;
  final DateTime date;
  final int status; // 0 katıldı, 1 devamsız, 2 izinli
  final String note;
  final String subject;
  final String topic;
  final String teacherName;
  final String room;

  const AttendanceRow({
    required this.id,
    required this.lessonId,
    required this.studentId,
    this.studentName = '',
    required this.date,
    required this.status,
    this.note = '',
    this.subject = '',
    this.topic = '',
    this.teacherName = '',
    this.room = '',
  });

  String get statusText => status == 0 ? 'Katıldı' : status == 1 ? 'Devamsız' : 'İzinli / Raporlu';

  factory AttendanceRow.fromMap(
    Map<String, dynamic> m, {
    Map<String, LessonRow> lessons = const {},
    Map<String, String> profileNames = const {},
  }) {
    final l = lessons[_s(m['lesson_id'])];
    return AttendanceRow(
      id: _s(m['id']),
      lessonId: _s(m['lesson_id']),
      studentId: _s(m['student_id']),
      studentName: profileNames[_s(m['student_id'])] ?? '',
      date: _date(m['date']),
      status: _i(m['status']),
      note: _s(m['note']),
      subject: l?.subject ?? '',
      topic: l?.topic ?? '',
      teacherName: l?.teacherName ?? '',
      room: l?.room ?? '',
    );
  }
}

class EtutSlot {
  final String id;
  final String teacherId;
  final String teacherName;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String room;
  final String topic;
  final int capacity;
  final String status; // open | closed
  final int booked;

  const EtutSlot({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.topic,
    required this.capacity,
    required this.status,
    required this.booked,
  });

  bool get isOpen => status == 'open';
  int get remaining => (capacity - booked).clamp(0, 999);
  String get timeRange => '$startTime – $endTime';

  factory EtutSlot.fromMap(Map<String, dynamic> m) => EtutSlot(
        id: _s(m['id']),
        teacherId: _s(m['teacher_id']),
        teacherName: _s(m['teacher_name']),
        date: _date(m['date']),
        startTime: _s(m['start_time']),
        endTime: _s(m['end_time']),
        room: _s(m['room']),
        topic: _s(m['topic']),
        capacity: _i(m['capacity']),
        status: _s(m['status']),
        booked: _i(m['booked']),
      );
}

class AppointmentRow {
  final String id;
  final String slotId;
  final String studentId;
  final String studentName;
  final String status; // pending | confirmed | completed | cancelled
  final String note;
  final EtutSlot? slot;

  const AppointmentRow({
    required this.id,
    required this.slotId,
    required this.studentId,
    required this.studentName,
    required this.status,
    this.note = '',
    this.slot,
  });

  String get statusText => switch (status) {
        'pending' => 'Bekliyor',
        'confirmed' => 'Onaylandı',
        'completed' => 'Tamamlandı',
        'cancelled' => 'İptal',
        _ => status,
      };

  factory AppointmentRow.fromMap(
    Map<String, dynamic> m, {
    Map<String, EtutSlot> slots = const {},
    Map<String, String> profileNames = const {},
  }) =>
      AppointmentRow(
        id: _s(m['id']),
        slotId: _s(m['slot_id']),
        studentId: _s(m['student_id']),
        studentName: profileNames[_s(m['student_id'])] ?? '',
        status: _s(m['status']),
        note: _s(m['note']),
        slot: slots[_s(m['slot_id'])],
      );
}

class ExamRow {
  final String id;
  final String title;
  final String examType;
  final DateTime examDate;
  final String startTime;
  final String location;
  final int durationMin;
  final String? classId;
  final String status; // upcoming | done

  const ExamRow({
    required this.id,
    required this.title,
    required this.examType,
    required this.examDate,
    required this.startTime,
    required this.location,
    required this.durationMin,
    this.classId,
    required this.status,
  });

  bool get isDone => status == 'done';

  /// Bugünden kaç gün sonra (negatif = geçmiş)
  int get daysFromToday => dateOnly(examDate).difference(dateOnly(DateTime.now())).inDays;

  factory ExamRow.fromMap(Map<String, dynamic> m) => ExamRow(
        id: _s(m['id']),
        title: _s(m['title']),
        examType: _s(m['exam_type']),
        examDate: _date(m['exam_date']),
        startTime: _s(m['start_time']),
        location: _s(m['location']),
        durationMin: _i(m['duration_min']),
        classId: m['class_id'] as String?,
        status: _s(m['status']),
      );
}

class ResultRow {
  final String id;
  final String examId;
  final String examTitle;
  final DateTime examDate;
  final double net;
  final double? score;
  final int? rank;

  const ResultRow({
    required this.id,
    required this.examId,
    required this.examTitle,
    required this.examDate,
    required this.net,
    this.score,
    this.rank,
  });

  factory ResultRow.fromMap(
    Map<String, dynamic> m, {
    Map<String, ExamRow> exams = const {},
  }) {
    final e = exams[_s(m['exam_id'])];
    return ResultRow(
      id: _s(m['id']),
      examId: _s(m['exam_id']),
      examTitle: e?.title ?? '',
      examDate: e?.examDate ?? _date(m['created_at']),
      net: _d(m['net']),
      score: m['score'] == null ? null : _d(m['score']),
      rank: m['rank'] == null ? null : _i(m['rank']),
    );
  }
}
