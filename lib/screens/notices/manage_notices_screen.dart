import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../models/community.dart';
import '../../providers/loaders.dart';
import '../../services/notice_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';

class ManageNoticesScreen extends StatefulWidget {
  const ManageNoticesScreen({super.key});

  @override
  State<ManageNoticesScreen> createState() => _ManageNoticesScreenState();
}

class _ManageNoticesScreenState extends State<ManageNoticesScreen> {
  String? _status;
  late final _service = context.read<NoticeService>();
  late final _loader = ListLoader((page) => _service.all(status: _status, page: page));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _edit([Notice? notice]) async {
    await openPage(context, NoticeFormScreen(notice: notice));
    await _loader.refresh();
  }

  Future<void> _do(Notice notice, String action) async {
    if (action == 'edit') return _edit(notice);
    if (action == 'archive') {
      final yes = await confirm(context,
          title: 'Archive this notice?', text: 'It will be hidden and cannot be changed later.', yes: 'Archive');
      if (!yes || !mounted) return;
    }
    final ok = await runAction(
      context,
      () => switch (action) {
        'publish' => _service.publish(notice.id),
        'pin' => _service.pin(notice.id, !notice.pinned),
        _ => _service.archive(notice.id),
      },
      done: switch (action) { 'publish' => 'Notice published', 'pin' => 'Notice saved', _ => 'Notice archived' },
    );
    if (ok) await _loader.refresh();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Manage notices',
        action: FilledButton.icon(onPressed: _edit, icon: const Icon(Icons.add), label: const Text('New')),
        body: Column(children: [
          FilterBar(
            values: const [null, 'DRAFT', 'PUBLISHED', 'ARCHIVED'],
            selected: _status,
            onChanged: (v) {
              setState(() => _status = v);
              _loader.refresh(clear: true);
            },
          ),
          Expanded(
            child: PagedView(
              loader: _loader,
              emptyIcon: Icons.campaign_outlined,
              emptyTitle: 'No notices found',
              itemBuilder: (_, notice) => AppTile(
                icon: notice.pinned ? Icons.push_pin : null,
                title: notice.title,
                subtitle: '${label(notice.category)} - ${label(notice.status)}'
                    '${notice.publishedAt == null ? '' : ' ${day(notice.publishedAt)}'}',
                trailing: notice.status == 'ARCHIVED'
                    ? const StatusChip('ARCHIVED')
                    : PopupMenuButton<String>(
                        tooltip: 'Actions',
                        onSelected: (action) => _do(notice, action),
                        itemBuilder: (_) => [
                          if (notice.status == 'DRAFT') const PopupMenuItem(value: 'publish', child: Text('Publish')),
                          const PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'pin', child: Text(notice.pinned ? 'Unpin' : 'Pin to top')),
                          const PopupMenuItem(value: 'archive', child: Text('Archive')),
                        ],
                      ),
                onTap: notice.status == 'ARCHIVED' ? null : () => _edit(notice),
              ),
            ),
          ),
        ]),
      );
}

class NoticeFormScreen extends StatefulWidget {
  const NoticeFormScreen({super.key, this.notice});

  final Notice? notice;

  @override
  State<NoticeFormScreen> createState() => _NoticeFormScreenState();
}

class _NoticeFormScreenState extends State<NoticeFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.notice?.title);
  late final _body = TextEditingController(text: widget.notice?.body);
  late String _category = widget.notice?.category ?? 'GENERAL';
  late DateTime? _expires = widget.notice?.expiresAt;

  /// Set after the first save, so a failed publish does not create a second draft.
  late String? _id = widget.notice?.id;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save({required bool publish}) async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<NoticeService>();
    final ok = await runAction(context, () async {
      final saved = await service.save(_id, {
        'title': _title.text.trim(),
        'body': _body.text.trim(),
        'category': _category,
        'expiresAt': _expires?.toIso8601String(),
      });
      _id = saved.id;
      if (publish) await service.publish(saved.id);
    }, done: publish ? 'Notice published' : 'Notice saved');
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDraft = widget.notice == null || widget.notice!.status == 'DRAFT';
    return AppPage(
      title: widget.notice == null ? 'New notice' : 'Edit notice',
      body: PageScroll(children: [
        Form(
          key: _form,
          child: AppCard(
            child: Column(children: [
              AppField(label: 'Title', controller: _title, validator: check.required, maxLength: 200),
              AppDropdown<String>(
                  label: 'Category',
                  value: _category,
                  items: noticeCategories,
                  text: label,
                  onChanged: (v) => setState(() => _category = v!)),
              AppField(label: 'Text', controller: _body, validator: check.required, lines: 6, maxLength: 10000),
              DateField(
                label: 'Expires (optional)',
                value: _expires,
                withTime: true,
                isRequired: false,
                first: DateTime.now(),
                onChanged: (v) => setState(() => _expires = v),
              ),
              if (isDraft) ...[
                AppButton('Publish now', icon: Icons.campaign_outlined, onPressed: () => _save(publish: true)),
                const SizedBox(height: 12),
                AppButton('Save draft',
                    outlined: true, color: AppColors.primary, onPressed: () => _save(publish: false)),
              ] else
                AppButton('Save', onPressed: () => _save(publish: false)),
            ]),
          ),
        ),
      ]),
    );
  }
}
