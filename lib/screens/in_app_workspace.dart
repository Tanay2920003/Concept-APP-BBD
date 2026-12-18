import 'package:flutter/material.dart';

import '../data/bbdu_data.dart';
import '../data/campus_locations.dart';
import '../data/demo_student.dart';
import '../services/bbdu_public_site.dart';

const _ink = Color(0xFF183D35);
const _navy = Color(0xFF183D35);
const _red = Color(0xFFC4E66B);
const _canvas = Color(0xFFF7F5EF);
const _muted = Color(0xFF65756B);
const _line = Color(0xFFD9DFD4);
const _blueWash = Color(0xFFE9EEE8);
const _redWash = Color(0xFFFFF0D3);

class InAppWorkspaceScreen extends StatefulWidget {
  const InAppWorkspaceScreen({
    super.key,
    required this.entry,
    required this.notices,
    required this.onOpenStudentCenter,
    required this.onOpenCampusMap,
    required this.onOpenEntry,
    required this.isSaved,
    required this.onToggleSaved,
  });

  final AppEntry entry;
  final List<AppEntry> notices;
  final ValueChanged<int> onOpenStudentCenter;
  final VoidCallback onOpenCampusMap;
  final ValueChanged<AppEntry> onOpenEntry;
  final bool isSaved;
  final VoidCallback onToggleSaved;

  @override
  State<InAppWorkspaceScreen> createState() => _InAppWorkspaceScreenState();
}

