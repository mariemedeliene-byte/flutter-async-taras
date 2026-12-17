import '../models/chat.dart';
import 'fake_api.dart';

/// Сервіс чату: історія, профіль оператора та надсилання повідомлень.
/// Усі запити йдуть через [FakeApi] (затримка + керована частота збоїв).
class ChatService {
  ChatService(
    this._api, {
    this.sendTimeout = const Duration(seconds: 3),
  });

  final FakeApi _api;

  /// Після цього часу надсилання завершується [TimeoutException].
  final Duration sendTimeout;

  /// Для демонстрації порожньої історії.
  bool emptyHistory = false;

  /// Для демонстрації тайм-ауту: відповідь «сервера» приходить за 6 с.
  bool slowNetwork = false;

  Future<List<ChatMessage>> loadHistory() => _api.request(() {
        if (emptyHistory) return <ChatMessage>[];
        final now = DateTime.now();
        return [
          ChatMessage(
            id: -2,
            text: 'Добрий день! Чим можемо допомогти?',
            fromOperator: true,
            time: now.subtract(const Duration(days: 1)),
          ),
          ChatMessage(
            id: -1,
            text: 'Не можу увійти в акаунт.',
            fromOperator: false,
            time: now.subtract(const Duration(days: 1, minutes: -2)),
          ),
        ];
      }, delayMs: 900);

  Future<OperatorProfile> loadOperator() => _api.request(
        () => const OperatorProfile(name: 'Олена', role: 'Оператор підтримки'),
        delayMs: 600,
      );

  /// Надсилання: Future з `.timeout(...)`. [TimeoutException] означає
  /// «не доставлено», [StateError] від [FakeApi] — теж.
  Future<void> send(ChatMessage message) => _api
      .request<void>(() {}, delayMs: slowNetwork ? 6000 : 700)
      .timeout(sendTimeout);
}
