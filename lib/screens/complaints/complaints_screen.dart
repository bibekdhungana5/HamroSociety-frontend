import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../models/community.dart';
import '../../providers/loaders.dart';
import '../../services/complaint_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'complaint_screen.dart';

/// My own complaints, or all of them when [manage] is true (admin and committee).
class ComplaintsScreen extends StatefulWidget {
  const ComplaintsScreen({super.key, this.manage = false});

  final bool manage;

  @override
  State<ComplaintsScreen> createState() => _ComplaintsScreenState();
}

class _ComplaintsScreenState extends State<ComplaintsScreen> {
  String? _status;
  late final _service = context.read<ComplaintService>();
  late final _loader =
      ListLoader((page) => widget.manage ? _service.all(status: _status, page: page) : _service.mine(page: page));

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
        title: widget.manage ? 'All complaints' : 'My complaints',
        action: FilledButton.icon(
            onPressed: () => _open(const ComplaintFormScreen()),
            icon: const Icon(Icons.add),
            label: const Text('New')),
        body: Column(children: [
          if (widget.manage)
            FilterBar(
              values: const [null, 'OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED', 'REJECTED'],
              selected: _status,
              onChanged: (v) {
                setState(() => _status = v);
                _loader.refresh(clear: true);
              },
            ),
          Expanded(
            child: PagedView(
              loader: _loader,
              emptyIcon: Icons.feedback_outlined,
              emptyTitle: 'No complaints',
              emptyText: widget.manage ? null : 'Tell the committee when something is wrong.',
              itemBuilder: (_, c) => AppCard(
                onTap: () => _open(ComplaintScreen(id: c.id)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text(c.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                    const SizedBox(width: 8),
                    StatusChip(c.status),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                    '${label(c.category)} - ${day(c.createdAt)}'
                    '${widget.manage && c.submittedBy != null ? ' - ${c.submittedBy}' : ''}',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSoft),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      );
}

class ComplaintFormScreen extends StatefulWidget {
  const ComplaintFormScreen({super.key});

  @override
  State<ComplaintFormScreen> createState() => _ComplaintFormScreenState();
}

class _ComplaintFormScreenState extends State<ComplaintFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String? _category;
  String _priority = 'MEDIUM';

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<ComplaintService>();
    final ok = await runAction(
      context,
      () => service.submit({
        'title': _title.text.trim(),
        'category': _category,
        'description': _description.text.trim(),
        'priority': _priority,
      }),
      done: 'Complaint sent',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'New complaint',
        body: PageScroll(children: [
          Form(
            key: _form,
            child: AppCard(
              child: Column(children: [
                AppField(
                    label: 'Title',
                    hint: 'Streetlight not working',
                    controller: _title,
                    validator: check.required,
                    maxLength: 200),
                AppDropdown<String>(
                    label: 'Category',
                    value: _category,
                    items: complaintCategories,
                    text: label,
                    onChanged: (v) => setState(() => _category = v)),
                AppDropdown<String>(
                    label: 'Priority',
                    value: _priority,
                    items: complaintPriorities,
                    text: label,
                    onChanged: (v) => setState(() => _priority = v!)),
                AppField(
                    label: 'Description',
                    hint: 'Describe the place and the problem clearly',
                    controller: _description,
                    validator: check.required,
                    lines: 5,
                    maxLength: 5000),
                AppButton('Submit complaint', onPressed: _submit),
              ]),
            ),
          ),
        ]),
      );
}
