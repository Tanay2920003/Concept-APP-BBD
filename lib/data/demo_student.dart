class DemoStudent {
  const DemoStudent({
    required this.name,
    required this.enrollmentId,
    required this.program,
    required this.school,
    required this.batch,
    required this.year,
    required this.semester,
    required this.feesBilled,
    required this.feesPaid,
    required this.dueDate,
  });

  final String name;
  final String enrollmentId;
  final String program;
  final String school;
  final String batch;
  final String year;
  final String semester;
  final int feesBilled;
  final int feesPaid;
  final String dueDate;

  int get balanceDue => feesBilled - feesPaid;
}

class DemoReceipt {
  const DemoReceipt({
    required this.receiptId,
    required this.description,
    required this.amount,
    required this.paidOn,
    required this.paymentMethod,
  });

  final String receiptId;
  final String description;
  final int amount;
  final String paidOn;
  final String paymentMethod;
}

class DemoClass {
  const DemoClass(this.time, this.title, this.location);

  final String time;
  final String title;
  final String location;

  int get startMinute => _minutes(time.split('–').first);
  int get endMinute => _minutes(time.split('–').last);

  /// 'Lecture', 'Tutorial', 'Practical' or 'Seminar'.
  String get kind => location.split(' · ').first;
  String get room => location.split(' · ').last;

  static int _minutes(String clock) {
    final parts = clock.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}

/// A class placed on a real date, so the UI can say "now" or "starts in".
class ScheduledClass {
  const ScheduledClass(this.details, this.start, this.end);

  final DemoClass details;
  final DateTime start;
  final DateTime end;

  bool isOngoing(DateTime now) => !now.isBefore(start) && now.isBefore(end);

  double progress(DateTime now) =>
      (now.difference(start).inSeconds / end.difference(start).inSeconds).clamp(
        0.0,
        1.0,
      );
}

List<ScheduledClass> classesOn(DateTime date) => [
  for (final item in demoWeeklySchedule[demoWeekdayFor(date)] ?? const [])
    ScheduledClass(
      item,
      DateTime(date.year, date.month, date.day, 0, item.startMinute),
      DateTime(date.year, date.month, date.day, 0, item.endMinute),
    ),
];

/// The class happening now, or the next one within a week.
ScheduledClass? currentOrNextClass(DateTime now) {
  for (var offset = 0; offset <= 7; offset++) {
    final date = DateTime(now.year, now.month, now.day + offset);
    for (final item in classesOn(date)) {
      if (item.end.isAfter(now)) return item;
    }
  }
  return null;
}

String demoWeekdayFor(DateTime date) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];

const demoWeeklySchedule = <String, List<DemoClass>>{
  'Mon': [
    DemoClass('09:00–10:00', 'Data Structures', 'Lecture · CSE Block 204'),
    DemoClass('11:00–13:00', 'Data Structures Lab', 'Practical · CSE Lab 2'),
    DemoClass('14:00–15:00', 'Database Systems', 'Lecture · Block C 106'),
  ],
  'Tue': [
    DemoClass('09:00–10:00', 'Discrete Mathematics', 'Lecture · Block B 212'),
    DemoClass('10:30–12:30', 'Database Systems Lab', 'Practical · CSE Lab 1'),
    DemoClass('14:00–15:00', 'Computer Networks', 'Lecture · Block C 106'),
  ],
  'Wed': [
    DemoClass('10:00–11:00', 'Data Structures', 'Tutorial · CSE Block 204'),
    DemoClass('11:30–12:30', 'Operating Systems', 'Lecture · Block A 108'),
  ],
  'Thu': [
    DemoClass('09:00–10:00', 'Computer Networks', 'Lecture · Block C 106'),
    DemoClass('12:00–14:00', 'Operating Systems Lab', 'Practical · CSE Lab 3'),
    DemoClass(
      '15:00–16:00',
      'Professional Communication',
      'Seminar · Block D 302',
    ),
  ],
  'Fri': [
    DemoClass('09:30–10:30', 'Discrete Mathematics', 'Tutorial · Block B 212'),
    DemoClass('11:00–12:00', 'Database Systems', 'Lecture · Block C 106'),
  ],
  'Sat': [],
  'Sun': [],
};

/// Attended and held class counts per current course.
const demoAttendanceDefaults = <String, List<int>>{
  'Data Structures': [27, 30],
  'Database Systems': [20, 28],
  'Computer Networks': [19, 23],
  'Operating Systems': [18, 24],
  'Discrete Mathematics': [21, 24],
  'Professional Communication': [11, 12],
};

const attendanceTarget = 75;

/// Classes that can be missed in a row while staying at the 75% target.
int classesCanMiss(int attended, int held) {
  final spare = 4 * attended - 3 * held;
  return spare <= 0 ? 0 : spare ~/ 3;
}

/// Classes to attend in a row to get back to the 75% target.
int classesNeeded(int attended, int held) {
  final shortfall = 3 * held - 4 * attended;
  return shortfall <= 0 ? 0 : shortfall;
}

