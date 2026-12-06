import 'package:material_ui/material_ui.dart';

import '../data/chat_repository.dart';
import '../domain/chat_window.dart';
import '../domain/translator.dart';
import 'chat_screen.dart';
import 'connect_theme.dart';

/// Opens the current match. Registration and matching live in other use cases.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    required this.translator,
    this.clock,
  });

  final ChatRepository repository;
  final Translator translator;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    final session = repository.session;
    final partner = session.partner;
    final window = ChatWindow.evaluate(
      expiresAt: session.expiresAt,
      now: (clock ?? DateTime.now)(),
      status: session.status,
    );
    final country = partner.countryName;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Connect')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          children: [
            Text(
              "Today's match",
              style: theme.textTheme.titleMedium?.copyWith(
                color: ConnectColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ConnectColors.line),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.displayName,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (country.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        country,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: ConnectColors.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      window.canSend
                          ? 'Text only, until the 24-hour window ends.'
                          : 'The 24-hour window is over. You can still read the thread.',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => ChatScreen(
                      repository: repository,
                      translator: translator,
                      clock: clock,
                    ),
                  ),
                );
              },
              child: Text(window.canSend ? 'Open chat' : 'Read chat'),
            ),
            const SizedBox(height: 16),
            Text(
              repository.usesRemoteSession
                  ? 'This session is loaded from Supabase.'
                  : 'This demo keeps the session on the device and replies with a short script. No account is required.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: ConnectColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
