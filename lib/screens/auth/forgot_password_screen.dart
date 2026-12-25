import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import 'set_password_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.identifier = '', this.title = 'Forgot password'});

  final String identifier;
  final String title;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _identifier = TextEditingController(text: widget.identifier);

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_form.currentState!.validate()) {
      await sendCodeAndOpen(context, _identifier.text.trim(), firstTime: false);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.title,
        body: PageScroll(children: [
          Form(
            key: _form,
            child: AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Reset your password', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text('We will send a 6-digit code to your registered email.',
                    style: TextStyle(color: AppColors.textSoft)),
                const SizedBox(height: 16),
                AppField(
                  label: 'Phone number or email',
                  hint: '9841234567 or name@gmail.com',
                  icon: Icons.mail_outline,
                  controller: _identifier,
                  validator: check.phoneOrEmail,
                  keyboard: TextInputType.emailAddress,
                  onSubmitted: _send,
                ),
                AppButton('Send code to my email', onPressed: _send),
              ]),
            ),
          ),
        ]),
      );
}
