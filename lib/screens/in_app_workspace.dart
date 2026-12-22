import 'package:flutter/material.dart';

import '../data/app_preferences.dart';
import '../data/bbdu_data.dart';
import '../data/campus_locations.dart';
import '../data/demo_student.dart';
import '../ui/app_ui.dart';
import '../services/bbdu_public_site.dart';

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
  late bool _isSaved = widget.isSaved;
  late final Future<String?>? _noticeBodyFuture;

  AppPalette get p => AppPalette.of(context);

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
      backgroundColor: p.cream,
      appBar: AppBar(
        backgroundColor: p.cream,
        foregroundColor: p.ink,

        actions: [
          IconButton(
            tooltip: _isSaved ? 'Remove saved item' : 'Save item',
            onPressed: () {
              setState(() => _isSaved = !_isSaved);
              widget.onToggleSaved();
            },
            icon: Icon(
              _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: _isSaved ? p.ink : p.muted,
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
    return HeroPanel(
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
                  entry.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFFD9EFEA),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            entry.title,
            style: TextStyle(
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
            style: TextStyle(
              color: Color(0xFFD9EFEA),
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            entry.description,
            style: TextStyle(
              color: Color(0xFFF3FAF8),
              fontSize: 13.5,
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
            'Residence notices, maintenance requests and dining schedules could appear here.',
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
          onAction: () => widget.onOpenStudentCenter(2),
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
            'University information and next steps stay inside this app.',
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
        const _Footnote('Notice titles and dates are public information. '),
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
        _sectionTitle('Notice preview', 'From the public university website.'),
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
              color: p.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line),
            ),
            child: Text(
              pageText ?? notice.description,
              style: TextStyle(color: p.ink, fontSize: 13.5, height: 1.55),
            ),
          ),
        const SizedBox(height: 9),
        const _Footnote('Attached PDF files are not shown here.'),
      ],
    );
  }

  Widget _placeContent(AppEntry entry) {
    final hasPin = hasMapPin(entry.id);
    final facts = <(String, String)>[
      ('Campus', 'BBDU · Lucknow'),
      ('Category', entry.category),
      ('On the map', hasPin ? 'Yes' : 'Not yet'),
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
        if (hasPin)
          _primaryButton(
            label: 'View on campus map',
            icon: Icons.map_outlined,
            onPressed: widget.onOpenCampusMap,
          )
        else
          const _Footnote(
            'We could not confirm where this is on campus, so it has no pin. '
            'Campus staff can point you there.',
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

  Widget _calendarContent(bool holidays) {
    final events = holidays ? demoHolidays : demoAcademicDates;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          holidays ? 'Dates to keep in mind' : 'Academic year 2026–27',
          'A calendar preview designed for quick scanning.',
        ),
        const SizedBox(height: 12),
        ...events.map(
          (event) => _timelineItem(
            fullDate(event.date),
            event.title,
            holidays ? 'University holiday' : 'Academic calendar',
          ),
        ),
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
        _sectionTitle('Student services', 'Your academic records.'),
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
        style: TextStyle(
          color: p.ink,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -.25,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        subtitle,
        style: TextStyle(color: p.muted, fontSize: 12.5, height: 1.4),
      ),
    ],
  );

  Widget _factCard(List<(String, String)> facts, {IconData? icon}) => Container(
    decoration: BoxDecoration(
      color: p.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: p.line),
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
                    Icon(icon, size: 16, color: p.ink),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      fact.$1,
                      style: TextStyle(color: p.muted, fontSize: 12.5),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      fact.$2,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 12.5,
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
      color: p.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: p.line),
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
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
      ),
    ),
  );

  Widget _timelineItem(String date, String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      padding: const EdgeInsets.all(13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  date,
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .7,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(subtitle, style: TextStyle(color: p.muted, fontSize: 12)),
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
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: p.lilac,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: p.ink, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: p.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(color: p.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.muted, size: 18),
          ],
        ),
      );

  Widget _emptyCard(String text) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: p.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: p.line),
    ),
    child: Text(
      text,
      style: TextStyle(color: p.muted, fontSize: 13.5, height: 1.45),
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
      style: TextStyle(
        color: AppPalette.of(context).muted,
        fontSize: 11,
        height: 1.45,
      ),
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
      color: AppPalette.of(context).lilac,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppPalette.of(context).ink, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: AppPalette.of(context).ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: TextStyle(
                  color: AppPalette.of(context).muted,
                  fontSize: 12,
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
    color: AppPalette.of(context).card,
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
                color: AppPalette.of(context).peach,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.campaign_rounded,
                color: AppPalette.of(context).ink,
                size: 17,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notice.category,
                    style: TextStyle(
                      color: AppPalette.of(context).ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notice.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppPalette.of(context).ink,
                      fontSize: 12.5,
                      height: 1.35,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    notice.subtitle,
                    style: TextStyle(
                      color: AppPalette.of(context).muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppPalette.of(context).muted,
              size: 18,
            ),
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
    color: AppPalette.of(context).card,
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
                color: AppPalette.of(context).lilac,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                item.icon,
                color: AppPalette.of(context).ink,
                size: 19,
              ),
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
                    style: TextStyle(
                      color: AppPalette.of(context).ink,
                      fontSize: 12.5,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppPalette.of(context).muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: AppPalette.of(context).muted,
            ),
          ],
        ),
      ),
    ),
  );
}