class DemoGrade {
  const DemoGrade(this.course, this.credits, this.grade, this.points);
  final String course;
  final int credits;
  final String grade;
  final double points;
}

class DemoSemester {
  const DemoSemester(this.name, this.grades);
  final String name;
  final List<DemoGrade> grades;

  int get credits => grades.fold(0, (sum, item) => sum + item.credits);
  double get sgpa =>
      grades.fold(0.0, (sum, item) => sum + item.credits * item.points) /
      credits;
}

const demoSemesters = <DemoSemester>[
  DemoSemester('Semester 1', [
    DemoGrade('Engineering Mathematics I', 4, 'B+', 7.9),
    DemoGrade('Engineering Physics', 4, 'B+', 7.6),
    DemoGrade('Programming in C', 4, 'A', 8.8),
    DemoGrade('Basic Electrical Engineering', 3, 'A−', 8.1),
  ]),
  DemoSemester('Semester 2', [
    DemoGrade('Object-Oriented Programming', 4, 'A', 8.7),
    DemoGrade('Engineering Mathematics II', 4, 'A−', 8.3),
    DemoGrade('Digital Electronics', 3, 'B+', 7.8),
    DemoGrade('Communication Skills', 3, 'A+', 9.0),
  ]),
];

const demoCurrentCredits = 20;

int get demoCompletedCredits =>
    demoSemesters.fold(0, (sum, item) => sum + item.credits);

double get demoCgpa =>
    demoSemesters.fold(0.0, (sum, item) => sum + item.sgpa * item.credits) /
    demoCompletedCredits;

/// CGPA after this semester if it ends with [sgpa].
double projectedCgpa(double sgpa) =>
    (demoCgpa * demoCompletedCredits + sgpa * demoCurrentCredits) /
    (demoCompletedCredits + demoCurrentCredits);

class AcademicDate {
  const AcademicDate(this.year, this.month, this.day, this.title);
  final int year;
  final int month;
  final int day;
  final String title;

  DateTime get date => DateTime(year, month, day);
}

const demoAcademicDates = <AcademicDate>[
  AcademicDate(2027, 1, 5, 'Lab records due'),
  AcademicDate(2027, 1, 18, 'Mid-term exams'),
  AcademicDate(2027, 4, 12, 'End-term exams'),
  AcademicDate(2027, 4, 30, 'Semester closes'),
];

const demoHolidays = <AcademicDate>[
  AcademicDate(2027, 1, 26, 'Republic Day'),
  AcademicDate(2027, 3, 22, 'Holi'),
  AcademicDate(2027, 8, 15, 'Independence Day'),
];

/// Whole calendar days from [from] to [to], ignoring the time of day.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String shortDate(DateTime date) => '${date.day} ${_months[date.month - 1]}';

String fullDate(DateTime date) => '${shortDate(date)} ${date.year}';

String relativeDay(DateTime date, DateTime now) =>
    switch (daysBetween(now, date)) {
      0 => 'Today',
      1 => 'Tomorrow',
      -1 => 'Yesterday',
      _ => shortDate(date),
    };

Map<String, List<int>> copyDemoAttendance(Map<String, List<int>> source) => {
  for (final entry in source.entries) entry.key: List<int>.from(entry.value),
};

int attendancePercentage(Map<String, List<int>> attendance) {
  var attended = 0;
  var total = 0;
  for (final record in attendance.values) {
    if (record.length < 2) continue;
    attended += record[0];
    total += record[1];
  }
  if (total == 0) return 0;
  return (attended * 100 / total).round();
}

const demoStudent = DemoStudent(
  name: 'Aarav Student',
  enrollmentId: 'BBDU-DEMO-2025-1042',
  program: 'B.Tech · Computer Science & Engineering',
  school: 'School of Engineering',
  batch: '2025–2029',
  year: 'Year 2',
  semester: 'Semester 3',
  feesBilled: 165000,
  feesPaid: 117500,
  dueDate: '15 Jan 2027',
);

const demoReceipts = <DemoReceipt>[
  DemoReceipt(
    receiptId: 'DEMO-26-00418',
    description: 'Semester 2 tuition',
    amount: 82500,
    paidOn: '18 Jul 2026',
    paymentMethod: 'Demo UPI •• 2048',
  ),
  DemoReceipt(
    receiptId: 'DEMO-26-00572',
    description: 'Laboratory and student services',
    amount: 35000,
    paidOn: '22 Aug 2026',
    paymentMethod: 'Demo card •• 3816',
  ),
];

String formatRupees(int amount) {
  final digits = amount.toString();
  if (digits.length <= 3) return '₹$digits';
  final lastThree = digits.substring(digits.length - 3);
  final leading = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  for (var end = leading.length; end > 0; end -= 2) {
    final start = (end - 2).clamp(0, end);
    groups.insert(0, leading.substring(start, end));
  }
  return '₹${groups.join(',')},$lastThree';
}
