import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';

class SelectSocietyScreen extends StatelessWidget {
  const SelectSocietyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AppPage(
      title: 'Select society',
      subtitle: 'Choose a residential society or Tol to open.',
      action: Navigator.of(context).canPop()
          ? null
          : IconButton(tooltip: 'Log out', onPressed: auth.logout, icon: const Icon(Icons.logout)),
      body: PageScroll(children: [
        for (final option in auth.societies)
          AppCard(
            borderColor: option.societyId == auth.society?.societyId ? AppColors.primary : null,
            onTap: () async {
              if (await runAction(context, () => auth.selectSociety(option))) backToFirstPage();
            },
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  StatusChip(option.role, text: option.committeePosition),
                  const SizedBox(height: 8),
                  Text(option.societyName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primary),
            ]),
          ),
      ]),
    );
  }
}
