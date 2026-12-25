import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/validators.dart' as check;
import '../../models/member.dart';
import '../../providers/loaders.dart';
import '../../services/household_service.dart';
import '../../services/member_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';

class MemberFormScreen extends StatefulWidget {
  const MemberFormScreen({super.key, this.member});

  final Member? member;

  @override
  State<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends State<MemberFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _households = DataLoader(context.read<HouseholdService>().all);
  late final _name = TextEditingController(text: widget.member?.fullName);
  late final _phone = TextEditingController(text: widget.member?.phone);
  late final _email = TextEditingController(text: widget.member?.email);
  late final _relation = TextEditingController(text: widget.member?.relationToHead);
  late final _citizenship = TextEditingController(text: widget.member?.citizenshipNo);
  late String? _householdId = widget.member?.householdId;
  late String? _gender = widget.member?.gender;
  late DateTime? _birth = widget.member?.dateOfBirth;
  late DateTime? _joined = widget.member?.joinedOn;
  String _role = 'RESIDENT';

  @override
  void dispose() {
    _households.dispose();
    for (final c in [_name, _phone, _email, _relation, _citizenship]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<MemberService>();
    final body = {
      'fullName': _name.text.trim(),
      'phone': _phone.text,
      'email': _email.text,
      'householdId': _householdId,
      'gender': _gender,
      'dateOfBirth': _birth == null ? null : isoDay(_birth!),
      'citizenshipNo': _citizenship.text,
      'relationToHead': _relation.text,
      'joinedOn': _joined == null ? null : isoDay(_joined!),
    };
    if (widget.member != null) {
      final ok = await runAction(context, () => service.update(widget.member!.id, body), done: 'Member saved');
      if (ok && mounted) Navigator.pop(context);
      return;
    }
    Member? added;
    if (!await runAction(context, () async => added = await service.add(body), done: 'Member added')) return;
    // The backend always adds a resident. Another role is a second call
    if (_role != 'RESIDENT' && mounted) {
      await runAction(context, () => service.changeRole(added!.id, _role, null));
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.member == null ? 'Add member' : 'Edit member',
        body: DataView(
          loader: _households,
          builder: (context, List<Household> households) => PageScroll(children: [
            Form(
              key: _form,
              child: AppCard(
                child: Column(children: [
                  AppField(label: 'Full name', controller: _name, validator: check.required, maxLength: 150),
                  AppField(
                      label: 'Phone number',
                      hint: '9841234567',
                      controller: _phone,
                      validator: check.phone,
                      keyboard: TextInputType.phone),
                  AppField(
                      label: 'Email',
                      helper: 'Needed for the login code',
                      controller: _email,
                      validator: check.email,
                      keyboard: TextInputType.emailAddress),
                  AppDropdown<String?>(
                    label: 'Household',
                    value: households.any((h) => h.id == _householdId) ? _householdId : null,
                    isRequired: false,
                    items: [null, for (final h in households) h.id],
                    text: (id) => id == null ? 'No household' : households.firstWhere((h) => h.id == id).title,
                    onChanged: (v) => setState(() => _householdId = v),
                  ),
                  AppField(
                      label: 'Relation to head (optional)', hint: 'Spouse', controller: _relation, maxLength: 40),
                  if (widget.member == null)
                    AppDropdown<String>(
                        label: 'Role',
                        value: _role,
                        items: memberRoles,
                        text: label,
                        onChanged: (v) => setState(() => _role = v!)),
                  AppDropdown<String?>(
                      label: 'Gender (optional)',
                      value: _gender,
                      isRequired: false,
                      items: const [null, ...genders],
                      text: (v) => v == null ? 'Not set' : label(v),
                      onChanged: (v) => setState(() => _gender = v)),
                  DateField(
                      label: 'Date of birth (optional)',
                      value: _birth,
                      isRequired: false,
                      last: DateTime.now().subtract(const Duration(days: 1)),
                      onChanged: (v) => setState(() => _birth = v)),
                  AppField(label: 'Citizenship no. (optional)', controller: _citizenship, maxLength: 40),
                  DateField(
                      label: 'Joined on (optional)',
                      value: _joined,
                      isRequired: false,
                      onChanged: (v) => setState(() => _joined = v)),
                  AppButton(widget.member == null ? 'Add member' : 'Save', onPressed: _save),
                ]),
              ),
            ),
          ]),
        ),
      );
}
