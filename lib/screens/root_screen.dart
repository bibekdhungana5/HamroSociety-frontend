import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config/routes.dart';
import '../providers/auth_provider.dart';
import '../widgets/common.dart';
import 'auth/login_screen.dart';
import 'auth/select_society_screen.dart';
import 'developer/developer_shell.dart';
import 'home/main_shell.dart';
import 'society/my_requests_screen.dart';

/// Chooses the first screen from the login state and the role.
class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  AuthStatus? _last;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    // After a logout or an expired session, screens of the old user must not stay open
    if (_last == AuthStatus.loggedIn && auth.status == AuthStatus.loggedOut) {
      WidgetsBinding.instance.addPostFrameCallback((_) => backToFirstPage());
    }
    _last = auth.status;

    return switch (auth.status) {
      AuthStatus.starting => const Scaffold(
          body: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AppLogo(),
              SizedBox(height: 24),
              CircularProgressIndicator(),
            ]),
          ),
        ),
      AuthStatus.offline => Scaffold(
          body: SafeArea(child: ErrorView(message: 'The server cannot be reached.', onRetry: auth.start)),
        ),
      AuthStatus.loggedOut => const LoginScreen(),
      AuthStatus.loggedIn => _home(auth),
    };
  }

  Widget _home(AuthProvider auth) {
    if (auth.user!.isDeveloper) return const DeveloperShell();
    if (auth.society != null) return MainShell(key: ValueKey(auth.society!.societyId));
    return auth.societies.isEmpty ? const MyRequestsScreen() : const SelectSocietyScreen();
  }
}
