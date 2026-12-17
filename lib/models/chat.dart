/// Статус надісланого повідомлення.
enum MessageStatus { sending, delivered, failed }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.fromOperator,
    required this.time,
    this.status = MessageStatus.delivered,
  });

  final int id;
  final String text;
  final bool fromOperator;
  final DateTime time;
  final MessageStatus status;

  ChatMessage copyWith({MessageStatus? status}) => ChatMessage(
        id: id,
        text: text,
        fromOperator: fromOperator,
        time: time,
        status: status ?? this.status,
      );
}

/// Профіль оператора підтримки.
class OperatorProfile {
  const OperatorProfile({required this.name, required this.role});

  final String name;
  final String role;
}
