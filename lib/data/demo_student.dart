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
}

String demoWeekdayFor(DateTime date) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];

const demoWeeklySchedule = <String, List<DemoClass>>{
  'Mon': [
    DemoClass('09:00–10:00', 'Data Structures', 'Lecture · CSE Block 204'),
    DemoClass('11:00–13:00', 'Algorithms Lab', 'Practical · CSE Lab 2'),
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

const demoAttendanceDefaults = <String, List<int>>{
  'Data Structures': [23, 25],
  'Discrete Mathematics': [23, 25],
  'Digital Electronics': [23, 25],
  'Communication Skills': [23, 25],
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
    description: 'Semester 2 tuition · sample',
    amount: 82500,
    paidOn: '18 Jul 2026',
    paymentMethod: 'Demo UPI ·•• 2048',
  ),
  DemoReceipt(
    receiptId: 'DEMO-26-00572',
    description: 'Laboratory and student services · sample',
    amount: 35000,
    paidOn: '22 Aug 2026',
    paymentMethod: 'Demo card ·•• 3816',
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
