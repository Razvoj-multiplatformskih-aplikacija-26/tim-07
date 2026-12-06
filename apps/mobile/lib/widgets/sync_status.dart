import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:messages/messages.dart';

import '../text/reservation_texts.dart';

const connectedMessage = 'Na vezi sa serverom';
const notRefreshedYetMessage = 'Još nije osveženo';

String refreshedAtMessage(DateTime at) =>
    'Osveženo ${formatDate(at)} u ${formatClock(at)}';

String refreshFailedMessage(String reason) =>
    'Osvežavanje nije uspelo: $reason';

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
    final status = context.watch<ConnectionCubit>().state;
    final online = status == ConnectionStatus.online;
    final refreshedAt = this.refreshedAt;
    final refreshFailure = this.refreshFailure;
    final color = online
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.error;

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            online ? Icons.cloud_done : Icons.cloud_off,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  online ? connectedMessage : noServerConnectionMessage,
                  style: theme.textTheme.bodySmall?.copyWith(color: color),
                ),
                Text(
                  refreshedAt == null
                      ? notRefreshedYetMessage
                      : refreshedAtMessage(refreshedAt),
                  style: theme.textTheme.bodySmall,
                ),
                if (refreshFailure != null)
                  Text(
                    refreshFailedMessage(refreshFailure),
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