class _InAppWorkspaceScreenState extends State<InAppWorkspaceScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _messageController = TextEditingController();
  String _selectedGrievance = 'Academic support';
  String _resourceQuery = '';
  bool _interestSaved = false;
  late final Future<String?>? _noticeBodyFuture;

  @override
  void initState() {
    super.initState();
    _noticeBodyFuture = widget.entry.type == EntryType.notice
        ? BbduPublicSite.fetchNoticeBody(widget.entry)
        : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  void _saveLocalDraft(String label) {
    if (_nameController.text.trim().isEmpty) {
      _showMessage('Add your name to save this demo draft.');
      return;
    }
    setState(() => _interestSaved = true);
    _showMessage('$label saved on this demo screen. Nothing was submitted.');
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _canvas,
        foregroundColor: _ink,
        title: Text(entry.type == EntryType.notice ? 'Notice' : 'BBDU One'),
        titleTextStyle: const TextStyle(
          color: _ink,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
        actions: [
          IconButton(
            tooltip: widget.isSaved ? 'Remove saved item' : 'Save item',
            onPressed: widget.onToggleSaved,
            icon: Icon(
              widget.isSaved
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: widget.isSaved ? _red : _ink,
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
            sliver: SliverList.list(
              children: [
                _hero(entry),
                const SizedBox(height: 18),
                _content(entry),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(AppEntry entry) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_navy, Color(0xFF28594D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C071A3D),
            blurRadius: 22,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(entry.icon, color: Colors.white, size: 23),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  entry.category.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFDAE6F6),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.15,
                  ),
                ),
              ),
              const _DemoPill(),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            entry.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              height: 1.12,
              fontWeight: FontWeight.w800,
              letterSpacing: -.55,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            entry.subtitle,
            style: const TextStyle(
              color: Color(0xFFDAE6F6),
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            entry.description,
            style: const TextStyle(
              color: Color(0xFFF1F5FB),
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(AppEntry entry) {
    if (entry.type == EntryType.program) return _programContent(entry);
    if (entry.type == EntryType.notice) return _noticeContent();
    if (entry.type == EntryType.place) return _placeContent(entry);
    if (entry.type == EntryType.club) return _clubContent(entry);

    switch (entry.id) {
      case 'service-admissions':
        return _entryDirectory(
          title: 'Explore programs',
          subtitle: 'Browse the programs included in this BBDU concept.',
          items: programs,
        );
      case 'service-fees':
        return _feesContent();
      case 'service-results':
        return _resultsContent();
      case 'service-notices':
      case 'service-exam-notices':
        return _noticeContent();
      case 'service-calendar':
      case 'service-holidays':
        return _calendarContent(entry.id == 'service-holidays');
      case 'service-library':
      case 'service-digital-library':
      case 'service-elearning':
        return _libraryContent();
      case 'service-grievance':
        return _grievanceContent();
      case 'service-antiragging':
        return _safetyContent();
      case 'service-contact':
        return _contactContent();
      case 'service-placements':
        return _placementsContent();
      case 'service-clubs':
        return _entryDirectory(
          title: 'Student communities',
          subtitle: 'A campus directory based on communities listed by BBDU.',
          items: clubs,
        );
      case 'service-exam-login':
      case 'service-student-support':
      case 'service-erp':
        return _studentServicesContent();
      case 'service-hostel-rules':
        return _infoContent('Residence life', Icons.bed_rounded, const [
          (
            'Before you arrive',
            'Review residence eligibility, room allocation and current session instructions with the university.',
          ),
          (
            'Everyday essentials',
            'Keep your student identity available, follow visitor timings and use the campus support desk for residence questions.',
          ),
          (
            'Demo experience',
            'A future BBDU One version can hold residence notices, maintenance requests and dining schedules here.',
          ),
        ], 'Concept guide · confirm current policies with BBDU.');
      case 'service-certificate-courses':
        return _infoContent(
          'Short learning paths',
          Icons.workspace_premium_rounded,
          const [
            (
              'Explore by interest',
              'Programming · analytics · communication · leadership · marketing',
            ),
            (
              'Plan your term',
              'See availability, learning hours and school approval in one place.',
            ),
            (
              'Next step',
              'Ask your school office which certificate courses are currently open to your batch.',
            ),
          ],
          'Availability changes by session.',
        );
      case 'service-fee-brochure':
        return _infoContent(
          'Fee planning',
          Icons.receipt_long_rounded,
          const [
            (
              'Review your course',
              'Program fee schedules differ by course, year and admission category.',
            ),
            (
              'Plan payments',
              'A single in-app fee view can combine billed, paid and upcoming amounts.',
            ),
            (
              'Sample account',
              'Open the fictional student fee ledger included with this concept.',
            ),
          ],
          'Amounts in the student ledger are fictional examples.',
          actionLabel: 'View sample fees',
          onAction: () => widget.onOpenStudentCenter(1),
        );
      case 'service-downloads':
      case 'service-self-disclosure':
        return _documentsContent(entry);
      case 'service-alumni':
        return _alumniContent();
      default:
        return _infoContent('A campus service, in one place', entry.icon, [
          ('Overview', entry.description),
          (
            'In-app concept',
            'This space is designed to keep BBDU information and common next steps inside BBDU One.',
          ),
          (
            'Live service',
            'Secure records and official submissions need an authorized university connection.',
          ),
        ], 'Concept preview · sample information only.');
    }
  }

  Widget _programContent(AppEntry entry) {
    final facts = <(String, String)>[
      if (entry.level != null) ('Study level', entry.level!),
      if (entry.duration != null) ('Duration', entry.duration!),
      if (entry.programFee != null) ('Published fee', entry.programFee!),
      if (entry.eligibility != null) ('Eligibility', entry.eligibility!),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Program snapshot',
          'A clear starting point for your course research.',
        ),
        if (facts.isNotEmpty) ...[const SizedBox(height: 10), _factCard(facts)],
        const SizedBox(height: 20),
        _sectionTitle(
          'Save an interest draft',
          'Keep a reminder in this demo before you speak with admissions.',
        ),
        const SizedBox(height: 10),
        _formCard(
          children: [
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Your name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone (optional)',
                prefixIcon: Icon(Icons.phone_iphone_rounded),
              ),
            ),
            const SizedBox(height: 13),
            _primaryButton(
              label: _interestSaved ? 'Draft saved' : 'Save interest draft',
              icon: _interestSaved
                  ? Icons.check_rounded
                  : Icons.bookmark_add_outlined,
              onPressed: () => _saveLocalDraft('Program interest'),
            ),
            const SizedBox(height: 9),
            const _Footnote(
              'Saved only in this demo session. No application is sent.',
            ),
          ],
        ),
        const SizedBox(height: 20),
        _entryDirectory(
          title: 'More programs',
          subtitle: 'Keep exploring without leaving the app.',
          items: programs
              .where((program) => program.id != entry.id)
              .take(4)
              .toList(),
          compact: true,
        ),
      ],
    );
  }

  Widget _noticeContent() {
    if (widget.entry.type == EntryType.notice) {
      return FutureBuilder<String?>(
        future: _noticeBodyFuture,
        builder: (context, snapshot) => _noticeDetailContent(
          widget.entry,
          snapshot.data,
          isLoading: snapshot.connectionState == ConnectionState.waiting,
        ),
      );
    }
    final items = widget.entry.id == 'service-exam-notices'
        ? widget.notices
              .where((notice) => notice.category.toLowerCase().contains('exam'))
              .toList()
        : widget.notices;
    final visibleItems = items.isEmpty ? widget.notices : items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Latest updates',
          'Public university notices, shown in the app.',
        ),
        const SizedBox(height: 10),
        if (visibleItems.isEmpty)
          _emptyCard(
            'No saved notices right now. Pull down on Home to refresh.',
          )
        else
          ...visibleItems.map(
            (notice) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _NoticeTile(
                notice: notice,
                onTap: () => widget.onOpenEntry(notice),
              ),
            ),
          ),
        const SizedBox(height: 4),
        const _Footnote(
          'Notice titles and dates are public information. This screen previews the notice inside BBDU One.',
        ),
      ],
    );
  }

  Widget _noticeDetailContent(
    AppEntry notice,
    String? pageText, {
    required bool isLoading,
  }) {
    final date = notice.subtitle.split('·').last.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Notice preview',
          'Public university information, displayed inside BBDU One.',
        ),
        const SizedBox(height: 10),
        _factCard([
          ('Category', notice.category),
          ('Published', date),
          (
            'Content source',
            pageText == null ? 'Saved app summary' : 'Public BBDU page',
          ),
        ]),
        const SizedBox(height: 11),
        if (isLoading)
          _emptyCard('Loading the public notice into this in-app preview…')
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _line),
            ),
            child: Text(
              pageText ?? notice.description,
              style: const TextStyle(color: _ink, fontSize: 12, height: 1.55),
            ),
          ),
        const SizedBox(height: 9),
        const _Footnote(
          'BBDU One fetches publicly available notice text for this screen. Attached PDF files are not opened in another app.',
        ),
      ],
    );
  }

  Widget _placeContent(AppEntry entry) {
    final hasGuidePin = campusMapPoints.any(
      (place) => place.placeId == entry.id,
    );
    final facts = <(String, String)>[
      ('Campus', 'BBDU · Lucknow'),
      ('Category', entry.category),
      (
        'Map pin',
        hasGuidePin ? 'Approximate guide location' : 'Browse on campus map',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Place details',
          'A quick campus guide, kept right here.',
        ),
        const SizedBox(height: 10),
        _factCard(facts),
        const SizedBox(height: 14),
        _primaryButton(
          label: 'View on campus map',
          icon: Icons.map_outlined,
          onPressed: widget.onOpenCampusMap,
        ),
        const SizedBox(height: 10),
        const _Footnote(
          'Campus pins are approximate concept locations. Route previews stay inside this app.',
        ),
      ],
    );
  }

  Widget _clubContent(AppEntry entry) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Find your people',
          'Save a local interest for this community.',
        ),
        const SizedBox(height: 10),
        _factCard([
          ('Community', entry.title),
          ('Focus', entry.subtitle),
          ('School / group', entry.category),
        ]),
        const SizedBox(height: 13),
        _primaryButton(
          label: _interestSaved ? 'Interest saved' : 'Save my interest',
          icon: _interestSaved
              ? Icons.check_rounded
              : Icons.favorite_border_rounded,
          onPressed: () {
            setState(() => _interestSaved = !_interestSaved);
            _showMessage(
              _interestSaved
                  ? 'Interest saved in this demo.'
                  : 'Interest removed.',
            );
          },
        ),
        const SizedBox(height: 9),
        const _Footnote('This does not contact or enroll you with the club.'),
        const SizedBox(height: 20),
        _entryDirectory(
          title: 'Explore communities',
          subtitle: 'Browse the student groups listed in this concept.',
          items: clubs.where((club) => club.id != entry.id).take(5).toList(),
          compact: true,
        ),
      ],
    );
  }

  Widget _feesContent() {
    final paidProgress = demoStudent.feesPaid / demoStudent.feesBilled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _navy,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sample balance',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _DemoPill(),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                formatRupees(demoStudent.balanceDue),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Fictional student data · not payable',
                style: TextStyle(color: Color(0xFFDCE7F5), fontSize: 11),
              ),
              const SizedBox(height: 15),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: paidProgress,
                  minHeight: 7,
                  backgroundColor: Colors.white24,
                  color: const Color(0xFF93D7B1),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${formatRupees(demoStudent.feesPaid)} paid of ${formatRupees(demoStudent.feesBilled)} billed',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _factCard([
          ('Next due date', demoStudent.dueDate),
          ('Student', demoStudent.name),
          ('Payment', 'Disabled in this concept'),
        ]),
        const SizedBox(height: 13),
        _primaryButton(
          label: 'Open fees & receipts',
          icon: Icons.receipt_long_rounded,
          onPressed: () => widget.onOpenStudentCenter(1),
        ),
        const SizedBox(height: 9),
        const _Footnote(
          'All amounts, dates and receipts are fictional examples. No payment can be made.',
        ),
      ],
    );
  }

  Widget _resultsContent() {
    const rows = <(String, String, String)>[
      ('Data Structures', 'A', '8.7'),
      ('Discrete Mathematics', 'A−', '8.3'),
      ('Digital Electronics', 'B+', '7.8'),
      ('Communication Skills', 'A', '9.0'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Semester 3 · sample results',
          'A polished preview of how academic records could appear.',
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: _navy,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SGPA',
                      style: TextStyle(color: Color(0xFFDAE6F6), fontSize: 11),
                    ),
                    SizedBox(height: 5),
                    Text(
                      '8.45',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              _DemoPill(),
            ],
          ),
        ),
        const SizedBox(height: 11),
        ...rows.map((row) => _resultRow(row.$1, row.$2, row.$3)),
        const SizedBox(height: 8),
        const _Footnote(
          'Fictional grades for layout demonstration. No real result or student record is shown.',
        ),
        const SizedBox(height: 13),
        _secondaryButton(
          label: 'Open sample student profile',
          icon: Icons.badge_outlined,
          onPressed: () => widget.onOpenStudentCenter(0),
        ),
      ],
    );
  }

  Widget _calendarContent(bool holidays) {
    final events = holidays
        ? const [
            ('26 Jan 2027', 'Republic Day', 'University holiday · sample'),
            ('08 Mar 2027', 'Holi', 'University holiday · sample'),
            ('15 Aug 2027', 'Independence Day', 'University holiday · sample'),
          ]
        : const [
            ('05 Jan 2027', 'Classes resume', 'Semester activity · sample'),
            (
              '18 Jan 2027',
              'Mid-term assessment',
              'Examination window · sample',
            ),
            (
              '12 Apr 2027',
              'End-term assessment',
              'Examination window · sample',
            ),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          holidays ? 'Dates to keep in mind' : 'Academic year 2026–27',
          'A calendar preview designed for quick scanning.',
        ),
        const SizedBox(height: 12),
        ...events.map((event) => _timelineItem(event.$1, event.$2, event.$3)),
        const SizedBox(height: 6),
        const _Footnote(
          'Illustrative calendar entries only. School and program schedules can differ.',
        ),
      ],
    );
  }

  Widget _libraryContent() {
    final items =
        <String>[
              'Library catalogue & book search',
              'E-books and scholarly journals',
              'Research databases',
              'Course reading lists',
              'Study spaces and library hours',
            ]
            .where(
              (item) =>
                  item.toLowerCase().contains(_resourceQuery.toLowerCase()),
            )
            .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Study, research, discover',
          'A unified home for physical and digital learning.',
        ),
        const SizedBox(height: 11),
        TextField(
          onChanged: (value) => setState(() => _resourceQuery = value),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Search library resources',
          ),
        ),
        const SizedBox(height: 11),
        ...items.map(
          (item) => _iconListTile(
            Icons.auto_stories_outlined,
            item,
            'Preview available in this concept',
          ),
        ),
        const SizedBox(height: 10),
        _factCard([
          ('Public library listing', '35,000+ books'),
          ('Print journals', '113 listed'),
          ('E-databases', '6 listed'),
        ]),
        const SizedBox(height: 9),
        const _Footnote(
          'Collection figures are from BBDU’s public library description; access services need university login.',
        ),
      ],
    );
  }

  Widget _grievanceContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Tell us what you need',
          'A private support form concept with a clear next step.',
        ),
        const SizedBox(height: 10),
        _formCard(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedGrievance,
              decoration: const InputDecoration(labelText: 'Topic'),
              items:
                  const [
                        'Academic support',
                        'Campus facilities',
                        'Student wellbeing',
                        'Other',
                      ]
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedGrievance = value);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Your name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _messageController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'How can we help?',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            _primaryButton(
              label: _interestSaved ? 'Draft saved' : 'Save private draft',
              icon: Icons.lock_outline_rounded,
              onPressed: () => _saveLocalDraft('Support draft'),
            ),
            const SizedBox(height: 9),
            const _Footnote(
              'Stored only on this screen for the demo. No grievance is submitted.',
            ),
          ],
        ),
        const SizedBox(height: 12),
        const _InfoBanner(
          icon: Icons.support_agent_rounded,
          title: 'Need urgent help?',
          body: 'Use BBDU’s current student support process for urgent, sensitive or time-critical issues.',
        ),
      ],
    );
  }

  Widget _safetyContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Safety support',
          'Keep important campus contacts easy to find.',
        ),
        const SizedBox(height: 10),
        _factCard([
          ('Campus security', '+91 522 6196307'),
          ('Chief Proctor', '+91 522 6196216'),
          ('Chief Proctor mobile', '+91 9889786389'),
        ]),
        const SizedBox(height: 11),
        const _InfoBanner(
          icon: Icons.health_and_safety_rounded,
          title: 'If someone is in immediate danger',
          body: 'Contact local emergency services and campus security. The numbers above are listed on BBDU’s public anti-ragging information page.',
        ),
        const SizedBox(height: 9),
        const _Footnote(
          'Contact details are displayed for reference. This concept does not place calls.',
        ),
      ],
    );
  }

  Widget _contactContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Find the university',
          'Key contact details in a simple, readable card.',
        ),
        const SizedBox(height: 10),
        _factCard([
          ('Address', 'BBD City, Ayodhya Road, Lucknow, Uttar Pradesh 226028'),
          ('Main line', '+91 522 6196222'),
          ('Email', 'info@bbdu.ac.in'),
        ]),
        const SizedBox(height: 13),
        _primaryButton(
          label: 'Explore campus map',
          icon: Icons.map_outlined,
          onPressed: widget.onOpenCampusMap,
        ),
        const SizedBox(height: 9),
        const _Footnote(
          'Contact details are from BBDU’s public site. This prototype keeps actions on-screen.',
        ),
      ],
    );
  }

  Widget _placementsContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Build your next step',
          'Career support as a connected student experience.',
        ),
        const SizedBox(height: 11),
        _factCard([
          ('Prepare', 'Resume reviews · interview practice'),
          ('Discover', 'Employer sessions · career events'),
          ('Track', 'Applications · interviews · offers'),
          ('Get support', 'Training and career guidance'),
        ]),
        const SizedBox(height: 12),
        const _InfoBanner(
          icon: Icons.auto_awesome_rounded,
          title: 'Your career space',
          body: 'A concept dashboard can bring preparation, opportunity tracking and placement updates together for each student.',
        ),
        const SizedBox(height: 8),
        const _Footnote(
          'Placement outcomes vary by program, year and student. No placement figures are simulated here.',
        ),
      ],
    );
  }

  Widget _studentServicesContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Student services',
          'Your personal academic space, right inside BBDU One.',
        ),
        const SizedBox(height: 11),
        _factCard([
          ('Profile', 'Program · batch · semester'),
          ('Academics', 'Timetable · attendance · results'),
          ('Finance', 'Fee ledger · receipts · due dates'),
          ('Support', 'Service requests · campus help'),
        ]),
        const SizedBox(height: 13),
        _primaryButton(
          label: 'Open sample student profile',
          icon: Icons.badge_outlined,
          onPressed: () => widget.onOpenStudentCenter(0),
        ),
        const SizedBox(height: 9),
        const _Footnote(
          'Profile and finance information below uses fictional sample data.',
        ),
      ],
    );
  }

  Widget _documentsContent(AppEntry entry) {
    final docs = entry.id == 'service-self-disclosure'
        ? const [
            'Institutional profile',
            'Programs and approvals',
            'Governance and policy',
            'Infrastructure overview',
          ]
        : const [
            'Examination form',
            'Scrutiny request guide',
            'Exam schedule overview',
            'Student document checklist',
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Document shelf',
          'Find common university documents without leaving the app.',
        ),
        const SizedBox(height: 11),
        ...docs.map(
          (item) => _iconListTile(
            Icons.description_outlined,
            item,
            'In-app preview concept',
          ),
        ),
        const SizedBox(height: 8),
        _InfoBanner(
          icon: Icons.info_outline_rounded,
          title: 'Preview state',
          body: 'These are interface examples. The current concept does not claim to host or reproduce official document files.',
        ),
      ],
    );
  }

  Widget _alumniContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Stay part of BBDU',
          'Keep classmates, mentors and alumni stories close.',
        ),
        const SizedBox(height: 11),
        _factCard([
          ('Find', 'Alumni by school, program and graduation year'),
          ('Reconnect', 'Mentoring · campus events · reunions'),
          ('Contribute', 'Share a career story or opportunity'),
        ]),
        const SizedBox(height: 13),
        _formCard(
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Your name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Graduation year (optional)',
                prefixIcon: Icon(Icons.calendar_month_outlined),
              ),
            ),
            const SizedBox(height: 12),
            _primaryButton(
              label: _interestSaved
                  ? 'Profile draft saved'
                  : 'Save alumni profile draft',
              icon: Icons.bookmark_add_outlined,
              onPressed: () => _saveLocalDraft('Alumni profile'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const _Footnote(
          'Sample form only. It does not register or publish a profile.',
        ),
      ],
    );
  }

  Widget _infoContent(
    String title,
    IconData icon,
    List<(String, String)> rows,
    String footnote, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(title, 'Useful information organized for a quick read.'),
        const SizedBox(height: 10),
        _factCard(rows, icon: icon),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 13),
          _primaryButton(
            label: actionLabel,
            icon: Icons.arrow_forward_rounded,
            onPressed: onAction,
          ),
        ],
        const SizedBox(height: 9),
        _Footnote(footnote),
      ],
    );
  }

  Widget _entryDirectory({
    required String title,
    required String subtitle,
    required List<AppEntry> items,
    bool compact = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(title, subtitle),
        const SizedBox(height: 10),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _DirectoryTile(
              item: item,
              compact: compact,
              onTap: () => widget.onOpenEntry(item),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: _ink,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -.25,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        subtitle,
        style: const TextStyle(color: _muted, fontSize: 11, height: 1.4),
      ),
    ],
  );

  Widget _factCard(List<(String, String)> facts, {IconData? icon}) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _line),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    child: Column(
      children: facts
          .map(
            (fact) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 16, color: _red),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      fact.$1,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      fact.$2,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 11,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    ),
  );

  Widget _formCard({required List<Widget> children}) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _line),
    ),
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget _primaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) => SizedBox(
    width: double.infinity,
    child: FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: _red,
        foregroundColor: _navy,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
    ),
  );

  Widget _secondaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 17),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: _navy,
        side: const BorderSide(color: _line),
        minimumSize: const Size.fromHeight(46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ),
  );

  Widget _resultRow(String course, String grade, String points) => Container(
    margin: const EdgeInsets.only(bottom: 7),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: _line),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            course,
            style: const TextStyle(
              color: _ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          grade,
          style: const TextStyle(
            color: _ink,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 18),
        Text(
          points,
          style: const TextStyle(
            color: _muted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _timelineItem(String date, String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      padding: const EdgeInsets.all(13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 5),
            decoration: const BoxDecoration(
              color: _red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  date.toUpperCase(),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .7,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _iconListTile(IconData icon, String title, String subtitle) =>
      Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _blueWash,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _navy, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _muted, size: 18),
          ],
        ),
      );

  Widget _emptyCard(String text) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _line),
    ),
    child: Text(
      text,
      style: const TextStyle(color: _muted, fontSize: 12, height: 1.45),
    ),
  );
}

