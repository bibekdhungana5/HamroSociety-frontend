import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/community.dart';
import '../../models/money.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../providers/notification_provider.dart';
import '../../services/complaint_service.dart';
import '../../services/emergency_service.dart';
import '../../services/fee_service.dart';
import '../../services/fund_service.dart';
import '../../services/notice_service.dart';
import '../../services/wait_all.dart';
import '../../widgets/common.dart';
import '../../widgets/loader_views.dart';
import '../complaints/complaints_screen.dart';
import '../emergency/emergency_screen.dart';
import '../members/households_screen.dart';
import '../members/members_screen.dart';
import '../money/fee_types_screen.dart';
import '../money/funds_screen.dart';
import '../money/invoice_screen.dart';
import '../money/invoices_screen.dart';
import '../money/record_payment_screen.dart';
import '../notices/manage_notices_screen.dart';
import '../notices/notices_screen.dart';
import '../notices/notifications_screen.dart';
import '../voting/proposals_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.openPayments, required this.openNotices});

  final VoidCallback openPayments;
  final VoidCallback openNotices;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late bool _managerView = context.read<AuthProvider>().isManager;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationProvider>().refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final firstName = auth.user?.fullName.split(' ').first ?? '';
    return AppPage(
      title: _managerView ? 'Dashboard' : 'Namaste, $firstName',
      subtitle: auth.society?.societyName,
      action: const _Bell(),
      body: Column(children: [
        if (auth.isManager)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.page, 0, AppSizes.page, 4),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: true, label: Text('Manage', maxLines: 1)),
                  ButtonSegment(value: false, label: Text('Resident view', maxLines: 1)),
                ],
                selected: {_managerView},
                onSelectionChanged: (v) => setState(() => _managerView = v.first),
              ),
            ),
          ),
        Expanded(
          child: _managerView
              ? const _ManagerHome()
              : _ResidentHome(openPayments: widget.openPayments, openNotices: widget.openNotices),
        ),
      ]),
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell();

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationProvider>().unread;
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () async {
        await openPage(context, const NotificationsScreen());
        if (context.mounted) await context.read<NotificationProvider>().refresh();
      },
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_outlined, size: 28),
      ),
    );
  }
}

/// Red cards for alerts that are active now.
class _ActiveAlerts extends StatelessWidget {
  const _ActiveAlerts(this.alerts, {required this.onChanged});

  final List<EmergencyAlert> alerts;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final alert in alerts)
          AppCard(
            color: AppColors.dangerStrong,
            onTap: () async {
              await openPage(context, AlertScreen(alert: alert));
              onChanged();
            },
            child: Row(children: [
              Icon(alertIcon(alert.alertType), color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(alert.title,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ]),
          ),
      ]);
}

typedef _ResidentData = ({List<Invoice> open, List<Notice> notices, List<EmergencyAlert> alerts});

class _ResidentHome extends StatefulWidget {
  const _ResidentHome({required this.openPayments, required this.openNotices});

  final VoidCallback openPayments;
  final VoidCallback openNotices;

  @override
  State<_ResidentHome> createState() => _ResidentHomeState();
}

class _ResidentHomeState extends State<_ResidentHome> {
  late final _loader = DataLoader<_ResidentData>(() async {
    final (invoices, notices, alerts) = await (
      context.read<FeeService>().myInvoices(),
      context.read<NoticeService>().feed(size: 3),
      context.read<EmergencyService>().active(),
    ).waitAll;
    final open = invoices.where((i) => i.isOpen).toList()
      ..sort((a, b) => (a.dueDate ?? DateTime(2100)).compareTo(b.dueDate ?? DateTime(2100)));
    return (open: open, notices: notices.items, alerts: alerts);
  });

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    context.read<NotificationProvider>().refresh();
    await _loader.load();
  }

  @override
  Widget build(BuildContext context) => DataView(
        loader: _loader,
        builder: (context, data) => PageScroll(onRefresh: _refresh, children: [
          _ActiveAlerts(data.alerts, onChanged: _loader.load),
          if (data.open.isEmpty)
            const AppTile(
                icon: Icons.check_circle_outline,
                color: AppColors.success,
                title: 'No fees to pay',
                subtitle: 'Your household has no open invoices.')
          else
            _feeCard(data.open.first, data.open.length),
          const SectionTitle('Community'),
          _Grid([
            (Icons.how_to_vote_outlined, 'Voting', () => openPage(context, const ProposalsScreen())),
            (Icons.feedback_outlined, 'Complaints', () => openPage(context, const ComplaintsScreen())),
            (Icons.group_outlined, 'Members', () => openPage(context, const DirectoryScreen())),
            (Icons.account_balance_outlined, 'Society funds', () => openPage(context, const FundsScreen())),
          ]),
          SectionTitle('Latest notices', action: 'View all', onAction: widget.openNotices),
          if (data.notices.isEmpty) const MessageView(icon: Icons.campaign_outlined, title: 'No notices yet'),
          for (final notice in data.notices) NoticeCard(notice),
        ]),
      );

  Widget _feeCard(Invoice invoice, int count) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(invoice.feeName, style: const TextStyle(fontWeight: FontWeight.w600))),
            StatusChip(invoice.status),
          ]),
          const SizedBox(height: 6),
          Text(money(invoice.amountLeft), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Due ${day(invoice.dueDate)} - House ${invoice.householdNo}',
              style: const TextStyle(color: AppColors.textSoft)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => openPage(context, InvoiceScreen(id: invoice.id)),
              child: const Text('View fee'),
            ),
          ),
          if (count > 1)
            Center(child: TextButton(onPressed: widget.openPayments, child: Text('See all $count open fees'))),
        ]),
      );
}

