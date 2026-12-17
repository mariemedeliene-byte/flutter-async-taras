import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/chat.dart';
import '../services/chat_feed.dart';
import '../services/chat_service.dart';
import '../services/fake_api.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.service,
    required this.feed,
    required this.api,
  });

  final ChatService service;
  final ChatFeed feed;
  final FakeApi api;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final List<ChatMessage> _messages = [];
  OperatorProfile? _operator;
  int _unread = 0;
  int _nextId = 1;

  // Future створюється в initState/_retry, а не в build().
  late Future<void> _initial;

  // Два слухачі одного broadcast-потоку.
  StreamSubscription<ChatMessage>? _listSub;
  StreamSubscription<ChatMessage>? _counterSub;

  @override
  void initState() {
    super.initState();
    _initial = _load();
    _listSub = widget.feed.incoming.listen((m) {
      if (!mounted) return;
      setState(() => _messages.add(m));
    });
    _counterSub = widget.feed.incoming.listen((_) {
      if (!mounted) return;
      setState(() => _unread++);
    });
  }

  /// Історія й профіль оператора вантажаться паралельно (Future.wait)
  /// з тайм-аутом 3 с.
  Future<void> _load() async {
    final results = await Future.wait<Object>([
      widget.service.loadHistory(),
      widget.service.loadOperator(),
    ]).timeout(const Duration(seconds: 3));
    if (!mounted) return;
    _messages
      ..clear()
      ..addAll(results[0] as List<ChatMessage>);
    _operator = results[1] as OperatorProfile;
  }

  void _retryLoad() {
    final future = _load();
    setState(() {
      _initial = future;
    });
  }

  void _setStatus(int id, MessageStatus status) {
    final i = _messages.indexWhere((m) => m.id == id);
    if (i < 0) return;
    setState(() => _messages[i] = _messages[i].copyWith(status: status));
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    final message = ChatMessage(
      id: _nextId++,
      text: text,
      fromOperator: false,
      time: DateTime.now(),
      status: MessageStatus.sending,
    );
    setState(() {
      _messages.add(message);
      _unread = 0; // користувач активний — вважаємо прочитаним
    });
    await _deliver(message);
  }

  Future<void> _deliver(ChatMessage message) async {
    _setStatus(message.id, MessageStatus.sending);
    try {
      await widget.service.send(message);
      if (!mounted) return;
      _setStatus(message.id, MessageStatus.delivered);
      widget.feed.operatorReplyTo(message.text);
    } on TimeoutException {
      if (!mounted) return;
      _setStatus(message.id, MessageStatus.failed);
    } catch (_) {
      if (!mounted) return;
      _setStatus(message.id, MessageStatus.failed);
    }
  }

  @override
  void dispose() {
    _listSub?.cancel();
    _counterSub?.cancel();
    widget.feed.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_operator?.name ?? 'Підтримка'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: Badge(
                isLabelVisible: _unread > 0,
                label: Text('$_unread', key: const Key('unread-count')),
                child: IconButton(
                  tooltip: 'Позначити прочитаним',
                  icon: const Icon(Icons.mark_chat_unread_outlined),
                  onPressed: () => setState(() => _unread = 0),
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'fail':
                  widget.api.failureRate =
                      widget.api.failureRate >= 1 ? 0.2 : 1.0;
                case 'empty':
                  widget.service.emptyHistory = !widget.service.emptyHistory;
                  _retryLoad();
                case 'slow':
                  widget.service.slowNetwork = !widget.service.slowNetwork;
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'fail', child: Text('Симулювати збій сервера')),
              PopupMenuItem(value: 'empty', child: Text('Порожня історія')),
              PopupMenuItem(
                  value: 'slow', child: Text('Повільна мережа (тайм-аут)')),
            ],
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _initial,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 8),
                  const Text('Не вдалося завантажити чат'),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _retryLoad,
                    child: const Text('Повторити'),
                  ),
                ],
              ),
            );
          }
          return _buildChat();
        },
      ),
    );
  }

  Widget _buildChat() {
    return Column(
      children: [
        if (_operator != null)
          ListTile(
            dense: true,
            leading: const CircleAvatar(child: Icon(Icons.support_agent)),
            title: Text(_operator!.name),
            subtitle: Text(_operator!.role),
          ),
        Expanded(
          child: _messages.isEmpty
              ? const Center(
                  child: Text('Повідомлень ще немає.\nНапишіть оператору.',
                      textAlign: TextAlign.center),
                )
              : ListView.builder(
                  reverse: true,
                  itemCount: _messages.length,
                  itemBuilder: (context, i) {
                    final m = _messages[_messages.length - 1 - i];
                    return MessageBubble(
                      message: m,
                      onRetry: () => _deliver(m),
                    );
                  },
                ),
        ),
        StreamBuilder<bool>(
          stream: widget.feed.typing,
          initialData: false,
          builder: (context, snapshot) => snapshot.data == true
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Оператор друкує…',
                        style: TextStyle(fontStyle: FontStyle.italic)),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    decoration: const InputDecoration(
                      hintText: 'Повідомлення',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                IconButton(
                  tooltip: 'Надіслати',
                  icon: const Icon(Icons.send),
                  onPressed: _send,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