class _DemoPill extends StatelessWidget {
  const _DemoPill();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0x36FFFFFF),
      borderRadius: BorderRadius.circular(99),
    ),
    child: const Text(
      'DEMO',
      style: TextStyle(
        color: Colors.white,
        fontSize: 8,
        fontWeight: FontWeight.w900,
        letterSpacing: .75,
      ),
    ),
  );
}

class _Footnote extends StatelessWidget {
  const _Footnote(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 3),
    child: Text(
      text,
      style: const TextStyle(color: _muted, fontSize: 9, height: 1.45),
    ),
  );
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _blueWash,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _navy, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({required this.notice, required this.onTap});
  final AppEntry notice;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _redWash,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.campaign_rounded, color: _red, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notice.category.toUpperCase(),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notice.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 11,
                      height: 1.35,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    notice.subtitle,
                    style: const TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _muted, size: 18),
          ],
        ),
      ),
    ),
  );
}

class _DirectoryTile extends StatelessWidget {
  const _DirectoryTile({
    required this.item,
    required this.onTap,
    required this.compact,
  });
  final AppEntry item;
  final VoidCallback onTap;
  final bool compact;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: EdgeInsets.all(compact ? 11 : 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _blueWash,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(item.icon, color: _navy, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 11,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: _muted,
            ),
          ],
        ),
      ),
    ),
  );
}
