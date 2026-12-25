import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/community.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/proposal_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'proposals_screen.dart';

class ProposalScreen extends StatefulWidget {
  const ProposalScreen({super.key, required this.id});

  final String id;

  @override
  State<ProposalScreen> createState() => _ProposalScreenState();
}

class _ProposalScreenState extends State<ProposalScreen> {
  static const _choices = {'FOR': 'Yes - Approve', 'AGAINST': 'No - Reject', 'ABSTAIN': 'Abstain'};

  late final _service = context.read<ProposalService>();
  late final _loader = DataLoader(() => _service.get(widget.id));
  String? _choice;

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _vote() async {
    final yes = await confirm(context,
        title: 'Cast this vote?', text: '${_choices[_choice]}. You can vote only once.', yes: 'Cast vote');
    if (!yes || !mounted) return;
    // Reload after an error too: the voting may have closed
    await runAction(context, () => _service.vote(widget.id, _choice!), done: 'Vote saved');
    await _loader.load();
  }

  Future<void> _openVoting() async {
    final ends = await showDialog<DateTime>(context: context, builder: (_) => const _OpenVotingDialog());
    if (ends == null || !mounted) return;
    if (await runAction(context, () => _service.openVoting(widget.id, null, ends), done: 'Voting opened')) {
      await _loader.load();
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Proposal',
        body: DataView(
          loader: _loader,
          builder: (context, ProposalDetail detail) {
            final p = detail.proposal;
            return PageScroll(onRefresh: _loader.load, children: [
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  StatusChip(p.status),
                  const SizedBox(height: 10),
                  Text(p.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(p.description, style: const TextStyle(height: 1.5)),
                  const Divider(),
                  if (p.estimatedCost != null) InfoRow('Estimated cost', money(p.estimatedCost!)),
                  if (p.votingStartsAt != null) InfoRow('Voting starts', dayTime(p.votingStartsAt)),
                  if (p.votingEndsAt != null) InfoRow('Voting ends', dayTime(p.votingEndsAt)),
                  InfoRow('Members who must vote', '${p.quorumPercent}%'),
                  InfoRow('Yes votes needed', '${p.approvalPercent}%'),
                  InfoRow('Proposed by', p.proposedBy),
                ]),
              ),
              if (p.isDraft && context.watch<AuthProvider>().isManager) ...[
                AppButton('Open voting', icon: Icons.how_to_vote_outlined, onPressed: _openVoting),
                const SizedBox(height: 12),
                AppButton('Edit', icon: Icons.edit_outlined, outlined: true, onPressed: () async {
                  await openPage(context, ProposalFormScreen(proposal: p));
                  await _loader.load();
                }),
              ],
              if (detail.myVote != null)
                AppTile(
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                    title: 'Your vote: ${_choices[detail.myVote]}'),
              if (detail.myVote == null && p.canVote) ..._ballot(),
              if (p.status == 'VOTING_OPEN' && !p.canVote)
                AppTile(
                    icon: Icons.schedule,
                    title: p.hasEnded ? 'Voting has ended' : 'Voting has not started yet',
                    subtitle: p.hasEnded ? 'The result will show here soon.' : null),
              if (p.status == 'VOTING_OPEN' && detail.myVote != null && !p.hasEnded)
                const Text('The votes are shown after the voting ends.',
                    textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSoft)),
              if (detail.counts != null) _result(detail.counts!),
            ]);
          },
        ),
      );

  List<Widget> _ballot() => [
        const SectionTitle('Choose your vote'),
        for (final MapEntry(key: value, value: text) in _choices.entries)
          AppCard(
            borderColor: _choice == value ? AppColors.primary : null,
            onTap: () => setState(() => _choice = value),
            child: Row(children: [
              Icon(_choice == value ? Icons.radio_button_checked : Icons.radio_button_off, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
            ]),
          ),
        const AppCard(
          color: AppColors.neutralSoft,
          child: Row(children: [
            Icon(Icons.info_outline, size: 20, color: AppColors.primary),
            SizedBox(width: 10),
            Expanded(child: Text('You can vote only once')),
          ]),
        ),
        AppButton('Cast vote', onPressed: _choice == null ? null : _vote),
      ];

  Widget _result(VoteCounts counts) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Result (${counts.total} votes)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _bar('Yes', counts.inFavor, counts.total, AppColors.success),
          _bar('No', counts.against, counts.total, AppColors.dangerStrong),
          _bar('Abstain', counts.abstain, counts.total, AppColors.textSoft),
        ]),
      );

  Widget _bar(String name, int votes, int total, Color color) {
    final part = total == 0 ? 0.0 : votes / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text(name, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
          Text('$votes votes (${(part * 100).round()}%)', style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
              value: part, minHeight: 8, color: color, backgroundColor: AppColors.neutralSoft),
        ),
      ]),
    );
  }
}

class _OpenVotingDialog extends StatefulWidget {
  const _OpenVotingDialog();

  @override
  State<_OpenVotingDialog> createState() => _OpenVotingDialogState();
}

class _OpenVotingDialogState extends State<_OpenVotingDialog> {
  DateTime? _ends = DateTime.now().add(const Duration(days: 7));

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('Open voting'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Voting starts now and all members get a notification. The proposal cannot be edited after this.'),
          const SizedBox(height: 16),
          DateField(
              label: 'Voting ends',
              value: _ends,
              withTime: true,
              first: DateTime.now(),
              onChanged: (v) => setState(() => _ends = v)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, _ends), child: const Text('Open voting')),
        ],
      );
}
