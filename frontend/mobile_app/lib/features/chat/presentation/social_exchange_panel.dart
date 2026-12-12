import 'package:material_ui/material_ui.dart';

import '../data/in_memory_chat_repository.dart';

/// Session-end UI for the local prototype and its scripted partner.
class SocialExchangePanel extends StatefulWidget {
  const SocialExchangePanel({super.key, required this.repository});

  final InMemoryChatRepository repository;

  @override
  State<SocialExchangePanel> createState() => _SocialExchangePanelState();
}

class _SocialExchangePanelState extends State<SocialExchangePanel> {
  Future<void> _askForHandle() async {
    var input = '';
    final handle = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Share a social handle'),
          content: TextField(
            autofocus: true,
            maxLength: 64,
            decoration: const InputDecoration(
              labelText: 'Social handle',
              hintText: '@your_handle',
            ),
            onChanged: (value) => setDialogState(() => input = value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: input.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(input),
              child: const Text('Agree to share'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || handle == null) return;

    final repository = widget.repository;
    setState(() {
      repository.socialExchange.consent(
        userId: repository.session.myUserId,
        handle: handle,
        now: repository.now(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final repository = widget.repository;
    final session = repository.session;
    final exchange = repository.socialExchange;
    final now = repository.now();

    if (!now.isBefore(exchange.expiresAt)) {
      return const Text('Social sharing window ended.');
    }
    if (!exchange.isOpen(now)) return const SizedBox.shrink();

    final partnerName = session.partner.displayName;
    final partnerHandle = exchange.visibleHandleFor(session.myUserId, now);
    final myHandle = exchange.visibleHandleFor(session.partner.userId, now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Exchange social handles',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (partnerHandle != null && myHandle != null) ...[
          SelectableText('$partnerName shared: $partnerHandle'),
          SelectableText('You shared: $myHandle'),
        ] else if (exchange.hasConsented(session.myUserId)) ...[
          Text('You agreed. Waiting for $partnerName to agree.'),
          TextButton(
            onPressed: () => setState(() {
              exchange.consent(
                userId: session.partner.userId,
                handle: '@yuki_demo',
                now: repository.now(),
              );
            }),
            child: Text('Simulate $partnerName agreeing'),
          ),
        ] else ...[
          const Text(
            'Both people must agree before sharing. Handles are visible '
            'for up to 24 hours after chat ends.',
          ),
          TextButton(
            onPressed: _askForHandle,
            child: const Text('Enter my social handle'),
          ),
        ],
        if (repository.demoTimeControls)
          TextButton(
            onPressed: () => setState(() {
              repository.advanceDemoTo(exchange.expiresAt);
            }),
            child: const Text('Demo: End sharing now'),
          ),
      ],
    );
  }
}
