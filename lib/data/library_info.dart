/// Opening hours published on the university library page: weekdays, plus the
/// second and fifth Saturdays, 9 AM to 5 PM.
bool libraryOpensOn(DateTime date) {
  if (date.weekday == DateTime.sunday) return false;
  if (date.weekday != DateTime.saturday) return true;
  final week = (date.day - 1) ~/ 7 + 1;
  return week == 2 || week == 5;
}

({bool open, String message}) libraryStatus(DateTime now) {
  const opens = 9, closes = 17;
  if (libraryOpensOn(now) && now.hour < opens) {
    return (open: false, message: 'Opens today at 9 AM');
  }
  if (libraryOpensOn(now) && now.hour < closes) {
    return (open: true, message: 'Open until 5 PM');
  }
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  var next = DateTime(now.year, now.month, now.day + 1);
  var ahead = 1;
  while (!libraryOpensOn(next)) {
    next = DateTime(next.year, next.month, next.day + 1);
    ahead++;
  }
  final day = ahead == 1 ? 'tomorrow' : 'on ${days[next.weekday - 1]}';
  return (open: false, message: 'Closed now. Opens $day at 9 AM');
}

/// A sample loan. Dates are relative to today so the demo never looks stale.
class LibraryLoan {
  const LibraryLoan(this.id, this.title, this.author, this.dueInDays);
  final String id;
  final String title;
  final String author;
  final int dueInDays;

  DateTime dueDate(DateTime now) =>
      DateTime(now.year, now.month, now.day + dueInDays);
}

const demoLoans = <LibraryLoan>[
  LibraryLoan('loan-1', 'Database System Concepts', 'Silberschatz', 2),
  LibraryLoan('loan-2', 'Introduction to Algorithms', 'Cormen', 9),
  LibraryLoan('loan-3', 'Computer Networks', 'Tanenbaum', 16),
];
