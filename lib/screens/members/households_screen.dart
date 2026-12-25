import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../models/member.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/household_service.dart';
import '../../services/member_service.dart';
import '../../services/paging.dart';
import '../../services/wait_all.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'member_screen.dart';
import 'members_screen.dart';

class HouseholdsScreen extends StatefulWidget {
  const HouseholdsScreen({super.key});

  @override
  State<HouseholdsScreen> createState() => _HouseholdsScreenState();
}

class _HouseholdsScreenState extends State<HouseholdsScreen> {
  String _search = '';
  late final _loader = ListLoader((page) => context.read<HouseholdService>().list(search: _search, page: page));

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
        title: 'Households',
        action: context.watch<AuthProvider>().isAdmin
            ? FilledButton.icon(
                onPressed: () => _open(const HouseholdFormScreen()),
                icon: const Icon(Icons.add),
                label: const Text('Add'))
            : null,
        body: Column(children: [
          SearchField(
            hint: 'Search house',
            onSearch: (v) {
              _search = v.trim();
              _loader.refresh();
            },
          ),
          Expanded(
            child: PagedView(
              loader: _loader,
              emptyIcon: Icons.house_outlined,
              emptyTitle: 'No households found',
              itemBuilder: (_, house) => AppTile(
                icon: Icons.house_outlined,
                title: 'House ${house.householdNo}',
                subtitle: '${house.headMemberName ?? 'No head yet'} - ${label(house.ownershipType)}',
                trailing: StatusChip(house.status),
                onTap: () => _open(HouseholdScreen(id: house.id)),
              ),
            ),
          ),
        ]),
      );
}

class HouseholdScreen extends StatefulWidget {
  const HouseholdScreen({super.key, required this.id});

  final String id;

  @override
  State<HouseholdScreen> createState() => _HouseholdScreenState();
}

class _HouseholdScreenState extends State<HouseholdScreen> {
  late final _service = context.read<HouseholdService>();
  late final _loader = DataLoader<(Household, List<Member>)>(() async {
    final members = context.read<MemberService>();
    return (
      _service.get(widget.id),
      fetchAll((page, size) => members.list(householdId: widget.id, page: page, size: size)),
    ).waitAll;
  });

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _remove() async {
    final yes = await confirm(context,
        title: 'Remove this household?',
        text: 'Its members must be moved or removed first.',
        yes: 'Remove',
        danger: true);
    if (!yes || !mounted) return;
    final ok = await runAction(context, () => _service.remove(widget.id), done: 'Household removed');
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _open(Widget page) async {
    await openPage(context, page);
    await _loader.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Household',
        body: DataView(
          loader: _loader,
          builder: (context, data) {
            final (house, members) = data;
            return PageScroll(onRefresh: _loader.load, children: [
              AppCard(
                child: Column(children: [
                  InfoRow('Household no.', house.householdNo),
                  InfoRow('House number', house.houseNumber),
                  InfoRow('Head', house.headMemberName),
                  InfoRow('Ownership', label(house.ownershipType)),
                  InfoRow('Status', label(house.status)),
                ]),
              ),
              SectionTitle('Members (${members.length})'),
              if (members.isEmpty) const MessageView(icon: Icons.group_outlined, title: 'No members in this house'),
              for (final m in members)
                AppTile(
                    title: m.fullName,
                    subtitle: m.relationToHead ?? memberLine(m.householdNo, m.role, m.committeePosition),
                    onTap: () => _open(MemberScreen(id: m.id))),
              if (context.watch<AuthProvider>().isAdmin) ...[
                AppButton('Edit household',
                    icon: Icons.edit_outlined,
                    onPressed: () => _open(HouseholdFormScreen(household: house, members: members))),
                const SizedBox(height: 12),
                AppButton('Remove household',
                    icon: Icons.delete_outline, outlined: true, color: AppColors.danger, onPressed: _remove),
              ],
            ]);
          },
        ),
      );
}

class HouseholdFormScreen extends StatefulWidget {
  const HouseholdFormScreen({super.key, this.household, this.members = const []});

  final Household? household;
  final List<Member> members;

  @override
  State<HouseholdFormScreen> createState() => _HouseholdFormScreenState();
}

class _HouseholdFormScreenState extends State<HouseholdFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _no = TextEditingController(text: widget.household?.householdNo);
  late final _houseNumber = TextEditingController(text: widget.household?.houseNumber);
  late String _ownership = widget.household?.ownershipType ?? 'OWNER';
  late bool _active = widget.household?.status != 'INACTIVE';
  late String? _headId = widget.household?.headMemberId;

  @override
  void dispose() {
    _no.dispose();
    _houseNumber.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<HouseholdService>();
    final body = {'householdNo': _no.text.trim(), 'houseNumber': _houseNumber.text, 'ownershipType': _ownership};
    final house = widget.household;
    final ok = await runAction(
      context,
      () => house == null
          ? service.create(body)
          : service.update(house.id, {...body, 'status': _active ? 'ACTIVE' : 'INACTIVE', 'headMemberId': _headId}),
      done: 'Household saved',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.household == null ? 'Add household' : 'Edit household',
        body: PageScroll(children: [
          Form(
            key: _form,
            child: AppCard(
              child: Column(children: [
                AppField(
                    label: 'Household number', hint: '42', controller: _no, validator: check.required, maxLength: 30),
                AppField(label: 'House number (optional)', controller: _houseNumber, maxLength: 30),
                AppDropdown<String>(
                    label: 'Ownership',
                    value: _ownership,
                    items: ownershipTypes,
                    text: label,
                    onChanged: (v) => setState(() => _ownership = v!)),
                if (widget.household != null) ...[
                  AppDropdown<String?>(
                    label: 'Head of household',
                    value: widget.members.any((m) => m.id == _headId) ? _headId : null,
                    isRequired: false,
                    items: [null, for (final m in widget.members) m.id],
                    text: (id) => id == null ? 'No head' : widget.members.firstWhere((m) => m.id == id).fullName,
                    onChanged: (v) => setState(() => _headId = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active'),
                    subtitle: const Text('Only active households get new invoices'),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                  const SizedBox(height: 8),
                ],
                AppButton('Save', onPressed: _save),
              ]),
            ),
          ),
        ]),
      );
}
