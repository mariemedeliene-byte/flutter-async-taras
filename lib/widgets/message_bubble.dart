import 'package:material_ui/material_ui.dart';

import '../models/chat.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message, this.onRetry});

  final ChatMessage message;
  final VoidCallback? onRetry;

  String get _time {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(message.time.hour)}:${two(message.time.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final mine = !message.fromOperator;
    final scheme = Theme.of(context).colorScheme;
    final failed = message.status == MessageStatus.failed;
    final status = switch (message.status) {
      MessageStatus.sending => 'надсилається',
      MessageStatus.delivered => 'доставлено',
      MessageStatus.failed => 'не доставлено',
    };
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.all(10),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: mine ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: failed ? Border.all(color: scheme.error) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message.text),
            const SizedBox(height: 4),
            Text(
              mine ? '$_time · $status' : _time,
              style: TextStyle(
                fontSize: 11,
                color: failed ? scheme.error : scheme.onSurfaceVariant,
              ),
            ),
            if (failed && onRetry != null)
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Надіслати повторно'),
              ),
          ],
        ),
      ),
    );
  }
}
