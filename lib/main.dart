import 'package:material_ui/material_ui.dart';

import 'screens/chat_screen.dart';
import 'services/chat_feed.dart';
import 'services/chat_service.dart';
import 'services/fake_api.dart';

void main() => runApp(const SupportChatApp());

class SupportChatApp extends StatelessWidget {
  const SupportChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    final api = FakeApi(failureRate: 0.2);
    return MaterialApp(
      title: 'Чат служби підтримки',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: ChatScreen(
        service: ChatService(api),
        feed: ChatFeed(),
        api: api,
      ),
    );
  }
}
