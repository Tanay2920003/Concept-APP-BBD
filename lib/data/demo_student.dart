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