typedef _ManagerData = ({
  double balance,
  double collected,
  int unpaid,
  int complaints,
  List<EmergencyAlert> alerts,
});

class _ManagerHome extends StatefulWidget {
  const _ManagerHome();

  @override
  State<_ManagerHome> createState() => _ManagerHomeState();
}

class _ManagerHomeState extends State<_ManagerHome> {
  late final _loader = DataLoader<_ManagerData>(() async {
    final now = DateTime.now();
    final fees = context.read<FeeService>();
    final (summary, unpaid, partial, overdue, complaints, alerts) = await (
      context.read<FundService>().summary(from: DateTime(now.year, now.month), to: now),
      fees.invoices(status: 'UNPAID', size: 1),
      fees.invoices(status: 'PARTIAL', size: 1),
      fees.invoices(status: 'OVERDUE', size: 1),
      context.read<ComplaintService>().all(status: 'OPEN', size: 1),
      context.read<EmergencyService>().active(),
    ).waitAll;
    return (
      balance: summary.totalBalance,
      collected: summary.totalIncome,
      unpaid: unpaid.totalItems + partial.totalItems + overdue.totalItems,
      complaints: complaints.totalItems,
      alerts: alerts,
    );
  });

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    await openPage(context, page);
    if (mounted) await _loader.load();
  }

  @override
  Widget build(BuildContext context) => DataView(
        loader: _loader,
        builder: (context, data) => PageScroll(onRefresh: _loader.load, children: [
          _ActiveAlerts(data.alerts, onChanged: _loader.load),
          Row(children: [
            _stat('Fund balance', money(data.balance), AppColors.primary),
            const SizedBox(width: 12),
            _stat('Income this month', money(data.collected), AppColors.success),
          ]),
          Row(children: [
            _stat('Unpaid invoices', '${data.unpaid}', AppColors.danger),
            const SizedBox(width: 12),
            _stat('Open complaints', '${data.complaints}', AppColors.text),
          ]),
          const SectionTitle('Money'),
          _action(Icons.payments_outlined, 'Record payment', const RecordPaymentScreen()),
          _action(Icons.receipt_long_outlined, 'Invoices', const InvoicesScreen()),
          _action(Icons.request_quote_outlined, 'Fee types', const FeeTypesScreen()),
          _action(Icons.account_balance_outlined, 'Income and expenses', const FundsScreen()),
          const SectionTitle('People'),
          _action(Icons.group_outlined, 'Members', const MembersScreen()),
          _action(Icons.house_outlined, 'Households', const HouseholdsScreen()),
          const SectionTitle('Community'),
          _action(Icons.campaign_outlined, 'Manage notices', const ManageNoticesScreen()),
          _action(Icons.how_to_vote_outlined, 'Proposals and votes', const ProposalsScreen()),
          _action(Icons.feedback_outlined, 'Complaints', const ComplaintsScreen(manage: true)),
          _action(Icons.emergency_outlined, 'Emergency alerts', const EmergencyScreen()),
        ]),
      );

  Widget _action(IconData icon, String title, Widget page) =>
      AppTile(icon: icon, title: title, onTap: () => _open(page));

  Widget _stat(String title, String value, Color color) => Expanded(
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSoft)),
            const SizedBox(height: 4),
            FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color))),
          ]),
        ),
      );
}

class _Grid extends StatelessWidget {
  const _Grid(this.items);

  final List<(IconData, String, VoidCallback)> items;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < items.length; i += 2)
          Row(children: [
            for (final (icon, title, onTap) in items.skip(i).take(2)) ...[
              if (title != items[i].$2) const SizedBox(width: 12),
              Expanded(
                child: AppCard(
                  onTap: onTap,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, color: AppColors.primary),
                    const SizedBox(height: 8),
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ],
          ]),
      ]);
}
