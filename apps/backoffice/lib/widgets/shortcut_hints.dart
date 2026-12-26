import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Prečica za pretragu prati platformu: ⌘K na macOS-u, Ctrl+K na ostalim.
SingleActivator searchShortcut() =>
    defaultTargetPlatform == TargetPlatform.macOS
    ? const SingleActivator(LogicalKeyboardKey.keyK, meta: true)
    : const SingleActivator(LogicalKeyboardKey.keyK, control: true);

String searchShortcutLabel() =>
    defaultTargetPlatform == TargetPlatform.macOS ? '⌘K' : 'Ctrl+K';

class ShortcutHints extends StatelessWidget {
  const ShortcutHints({super.key});

  static const hints = <(String, String)>[
    ('↑ ↓', 'kretanje'),
    ('Home / End', 'prva / poslednja'),
    ('Enter', 'akcije'),
    ('PgUp / PgDn', 'strana'),
    ('P', 'potvrdi'),
    ('O', 'odbij / otkaži'),
    ('R', 'osveži'),
    ('Esc', 'nazad / poništi izbor'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: theme.colorScheme.surfaceContainerLow,
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          for (final (key, label) in [
            ...hints,
            (searchShortcutLabel(), 'pretraga'),
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outline),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(key, style: theme.textTheme.labelSmall),
                ),
                const SizedBox(width: 6),
                Text(label, style: theme.textTheme.bodySmall),
              ],
            ),
        ],
      ),
    );
  }
}
