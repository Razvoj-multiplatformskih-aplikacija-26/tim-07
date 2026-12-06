import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:messages/messages.dart';

import '../text/reservation_texts.dart';

const connectedMessage = 'Na vezi sa serverom';
const connectingMessage = 'Povezivanje…';
const refreshFailedLabel = 'Osvežavanje nije uspelo';
const notRefreshedYetMessage = 'Još nije osveženo';

String refreshedAtMessage(DateTime at) =>
    'Osveženo ${formatDate(at)} u ${formatClock(at)}';

class SyncStatus extends StatelessWidget {
  final DateTime? refreshedAt;
  final String? refreshFailure;
  final EdgeInsetsGeometry padding;

  const SyncStatus({
    super.key,
    this.refreshedAt,
    this.refreshFailure,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final online =
        context.watch<ConnectionCubit>().state == ConnectionStatus.online;
    final refreshedAt = this.refreshedAt;
    final refreshFailure = this.refreshFailure;
    final (icon, color, label) = switch ((online, refreshFailure)) {
      (false, _) => (Icons.cloud_off, colors.error, noServerConnectionMessage),
      (true, String()) => (
        Icons.sync_problem,
        colors.tertiary,
        refreshFailedLabel,
      ),
      (true, null) when refreshedAt == null => (
        Icons.cloud_sync,
        colors.onSurfaceVariant,
        connectingMessage,
      ),
      (true, null) => (Icons.cloud_done, colors.primary, connectedMessage),
    };

    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
                  Text(
                    refreshedAt == null
                        ? notRefreshedYetMessage
                        : refreshedAtMessage(refreshedAt),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (refreshFailure != null)
                    Text(refreshFailure, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
