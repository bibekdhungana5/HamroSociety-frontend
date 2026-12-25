import 'package:material_ui/material_ui.dart';

import '../money/my_payments_screen.dart';
import '../notices/notices_screen.dart';
import '../profile/profile_screen.dart';
import 'home_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  void _open(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _open(0);
        },
        child: Scaffold(
          body: [
            HomeScreen(openPayments: () => _open(1), openNotices: () => _open(2)),
            const MyPaymentsScreen(),
            const NoticesScreen(),
            const ProfileScreen(),
          ][_tab],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: _open,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.payments_outlined), label: 'Payments'),
              NavigationDestination(icon: Icon(Icons.campaign_outlined), label: 'Notices'),
              NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
            ],
          ),
        ),
      );
}
