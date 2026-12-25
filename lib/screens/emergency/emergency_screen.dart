import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../models/community.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/emergency_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';

IconData alertIcon(String type) => switch (type) {
      'FIRE' => Icons.local_fire_department_outlined,
      'MEDICAL' => Icons.medical_services_outlined,
      'SECURITY' => Icons.shield_outlined,
      'EARTHQUAKE' => Icons.landslide_outlined,
      'FLOOD' => Icons.flood_outlined,
      _ => Icons.warning_amber,
    };

/// All alerts, for admin and committee.
class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  late final _loader = ListLoader((page) => context.read<EmergencyService>().history(page: page));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    await openPage(context, page);
    await _loader.refresh();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Emergency alerts',
        body: PagedView(
          loader: _loader,
          header: [
            AppButton('Send emergency alert',
                icon: Icons.campaign,
                color: AppColors.dangerStrong,
                onPressed: () => _open(const SendAlertScreen())),
            const SizedBox(height: 16),
          ],
          emptyIcon: Icons.verified_user_outlined,
          emptyTitle: 'No alerts so far',
          itemBuilder: (_, alert) => AppTile(
            icon: alertIcon(alert.alertType),
            color: alert.isActive ? AppColors.danger : null,
            title: alert.title,
            subtitle: '${label(alert.severity)} - ${dayTime(alert.sentAt)}',
            trailing: StatusChip(alert.isActive ? 'CRITICAL' : 'RESOLVED', text: alert.isActive ? 'Active' : null),
            onTap: () => _open(AlertScreen(alert: alert)),
          ),
        ),
      );
}

class SendAlertScreen extends StatefulWidget {
  const SendAlertScreen({super.key});

  @override
  State<SendAlertScreen> createState() => _SendAlertScreenState();
}

class _SendAlertScreenState extends State<SendAlertScreen> {
  final _form = GlobalKey<FormState>();
  final _message = TextEditingController();
  String _type = 'FIRE';
  String _severity = 'CRITICAL';

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  String get _title => _type == 'OTHER' ? 'Emergency' : '${label(_type)} emergency';

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<EmergencyService>();
    final yes = await confirm(context,
        title: 'Send alert to everyone?',
        text: '$_title: all active members of the society get this at once.',
        yes: 'Confirm and send',
        danger: true);
    if (!yes || !mounted) return;
    final ok = await runAction(
      context,
      () => service.send(
          {'alertType': _type, 'severity': _severity, 'title': _title, 'message': _message.text.trim()}),
      done: 'Alert sent',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Send emergency alert',
        body: PageScroll(children: [
          Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SectionTitle('Select emergency type'),
              for (var i = 0; i < alertTypes.length; i += 2)
                Row(children: [
                  Expanded(child: _typeCard(alertTypes[i])),
                  const SizedBox(width: 12),
                  Expanded(child: _typeCard(alertTypes[i + 1])),
                ]),
              AppDropdown<String>(
                  label: 'How serious',
                  value: _severity,
                  items: alertSeverities,
                  text: label,
                  onChanged: (v) => setState(() => _severity = v!)),
              AppField(
                  label: 'Short message',
                  hint: 'Kitchen fire at House 42, need help',
                  controller: _message,
                  validator: check.required,
                  lines: 3,
                  maxLength: 1000),
              AppButton('Send emergency alert',
                  icon: Icons.campaign, color: AppColors.dangerStrong, onPressed: _send),
            ]),
          ),
        ]),
      );

  Widget _typeCard(String type) {
    final selected = type == _type;
    final color = selected ? AppColors.danger : AppColors.text;
    return AppCard(
      color: selected ? AppColors.dangerSoft : AppColors.card,
      borderColor: selected ? AppColors.dangerStrong : null,
      onTap: () => setState(() => _type = type),
      child: Column(children: [
        Icon(alertIcon(type), color: color),
        const SizedBox(height: 6),
        Text(label(type), style: TextStyle(fontWeight: FontWeight.w600, color: color)),
      ]),
    );
  }
}

/// What everyone sees when an alert is tapped.
class AlertScreen extends StatelessWidget {
  const AlertScreen({super.key, required this.alert});

  final EmergencyAlert alert;

  Future<void> _resolve(BuildContext context) async {
    final service = context.read<EmergencyService>();
    final yes = await confirm(context,
        title: 'Is the emergency over?', text: 'The alert will be removed from every home screen.', yes: 'Resolve');
    if (!yes || !context.mounted) return;
    final ok = await runAction(context, () => service.resolve(alert.id), done: 'Alert resolved');
    if (ok && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          Container(
            width: double.infinity,
            color: alert.isActive ? AppColors.dangerStrong : AppColors.success,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.page),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    StatusChip(alert.isActive ? 'CRITICAL' : 'RESOLVED', text: alert.isActive ? 'URGENT ALERT' : null),
                    const Spacer(),
                    IconButton.filled(
                      tooltip: 'Close',
                      style: IconButton.styleFrom(
                          backgroundColor: Colors.white, foregroundColor: AppColors.text),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Icon(alertIcon(alert.alertType), color: Colors.white, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(alert.title,
                          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
          Expanded(
            child: PageScroll(children: [
              const SizedBox(height: 8),
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(alert.message, style: const TextStyle(fontSize: 16, height: 1.5)),
                  const Divider(),
                  InfoRow('Type', label(alert.alertType)),
                  InfoRow('How serious', label(alert.severity)),
                  InfoRow('Sent by', alert.sentBy),
                  InfoRow('Time', '${dayTime(alert.sentAt)} (${timeAgo(alert.sentAt)})'),
                ]),
              ),
              if (alert.isActive && context.watch<AuthProvider>().isManager)
                AppButton('Mark as resolved',
                    icon: Icons.check_circle_outline, color: AppColors.success, onPressed: () => _resolve(context)),
            ]),
          ),
        ]),
      );
}
