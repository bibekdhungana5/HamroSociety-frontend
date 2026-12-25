import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../models/member.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/member_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'member_form_screen.dart';
import 'member_screen.dart';

/// Full list for admin and committee. Only the admin can change it.
class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  String _search = '';
  String? _role;
  late final _loader =
      ListLoader((page) => context.read<MemberService>().list(search: _search, role: _role, page: page));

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
        title: 'Members',
        action: context.watch<AuthProvider>().isAdmin
            ? FilledButton.icon(
                onPressed: () => _open(const MemberFormScreen()),
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Add'))
            : null,
        body: Column(children: [
          SearchField(
            hint: 'Search',
            onSearch: (v) {
              _search = v.trim();
              _loader.refresh();
            },
          ),
          FilterBar(
            values: const [null, ...memberRoles],
            selected: _role,
            onChanged: (v) {
              setState(() => _role = v);
              _loader.refresh(clear: true);
            },
          ),
          Expanded(
            child: PagedView(
              loader: _loader,
              emptyIcon: Icons.group_outlined,
              emptyTitle: 'No members found',
              itemBuilder: (_, member) => AppTile(
                title: member.fullName,
                subtitle: memberLine(member.householdNo, member.role, member.committeePosition),
                trailing: StatusChip(member.registrationStatus,
                    text: member.registrationStatus == 'PRE_REGISTERED' ? 'Not logged in' : null),
                onTap: () => _open(MemberScreen(id: member.id)),
              ),
            ),
          ),
        ]),
      );
}

String memberLine(String? householdNo, String role, String? position) => [
      householdNo == null ? 'No household' : 'House $householdNo',
      position ?? {'ADMIN': 'Admin', 'COMMITTEE': 'Committee', 'RESIDENT': 'Resident'}[role] ?? role,
    ].join(' - ');

/// What residents see: names, houses and roles only.
class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  String _search = '';
  late final _loader = ListLoader((page) => context.read<MemberService>().directory(search: _search, page: page));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Members',
        body: Column(children: [
          SearchField(
            hint: 'Search by name',
            onSearch: (v) {
              _search = v.trim();
              _loader.refresh();
            },
          ),
          Expanded(
            child: PagedView(
              loader: _loader,
              emptyIcon: Icons.group_outlined,
              emptyTitle: 'No members found',
              itemBuilder: (_, member) => AppTile(
                icon: Icons.person_outline,
                title: member.fullName,
                subtitle: memberLine(member.householdNo, member.role, member.committeePosition),
              ),
            ),
          ),
        ]),
      );
}
