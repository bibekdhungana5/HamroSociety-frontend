import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/member.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/member_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'member_form_screen.dart';

class MemberScreen extends StatefulWidget {
  const MemberScreen({super.key, required this.id});

  final String id;

  @override
  State<MemberScreen> createState() => _MemberScreenState();
}

class _MemberScreenState extends State<MemberScreen> {
  late final _service = context.read<MemberService>();
  late final _loader = DataLoader(() => _service.get(widget.id));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _changeRole(Member member) async {
    final result = await showDialog<(String, String?)>(context: context, builder: (_) => _RoleDialog(member));
    if (result == null || !mounted) return;
    if (await runAction(context, () => _service.changeRole(member.id, result.$1, result.$2), done: 'Role changed')) {
      await _loader.load();
    }
  }

  Future<void> _remove(Member member) async {
    final yes = await confirm(context,
        title: 'Remove ${member.fullName}?',
        text: 'They will lose access to this society.',
        yes: 'Remove',
        danger: true);
    if (!yes || !mounted) return;
    final ok = await runAction(context, () => _service.remove(member.id), done: 'Member removed');
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Member',
        body: DataView(
          loader: _loader,
          builder: (context, Member m) => PageScroll(onRefresh: _loader.load, children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  StatusChip(m.role, text: m.committeePosition),
                  StatusChip(m.registrationStatus),
                ]),
                const Divider(),
                InfoRow('Household', m.householdNo),
                InfoRow('Relation to head', m.relationToHead),
                InfoRow('Phone', m.phone),
                InfoRow('Email', m.email),
                InfoRow('Gender', label(m.gender)),
                InfoRow('Date of birth', day(m.dateOfBirth)),
                InfoRow('Citizenship no.', m.citizenshipNo),
                InfoRow('Joined on', day(m.joinedOn)),
              ]),
            ),
            if (context.watch<AuthProvider>().isAdmin) ...[
              AppButton('Edit details', icon: Icons.edit_outlined, onPressed: () async {
                await openPage(context, MemberFormScreen(member: m));
                await _loader.load();
              }),
              const SizedBox(height: 12),
              AppButton('Change role',
                  icon: Icons.badge_outlined, outlined: true, onPressed: () => _changeRole(m)),
              const SizedBox(height: 12),
              AppButton('Remove member',
                  icon: Icons.person_remove_outlined,
                  outlined: true,
                  color: AppColors.danger,
                  onPressed: () => _remove(m)),
            ],
          ]),
        ),
      );
}

class _RoleDialog extends StatefulWidget {
  const _RoleDialog(this.member);

  final Member member;

  @override
  State<_RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends State<_RoleDialog> {
  late String _role = widget.member.role;
  late final _position = TextEditingController(text: widget.member.committeePosition);

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('Change role'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          AppDropdown<String>(
              label: 'Role',
              value: _role,
              items: memberRoles,
              text: label,
              onChanged: (v) => setState(() => _role = v!)),
          if (_role != 'RESIDENT')
            AppField(label: 'Position (optional)', hint: 'Treasurer', controller: _position, maxLength: 60),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, (_role, _role == 'RESIDENT' ? null : _position.text.trim())),
              child: const Text('Save')),
        ],
      );
}
