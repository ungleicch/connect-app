import 'package:material_ui/material_ui.dart';

import '../../chat/presentation/connect_theme.dart';
import '../domain/match_models.dart';
import 'matching_controller.dart';

/// Displays the UC2 daily match notification (partner country, preset avatar,
/// cultural tastes, and 24-hour window status) plus a manual demo trigger.
class MatchNotificationCard extends StatelessWidget {
  const MatchNotificationCard({
    super.key,
    required this.controller,
  });

  final MatchingController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final match = controller.notification;

    return DecoratedBox(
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'New Match Notification',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: ConnectColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (match != null) _WindowBadge(match: match, now: controller.now),
              ],
            ),
            const SizedBox(height: 16),
            if (controller.isLoading && match == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (match == null)
              Text(
                'No active match yet. Run daily matching to pair with someone worldwide.',
                style: theme.textTheme.bodyLarge,
              )
            else
              _PartnerDetails(partner: match.partner),
            if (controller.statusMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                controller.statusMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: ConnectColors.muted,
                ),
              ),
            ],
            if (controller.errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                controller.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: controller.isLoading ? null : controller.triggerDailyMatch,
              child: Text(
                controller.isLoading ? 'Matching...' : 'Run Daily Match',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartnerDetails extends StatelessWidget {
  const _PartnerDetails({required this.partner});

  final MatchedPartnerProfile partner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final country = partner.countryName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: ConnectColors.line,
              child: Text(
                partner.avatarLabel.substring(0, 1).toUpperCase(),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    partner.displayName,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    [
                      if (country.isNotEmpty) country,
                      partner.avatarLabel,
                    ].join(' • '),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: ConnectColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (partner.hasTastes) ...[
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Text(
            'Cultural Tastes',
            style: theme.textTheme.labelLarge?.copyWith(
              color: ConnectColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if ((partner.favoriteBook ?? '').trim().isNotEmpty)
            _TasteRow(label: 'Book', value: partner.favoriteBook!.trim()),
          if ((partner.favoriteSong ?? '').trim().isNotEmpty)
            _TasteRow(label: 'Song', value: partner.favoriteSong!.trim()),
          if ((partner.favoriteMovie ?? '').trim().isNotEmpty)
            _TasteRow(label: 'Movie', value: partner.favoriteMovie!.trim()),
        ],
      ],
    );
  }
}

class _TasteRow extends StatelessWidget {
  const _TasteRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: TextSpan(
          style: theme.textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class _WindowBadge extends StatelessWidget {
  const _WindowBadge({required this.match, required this.now});

  final DailyMatchNotification match;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final remaining = match.remainingAt(now);
    final active = match.isActiveAt(now);
    final label = active ? '${remaining.inHours}h left' : 'Window ended';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ConnectColors.line.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}