import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/society.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/society_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'register_society_screen.dart';

/// Waiting, rejected or approved: the state of the user's own society requests.
class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  late final _loader = DataLoader(context.read<SocietyService>().myRequests);

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _register([String name = '']) async {
    await openPage(context, RegisterSocietyScreen(societyName: name));
    await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    return AppPage(
      title: 'My society requests',
      action: Navigator.of(context).canPop()
          ? null
          : IconButton(tooltip: 'Log out', onPressed: auth.logout, icon: const Icon(Icons.logout)),
      body: DataView(
        loader: _loader,
        builder: (context, List<SocietyRequest> requests) => PageScroll(onRefresh: _loader.load, children: [
          if (requests.isEmpty)
            const MessageView(
                icon: Icons.add_home_outlined, title: 'No requests yet', text: 'You can register a new society here.'),
          for (final (index, request) in requests.indexed) _card(request, auth, isNewest: index == 0),
          if (!requests.any((r) => r.status == 'PENDING'))
            AppButton('Register a new society', outlined: requests.isNotEmpty, onPressed: _register),
        ]),
      ),
    );
  }

  Widget _card(SocietyRequest request, AuthProvider auth, {required bool isNewest}) {
    final sent = 'Sent on ${day(request.requestedAt)}';
    return switch (request.status) {
      'PENDING' => AppCard(
          child: MessageView(
            icon: Icons.hourglass_top,
            title: 'Waiting for approval',
            text: '${request.name}\n$sent\nYou will get an email after the review.',
            actions: [OutlinedButton(onPressed: _loader.load, child: const Text('Check again'))],
          ),
        ),
      'REJECTED' => AppCard(
          child: Column(children: [
            MessageView(
              icon: Icons.error_outline,
              title: 'Request needs changes',
              text: '${request.name} could not be approved.\n$sent',
              color: AppColors.danger,
              background: AppColors.dangerSoft,
            ),
            AppCard(
              color: AppColors.dangerSoft,
              child: Text('Reason: ${request.reviewRemarks ?? '-'}', style: const TextStyle(color: AppColors.danger)),
            ),
            if (isNewest) AppButton('Submit again', onPressed: () => _register(request.name)),
          ]),
        ),
      'ACTIVE' => AppCard(
          child: MessageView(
            icon: Icons.check_circle_outline,
            title: auth.society == null ? 'Your society is ready!' : request.name,
            text: '${request.name} has been approved.',
            color: AppColors.success,
            background: AppColors.successSoft,
            actions: [
              if (!auth.societies.any((s) => s.societyId == request.id))
                AppButton('Open my society', onPressed: () => runAction(context, auth.reload)),
            ],
          ),
        ),
      _ => AppTile(title: request.name, subtitle: sent, trailing: StatusChip(request.status)),
    };
  }
}
