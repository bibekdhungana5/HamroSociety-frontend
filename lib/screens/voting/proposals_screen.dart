import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../models/community.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/proposal_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'proposal_screen.dart';

class ProposalsScreen extends StatefulWidget {
  const ProposalsScreen({super.key});

  @override
  State<ProposalsScreen> createState() => _ProposalsScreenState();
}

class _ProposalsScreenState extends State<ProposalsScreen> {
  String? _status;
  late final _loader = ListLoader((page) => context.read<ProposalService>().list(status: _status, page: page));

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
  Widget build(BuildContext context) {
    final isManager = context.watch<AuthProvider>().isManager;
    return AppPage(
      title: 'Proposals and votes',
      action: isManager
          ? FilledButton.icon(
              onPressed: () => _open(const ProposalFormScreen()),
              icon: const Icon(Icons.add),
              label: const Text('New'))
          : null,
      body: Column(children: [
        FilterBar(
          values: [null, 'VOTING_OPEN', 'APPROVED', 'REJECTED', if (isManager) 'DRAFT'],
          selected: _status,
          onChanged: (v) {
            setState(() => _status = v);
            _loader.refresh(clear: true);
          },
        ),
        Expanded(
          child: PagedView(
            loader: _loader,
            emptyIcon: Icons.how_to_vote_outlined,
            emptyTitle: 'No proposals found',
            itemBuilder: (_, p) => AppCard(
              onTap: () => _open(ProposalScreen(id: p.id)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Text(p.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                  const SizedBox(width: 8),
                  StatusChip(p.status),
                ]),
                if (p.estimatedCost != null) ...[
                  const SizedBox(height: 4),
                  Text('Estimated cost ${money(p.estimatedCost!)}',
                      style: const TextStyle(color: AppColors.textSoft)),
                ],
                if (p.votingEndsAt != null) ...[
                  const SizedBox(height: 4),
                  Text('${p.hasEnded ? 'Ended' : 'Closes'} ${dayTime(p.votingEndsAt)}',
                      style: const TextStyle(color: AppColors.textSoft)),
                ],
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class ProposalFormScreen extends StatefulWidget {
  const ProposalFormScreen({super.key, this.proposal});

  final Proposal? proposal;

  @override
  State<ProposalFormScreen> createState() => _ProposalFormScreenState();
}

class _ProposalFormScreenState extends State<ProposalFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.proposal?.title);
  late final _description = TextEditingController(text: widget.proposal?.description);
  late final _cost = TextEditingController(
      text: widget.proposal?.estimatedCost == null ? '' : plainAmount(widget.proposal!.estimatedCost!));
  late final _quorum = TextEditingController(text: '${widget.proposal?.quorumPercent ?? 50}');
  late final _approval = TextEditingController(text: '${widget.proposal?.approvalPercent ?? 51}');

  @override
  void dispose() {
    for (final c in [_title, _description, _cost, _quorum, _approval]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<ProposalService>();
    final ok = await runAction(
      context,
      () => service.save(widget.proposal?.id, {
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'estimatedCost': num.tryParse(_cost.text.trim()),
        'quorumPercent': int.parse(_quorum.text.trim()),
        'approvalPercent': int.parse(_approval.text.trim()),
      }),
      done: 'Draft saved. Open the voting when it is ready',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.proposal == null ? 'New proposal' : 'Edit proposal',
        body: PageScroll(children: [
          Form(
            key: _form,
            child: AppCard(
              child: Column(children: [
                AppField(
                    label: 'Title',
                    hint: 'Install 8 solar street lights',
                    controller: _title,
                    validator: check.required,
                    maxLength: 200),
                AppField(
                    label: 'Description',
                    controller: _description,
                    validator: check.required,
                    lines: 5,
                    maxLength: 10000),
                AppField(
                  label: 'Estimated cost in Rs. (optional)',
                  controller: _cost,
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => (v ?? '').trim().isEmpty ? null : check.amount(v),
                ),
                AppField(
                    label: 'Members who must vote (%)',
                    helper: 'With fewer votes, the proposal is rejected',
                    controller: _quorum,
                    validator: check.percent,
                    keyboard: TextInputType.number),
                AppField(
                    label: 'Yes votes needed (%)',
                    helper: 'Abstain votes are not counted here',
                    controller: _approval,
                    validator: check.percent,
                    keyboard: TextInputType.number),
                AppButton('Save draft', onPressed: _save),
              ]),
            ),
          ),
        ]),
      );
}
