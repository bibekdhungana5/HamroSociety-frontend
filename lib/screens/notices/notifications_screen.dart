import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/community.dart';
import '../../providers/loaders.dart';
import '../../services/emergency_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/common.dart';
import '../../widgets/loader_views.dart';
import '../complaints/complaint_screen.dart';
import '../emergency/emergency_screen.dart';
import '../money/invoice_screen.dart';
import '../money/my_payments_screen.dart';
import '../voting/proposal_screen.dart';
import 'notices_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final _service = context.read<NotificationService>();
  late final _loader = ListLoader((page) => _service.list(page: page));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _open(AppNotification item) async {
    if (!item.read && !await runAction(context, () => _service.markRead(item.id))) return;
    if (!mounted) return;
    final id = item.refId;
    final page = switch (item.refType) {
      'NOTICE' when id != null => NoticeScreen(id: id),
      'INVOICE' when id != null => InvoiceScreen(id: id),
      'PAYMENT' => const MyPaymentsScreen(),
      'PROPOSAL' when id != null => ProposalScreen(id: id),
      'COMPLAINT' when id != null => ComplaintScreen(id: id),
      _ => null,
    };
    if (item.refType == 'EMERGENCY_ALERT') {
      await _openAlert(id);
    } else if (page != null) {
      await openPage(context, page);
    }
    if (mounted) await _loader.refresh();
  }

  /// There is no "get one alert" endpoint, so it is looked up in the active ones.
  Future<void> _openAlert(String? id) async {
    final service = context.read<EmergencyService>();
    EmergencyAlert? alert;
    final ok = await runAction(
        context, () async => alert = (await service.active()).where((a) => a.id == id).firstOrNull);
    if (!ok || !mounted) return;
    if (alert == null) return showMessage(context, 'This alert is already resolved');
    await openPage(context, AlertScreen(alert: alert!));
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Notifications',
        action: TextButton(
          onPressed: () async {
            if (await runAction(context, _service.markAllRead)) await _loader.refresh();
          },
          child: const Text('Read all'),
        ),
        body: PagedView(
          loader: _loader,
          emptyIcon: Icons.notifications_none,
          emptyTitle: 'No notifications yet',
          itemBuilder: (_, item) => AppCard(
            borderColor: item.read ? null : AppColors.primary,
            onTap: () => _open(item),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(_icon(item.type), color: item.type == 'EMERGENCY' ? AppColors.danger : AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.title,
                      style: TextStyle(fontSize: 15, fontWeight: item.read ? FontWeight.w500 : FontWeight.w700)),
                  if ((item.body ?? '').isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(item.body!, style: const TextStyle(color: AppColors.textSoft)),
                  ],
                  const SizedBox(height: 4),
                  Text(timeAgo(item.createdAt), style: const TextStyle(fontSize: 12, color: AppColors.textSoft)),
                ]),
              ),
              if (!item.read) const Icon(Icons.circle, size: 10, color: AppColors.primary),
            ]),
          ),
        ),
      );

  IconData _icon(String type) => switch (type) {
        'NOTICE' => Icons.campaign_outlined,
        'PAYMENT' => Icons.payments_outlined,
        'VOTE' => Icons.how_to_vote_outlined,
        'COMPLAINT' => Icons.feedback_outlined,
        'EMERGENCY' => Icons.emergency_outlined,
        _ => Icons.notifications_outlined,
      };
}
