import 'package:material_ui/material_ui.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../widgets/common.dart';
import '../society/register_society_screen.dart';

class NotRegisteredScreen extends StatelessWidget {
  const NotRegisteredScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.page),
              child: AppCard(
                child: MessageView(
                  icon: Icons.person_off_outlined,
                  title: 'Not registered',
                  text: 'This phone number or email is not registered in any society. '
                      'Ask your society admin to add it.',
                  actions: [
                    FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Try again')),
                    OutlinedButton(
                      onPressed: () => openPage(context, const RegisterSocietyScreen()),
                      child: const Text('Register a new society'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
