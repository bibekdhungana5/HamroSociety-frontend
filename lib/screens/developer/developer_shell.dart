import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/page_result.dart';
import '../../models/society.dart';
import '../../providers/loaders.dart';
import '../../services/society_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import '../profile/profile_screen.dart';
import 'society_review_screen.dart';

class DeveloperShell extends StatefulWidget {
  const DeveloperShell({super.key});

  @override
  State<DeveloperShell> createState() => _DeveloperShellState();
}

class _DeveloperShellState extends State<DeveloperShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: [
          _DeveloperDashboard(onSeeAll: () => setState(() => _tab = 1)),
          const SocietyListScreen(
              key: ValueKey('requests'), title: 'Society requests', filters: ['PENDING', 'REJECTED', null]),
          const SocietyListScreen(key: ValueKey('approved'), title: 'Approved societies', filters: ['ACTIVE']),
          const ProfileScreen(),
        ][_tab],
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
            NavigationDestination(icon: Icon(Icons.assignment_outlined), label: 'Requests'),
            NavigationDestination(icon: Icon(Icons.apartment), label: 'Societies'),
            NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
          ],
        ),
      );
}

class _DeveloperDashboard extends StatefulWidget {
  const _DeveloperDashboard({required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  State<_DeveloperDashboard> createState() => _DeveloperDashboardState();
}

class _DeveloperDashboardState extends State<_DeveloperDashboard> {
  late final _loader = DataLoader(_load);

  /// Pending (with the newest rows), approved and rejected.
  Future<List<PageResult<SocietyReview>>> _load() {
    final service = context.read<SocietyService>();
    return Future.wait([
      service.list(status: 'PENDING', size: 5),
      service.list(status: 'ACTIVE', size: 1),
      service.list(status: 'REJECTED', size: 1),
    ]);
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Hamro Society',
        subtitle: 'Platform administration',
        action: const StatusChip('DEVELOPER'),
        body: DataView(
          loader: _loader,
          builder: (context, data) => PageScroll(onRefresh: _loader.load, children: [
            const SectionTitle('Overview'),
            AppTile(
                icon: Icons.pending_actions, title: 'Pending requests', trailing: _count(data[0], AppColors.primary)),
            AppTile(
                icon: Icons.verified_outlined,
                title: 'Approved societies',
                trailing: _count(data[1], AppColors.success)),
            AppTile(
                icon: Icons.cancel_outlined, title: 'Rejected requests', trailing: _count(data[2], AppColors.danger)),
            SectionTitle('Waiting for review', action: 'See all', onAction: widget.onSeeAll),
            if (data[0].items.isEmpty)
              const MessageView(icon: Icons.done_all, title: 'All done', text: 'No society is waiting for review.'),
            for (final society in data[0].items) SocietyCard(society, onChanged: _loader.load),
          ]),
        ),
      );

  Widget _count(PageResult<SocietyReview> result, Color color) =>
      Text('${result.totalItems}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color));
}

class SocietyListScreen extends StatefulWidget {
  const SocietyListScreen({super.key, required this.title, required this.filters});

  final String title;
  final List<String?> filters;

  @override
  State<SocietyListScreen> createState() => _SocietyListScreenState();
}

class _SocietyListScreenState extends State<SocietyListScreen> {
  late String? _status = widget.filters.first;
  late final _loader = ListLoader((page) => context.read<SocietyService>().list(status: _status, page: page));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.title,
        action: const StatusChip('DEVELOPER'),
        body: Column(children: [
          if (widget.filters.length > 1)
            FilterBar(
              values: widget.filters,
              selected: _status,
              onChanged: (v) {
                setState(() => _status = v);
                _loader.refresh(clear: true);
              },
            ),
          Expanded(
            child: PagedView(
              loader: _loader,
              emptyIcon: Icons.apartment,
              emptyTitle: 'Nothing here',
              emptyText: 'Societies will show here.',
              itemBuilder: (_, society) => SocietyCard(society, onChanged: _loader.refresh),
            ),
          ),
        ]),
      );
}

class SocietyCard extends StatelessWidget {
  const SocietyCard(this.society, {super.key, required this.onChanged});

  final SocietyReview society;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () async {
          await openPage(context, SocietyReviewScreen(id: society.id));
          onChanged();
        },
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Text(society.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
            StatusChip(society.status),
          ]),
          const SizedBox(height: 4),
          Text(society.place, style: const TextStyle(color: AppColors.textSoft)),
          const Divider(),
          Row(children: [
            Expanded(child: Text(society.applicant?.fullName ?? '-', overflow: TextOverflow.ellipsis)),
            Text(day(society.requestedAt), style: const TextStyle(color: AppColors.textSoft)),
          ]),
        ]),
      );
}
