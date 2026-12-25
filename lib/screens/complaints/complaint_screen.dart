import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/theme.dart';
import '../../models/community.dart';
import '../../models/member.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/complaint_service.dart';
import '../../services/member_service.dart';
import '../../services/paging.dart';
import '../../services/wait_all.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';

class ComplaintScreen extends StatefulWidget {
  const ComplaintScreen({super.key, required this.id});

  final String id;

  @override
  State<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends State<ComplaintScreen> {
  static const _actions = {
    'IN_PROGRESS': 'Start work',
    'RESOLVED': 'Mark as resolved',
    'CLOSED': 'Close complaint',
    'REJECTED': 'Reject complaint',
  };

  late final _service = context.read<ComplaintService>();
  late final _loader = DataLoader(() => _service.get(widget.id));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _change(String status) async {
    String? note;
    // The backend wants a note for these two
    if (status == 'RESOLVED' || status == 'REJECTED') {
      note = await showDialog<String>(context: context, builder: (_) => _NoteDialog(title: _actions[status]!));
      if (note == null || !mounted) return;
    }
    if (await runAction(context, () => _service.changeStatus(widget.id, status, note), done: 'Status changed')) {
      await _loader.load();
    }
  }

  /// Only active admins and committee members can get a complaint.
  Future<void> _assign() async {
    final members = context.read<MemberService>();
    Future<List<Member>> withRole(String role) =>
        fetchAll((page, size) => members.list(role: role, page: page, size: size));
    var people = <Member>[];
    final ok = await runAction(context, () async {
      final (admins, committee) = await (withRole('ADMIN'), withRole('COMMITTEE')).waitAll;
      people = [...admins, ...committee].where((m) => m.registrationStatus == 'ACTIVE').toList();
    });
    if (!ok || !mounted) return;
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(title: const Text('Assign to'), children: [
        for (final m in people)
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            onPressed: () => Navigator.pop(context, m.id),
            child: Text('${m.fullName} (${m.committeePosition ?? label(m.role)})'),
          ),
      ]),
    );
    if (chosen == null || !mounted) return;
    if (await runAction(context, () => _service.assign(widget.id, chosen), done: 'Complaint assigned')) {
      await _loader.load();
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Complaint',
        body: DataView(
          loader: _loader,
          builder: (context, Complaint c) => PageScroll(onRefresh: _loader.load, children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 6, children: [
                  StatusChip(c.status),
                  StatusChip(c.priority, text: '${label(c.priority)} priority'),
                ]),
                const SizedBox(height: 10),
                Text(c.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(c.description, style: const TextStyle(height: 1.5)),
                const Divider(),
                InfoRow('Category', label(c.category)),
                InfoRow('Sent by', c.submittedBy),
                InfoRow('Sent on', dayTime(c.createdAt)),
                InfoRow('Assigned to', c.assignedTo ?? 'Nobody yet'),
                if (c.resolvedAt != null) InfoRow('Resolved on', dayTime(c.resolvedAt)),
              ]),
            ),
            if ((c.resolutionNote ?? '').isNotEmpty)
              AppCard(
                color: c.status == 'REJECTED' ? AppColors.dangerSoft : AppColors.successSoft,
                child: Text('Note: ${c.resolutionNote}'),
              ),
            if (context.watch<AuthProvider>().isManager && c.nextStatuses.isNotEmpty) ...[
              if (c.status != 'RESOLVED') ...[
                AppButton('Assign to someone', icon: Icons.person_add_alt, outlined: true, onPressed: _assign),
                const SizedBox(height: 12),
              ],
              for (final status in c.nextStatuses) ...[
                AppButton(_actions[status]!,
                    outlined: status == 'REJECTED',
                    color: status == 'REJECTED' ? AppColors.danger : null,
                    onPressed: () => _change(status)),
                const SizedBox(height: 12),
              ],
            ],
          ]),
        ),
      );
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.title});

  final String title;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text(widget.title),
        content: AppField(
          label: 'Note for the member',
          hint: 'What was done, or why not',
          controller: _note,
          lines: 3,
          maxLength: 1000,
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
              onPressed: _note.text.trim().isEmpty ? null : () => Navigator.pop(context, _note.text.trim()),
              child: const Text('Save')),
        ],
      );
}
