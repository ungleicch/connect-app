import 'package:material_ui/material_ui.dart';

import '../../matching/data/in_memory_matching_repository.dart';
import '../../matching/data/matching_repository.dart';
import '../../matching/presentation/match_notification_card.dart';
import '../../matching/presentation/matching_controller.dart';
import '../../onboarding/domain/registration.dart';
import '../../onboarding/presentation/avatar_image.dart';
import '../data/chat_repository.dart';
import '../domain/chat_window.dart';
import '../domain/translator.dart';
import 'chat_screen.dart';
import 'connect_theme.dart';

/// Opens the current match and displays the UC2 daily match notification.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    required this.translator,
    this.matchingRepository,
    this.clock,
    this.currentUser,
  });

  final ChatRepository repository;
  final Translator translator;
  final MatchingRepository? matchingRepository;
  final DateTime Function()? clock;

  /// The user who just finished onboarding, if any.
  final RegisteredUser? currentUser;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final MatchingController _matchingController;

  @override
  void initState() {
    super.initState();
    _matchingController = MatchingController(
      repository:
      widget.matchingRepository ??
          InMemoryMatchingRepository(clock: widget.clock),
      userId: widget.repository.session.myUserId,
      clock: widget.clock,
    );
    _matchingController.loadActiveMatch();
  }

  @override
  void dispose() {
    _matchingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.repository.session;
    final window = ChatWindow.evaluate(
      expiresAt: session.expiresAt,
      now: (widget.clock ?? DateTime.now)(),
      status: session.status,
    );
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Connect')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          children: [
            if (widget.currentUser != null) ...[
              Row(
                key: const Key('signed-in-as'),
                children: [
                  if (avatarById(widget.currentUser!.avatarId) case final avatar?)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: AvatarImage(preset: avatar, size: 28),
                    ),
                  Expanded(
                    child: Text(
                      'Signed in as ${widget.currentUser!.displayName}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ConnectColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Text(
              "Today's match",
              style: theme.textTheme.titleMedium?.copyWith(
                color: ConnectColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: _matchingController,
              builder: (context, _) {
                return MatchNotificationCard(controller: _matchingController);
              },
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => ChatScreen(
                      repository: widget.repository,
                      translator: widget.translator,
                      clock: widget.clock,
                    ),
                  ),
                );
                if (mounted) setState(() {});
              },
              child: Text(window.canSend ? 'Open chat' : 'Read chat'),
            ),
            const SizedBox(height: 16),
            Text(
              widget.repository.usesRemoteSession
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