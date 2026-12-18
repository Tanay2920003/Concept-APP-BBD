import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/demo_student.dart';
import '../services/platform_bridge.dart';

// Match BBDU's current navy-and-crimson identity.
const _ink = Color(0xFF183D35);
const _plum = Color(0xFF183D35);
const _cream = Color(0xFFF7F5EF);
const _lilac = Color(0xFFE9EEE8);
const _peach = Color(0xFFFFF0D3);
const _muted = Color(0xFF65756B);

class DemoStudentCenterScreen extends StatefulWidget {
  const DemoStudentCenterScreen({super.key, this.initialSection = 0});

  final int initialSection;

  @override
  State<DemoStudentCenterScreen> createState() =>
      _DemoStudentCenterScreenState();
}

class _DemoStudentCenterScreenState extends State<DemoStudentCenterScreen> {
  late int _section;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection.clamp(0, 1);
  }

  Future<void> _exportReceipt(DemoReceipt receipt) async {
    try {
      await PlatformBridge.exportSampleReceipt(
        receiptId: receipt.receiptId,
        studentName: demoStudent.name,
        program: demoStudent.program,
        description: receipt.description,
        amount: formatRupees(receipt.amount),
        paidOn: receipt.paidOn,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create the sample receipt.')),
      );
    }
  }

  void _showFeeBreakdown() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _cream,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sample annual fee breakdown',
                style: TextStyle(
                  color: _ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Fictional figures for the concept · no payment action',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(height: 13),
              const _InfoPanel(
                rows: [
                  ('Tuition', '₹1,20,000'),
                  ('Development', '₹15,000'),
                  ('Library & laboratory', '₹12,500'),
                  ('Examination', '₹7,500'),
                  ('Student services', '₹10,000'),
                  ('Sample billed total', '₹1,65,000'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        backgroundColor: _cream,
        foregroundColor: _ink,
        title: const Text(
          'Student record',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  color: _peach,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: const Text(
                  'DEMO',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .7,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('Profile'),
                    icon: Icon(Icons.badge_outlined),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('Fees & receipts'),
                    icon: Icon(Icons.receipt_long_outlined),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (selection) =>
                    setState(() => _section = selection.first),
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: const WidgetStatePropertyAll(
                    TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .035),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: _section == 0
                    ? _ProfilePage(key: const ValueKey('profile'))
                    : _FeesPage(
                        key: const ValueKey('fees'),
                        onOpenFeePortal: _showFeeBreakdown,
                        onExportReceipt: _exportReceipt,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: key,
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_ink, _plum],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset('assets/icons/student-card.svg', width: 64),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aarav Student',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'B.Tech · Computer Science & Engineering',
                          style: TextStyle(
                            color: Color(0xFFE4EBF6),
                            fontSize: 11,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'SAMPLE PROFILE · FICTIONAL DATA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .55,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'BBDU-DEMO-2025-1042',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .25,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Enrollment number · not linked to university records',
                style: TextStyle(color: Color(0xFFE4EBF6), fontSize: 10),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Row(
          children: [
            Expanded(
              child: _ProfileStat(label: 'Batch', value: '2025–2029'),
            ),
            SizedBox(width: 9),
            Expanded(
              child: _ProfileStat(label: 'Year', value: 'Year 2'),
            ),
            SizedBox(width: 9),
            Expanded(
              child: _ProfileStat(label: 'Current term', value: 'Sem 3'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const _PanelTitle(title: 'Student details'),
        const SizedBox(height: 9),
        const _InfoPanel(
          rows: [
            ('Program', 'B.Tech · Computer Science & Engineering'),
            ('School', 'School of Engineering'),
            ('Enrollment', 'BBDU-DEMO-2025-1042'),
            ('Academic session', '2026–27'),
            ('Record status', 'Demo only · no live student data'),
          ],
        ),
        const SizedBox(height: 14),
        const _NoticePanel(
          icon: Icons.lock_outline_rounded,
          color: _lilac,
          title: 'Private student data stays private',
          body: 'This sample profile is stored in the app source as fictional demo data. Real marks, attendance, identity and fee balances need BBDU’s authorized student service.',
        ),
      ],
    );
  }
}

class _FeesPage extends StatelessWidget {
  const _FeesPage({
    super.key,
    required this.onOpenFeePortal,
    required this.onExportReceipt,
  });

  final VoidCallback onOpenFeePortal;
  final ValueChanged<DemoReceipt> onExportReceipt;

  @override
  Widget build(BuildContext context) {
    final progress = demoStudent.feesPaid / demoStudent.feesBilled;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(23),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Sample fee summary',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SvgPicture.asset('assets/icons/fee-receipt.svg', width: 34),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                formatRupees(demoStudent.balanceDue),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const Text(
                'Sample balance due · not a real amount',
                style: TextStyle(color: Color(0xFFE4EBF6), fontSize: 11),
              ),
              const SizedBox(height: 17),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: .18),
                  color: const Color(0xFF95D6B0),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _FeeMiniValue(
                      label: 'Paid',
                      value: formatRupees(demoStudent.feesPaid),
                    ),
                  ),
                  _FeeMiniValue(
                    label: 'Billed',
                    value: formatRupees(demoStudent.feesBilled),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        _NoticePanel(
          icon: Icons.event_available_rounded,
          color: _peach,
          title: 'Demo due date · ${demoStudent.dueDate}',
          body: 'Dates and amounts here are illustrative. Check your official MyCampus account for your actual balance and deadlines.',
        ),
        const SizedBox(height: 18),
        const _PanelTitle(title: 'Sample receipts'),
        const SizedBox(height: 8),
        ...demoReceipts.map(
          (receipt) => Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _ReceiptCard(
              receipt: receipt,
              onTap: () =>
                  _showReceiptDetails(context, receipt, onExportReceipt),
              onExport: () => onExportReceipt(receipt),
            ),
          ),
        ),
        const SizedBox(height: 5),
        FilledButton.icon(
          onPressed: onOpenFeePortal,
          icon: const Icon(Icons.open_in_new_rounded, size: 17),
          label: const Text('View sample fee breakdown'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFC4E66B),
            foregroundColor: _plum,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 10),
        const Center(
          child: Text(
            'Payments are never simulated in this demo.',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
        ),
      ],
    );
  }
}

void _showReceiptDetails(
  BuildContext context,
  DemoReceipt receipt,
  ValueChanged<DemoReceipt> onExport,
) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: _cream,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SvgPicture.asset('assets/icons/fee-receipt.svg', width: 42),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Sample receipt',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _DetailLine(label: 'Receipt number', value: receipt.receiptId),
            _DetailLine(label: 'Paid on', value: receipt.paidOn),
            _DetailLine(label: 'Description', value: receipt.description),
            _DetailLine(label: 'Method', value: receipt.paymentMethod),
            _DetailLine(
              label: 'Sample amount',
              value: formatRupees(receipt.amount),
            ),
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onExport(receipt);
                },
                icon: const Icon(Icons.ios_share_rounded, size: 17),
                label: const Text('Create / share sample PDF'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFC4E66B),
                  foregroundColor: _plum,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Not evidence of an actual payment.',
                style: TextStyle(color: _muted, fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({
    required this.receipt,
    required this.onTap,
    required this.onExport,
  });

  final DemoReceipt receipt;
  final VoidCallback onTap;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 12, 7, 12),
          child: Row(
            children: [
              SvgPicture.asset('assets/icons/fee-receipt.svg', width: 37),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      receipt.description,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${receipt.receiptId}  ·  ${receipt.paidOn}',
                      style: const TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatRupees(receipt.amount),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Share sample PDF receipt',
                    onPressed: onExport,
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    icon: const Icon(Icons.ios_share_rounded, color: _plum),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _lilac,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
        ],
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      color: _ink,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.rows});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      child: Column(
        children: rows
            .map((row) => _DetailLine(label: row.$1, value: row.$2))
            .toList(),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: _ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticePanel extends StatelessWidget {
  const _NoticePanel({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(17),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _ink, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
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
}

class _FeeMiniValue extends StatelessWidget {
  const _FeeMiniValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(
        label,
        style: const TextStyle(color: Color(0xFFE4EBF6), fontSize: 10),
      ),
    ],
  );
}
