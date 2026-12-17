import 'dart:async';
import 'dart:math';

import '../models/chat.dart';

/// Вхідні повідомлення оператора.
///
/// [incoming] — `StreamController.broadcast()`: на нього підписані двоє
/// слухачів (список повідомлень і лічильник непрочитаних).
class ChatFeed {
  ChatFeed({
    Random? random,
    this.minDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(seconds: 5),
  }) : _random = random ?? Random();

  final Random _random;
  final Duration minDelay;
  final Duration maxDelay;

  final StreamController<ChatMessage> _incoming =
      StreamController<ChatMessage>.broadcast();
  final StreamController<bool> _typing = StreamController<bool>.broadcast();
  final Set<Timer> _timers = {};
  int _nextId = 1000;
  bool _disposed = false;

  Stream<ChatMessage> get incoming => _incoming.stream;

  /// `true`, поки оператор «друкує».
  Stream<bool> get typing => _typing.stream;

  /// Оператор відповість через випадкові 2–5 с.
  void operatorReplyTo(String text) {
    if (_disposed) return;
    final spanMs = maxDelay.inMilliseconds - minDelay.inMilliseconds;
    final delay = minDelay +
        Duration(milliseconds: spanMs <= 0 ? 0 : _random.nextInt(spanMs));
    late final Timer timer;
    timer = Timer(delay, () {
      _timers.remove(timer);
      if (_disposed) return;
      _typing.add(_timers.isNotEmpty);
      _incoming.add(ChatMessage(
        id: _nextId++,
        text: 'Дякуємо за звернення! Ми перевіряємо: «$text»',
        fromOperator: true,
        time: DateTime.now(),
      ));
    });
    _timers.add(timer);
    _typing.add(true);
  }

  /// Скасовує таймери та закриває обидва контролери.
  void dispose() {
    _disposed = true;
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _incoming.close();
    _typing.close();
  }
}
