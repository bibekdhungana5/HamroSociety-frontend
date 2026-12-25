import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/community.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/notice_service.dart';
import '../../widgets/common.dart';
import '../../widgets/loader_views.dart';
import 'manage_notices_screen.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  late final _loader = ListLoader((page) => context.read<NoticeService>().feed(page: page));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Notices',
        subtitle: 'From ${context.watch<AuthProvider>().society?.societyName ?? 'your society'}',
        action: context.watch<AuthProvider>().isManager
            ? TextButton(
                onPressed: () async {
                  await openPage(context, const ManageNoticesScreen());
                  await _loader.refresh();
                },
                child: const Text('Manage'))
            : null,
        body: PagedView(
          loader: _loader,
          emptyIcon: Icons.campaign_outlined,
          emptyTitle: 'No notices yet',
          itemBuilder: (_, notice) => NoticeCard(notice),
        ),
      );
}

class NoticeCard extends StatelessWidget {
  const NoticeCard(this.notice, {super.key});

  final Notice notice;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () => openPage(context, NoticeScreen(id: notice.id)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            StatusChip(notice.category),
            if (notice.pinned) ...[
              const SizedBox(width: 8),
              const Icon(Icons.push_pin, size: 16, color: AppColors.primary),
            ],
            const Spacer(),
            Text(timeAgo(notice.publishedAt), style: const TextStyle(fontSize: 12, color: AppColors.textSoft)),
          ]),
          const SizedBox(height: 8),
          Text(notice.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(notice.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textSoft, height: 1.4)),
        ]),
      );
}

class NoticeScreen extends StatefulWidget {
  const NoticeScreen({super.key, required this.id});

  final String id;

  @override
  State<NoticeScreen> createState() => _NoticeScreenState();
}

class _NoticeScreenState extends State<NoticeScreen> {
  late final _loader = DataLoader(() => context.read<NoticeService>().get(widget.id));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Notice',
        body: DataView(
          loader: _loader,
          builder: (context, Notice notice) => PageScroll(onRefresh: _loader.load, children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                StatusChip(notice.category),
                const SizedBox(height: 10),
                Text(notice.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${dayTime(notice.publishedAt)}${notice.publishedBy == null ? '' : ' - ${notice.publishedBy}'}',
                    style: const TextStyle(color: AppColors.textSoft)),
                const Divider(),
                Text(notice.body, style: const TextStyle(fontSize: 15, height: 1.5)),
                if (notice.expiresAt != null) ...[
                  const SizedBox(height: 12),
                  Text('Valid until ${dayTime(notice.expiresAt)}',
                      style: const TextStyle(color: AppColors.textSoft)),
                ],
              ]),
            ),
          ]),
        ),
      );
}
