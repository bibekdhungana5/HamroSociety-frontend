import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../auth/forgot_password_screen.dart';
import '../auth/select_society_screen.dart';
import '../society/my_requests_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (user == null) return const SizedBox.shrink();
    return AppPage(
      title: 'Profile',
      body: PageScroll(children: [
        AppCard(
          child: Row(children: [
            const CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primarySoft,
              child: Icon(Icons.person_outline, color: AppColors.primary, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user.fullName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                user.isDeveloper
                    ? const StatusChip('DEVELOPER', text: 'Platform developer')
                    : StatusChip(auth.society?.role ?? '', text: auth.society?.committeePosition),
              ]),
            ),
          ]),
        ),
        AppCard(
          child: Column(children: [
            InfoRow('Phone number', user.phone),
            InfoRow('Email', user.email),
            if (auth.society != null) InfoRow('Society', auth.society!.societyName),
          ]),
        ),
        if (auth.societies.length > 1)
          AppTile(
              icon: Icons.swap_horiz,
              title: 'Switch society',
              onTap: () => openPage(context, const SelectSocietyScreen())),
        if (!user.isDeveloper)
          AppTile(
              icon: Icons.add_home_outlined,
              title: 'My society requests',
              onTap: () => openPage(context, const MyRequestsScreen())),
        AppTile(
          icon: Icons.lock_reset,
          title: 'Change password',
          subtitle: 'With a code sent to your email',
          onTap: () => openPage(context, ForgotPasswordScreen(identifier: user.phone, title: 'Change password')),
        ),
        const SizedBox(height: 8),
        AppButton('Log out', icon: Icons.logout, outlined: true, onPressed: auth.logout),
        const SizedBox(height: 12),
        AppButton(
          'Log out of all devices',
          icon: Icons.devices,
          outlined: true,
          color: AppColors.danger,
          onPressed: () async {
            final yes = await confirm(context,
                title: 'Log out everywhere?',
                text: 'You must log in again on every phone.',
                yes: 'Log out',
                danger: true);
            if (yes && context.mounted) await runAction(context, auth.logoutAll);
          },
        ),
      ]),
    );
  }
}
