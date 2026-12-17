import 'dart:async';
import 'dart:math';

import 'package:flutter_async_taras/models/chat.dart';
import 'package:flutter_async_taras/screens/chat_screen.dart';
import 'package:flutter_async_taras/services/chat_feed.dart';
import 'package:flutter_async_taras/services/chat_service.dart';
import 'package:flutter_async_taras/services/fake_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Env {
  _Env(double failureRate)
      : api = FakeApi(failureRate: failureRate, random: Random(1)) {
    service = ChatService(api);
    feed = ChatFeed(random: Random(1));
  }
  final FakeApi api;
  late final ChatService service;
  late final ChatFeed feed;

  Widget app() => MaterialApp(
        home: ChatScreen(service: service, feed: feed, api: api),
      );
}

void main() {
  testWidgets('loads history and operator in parallel', (tester) async {
    final env = _Env(0);
    await tester.pumpWidget(env.app());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Не можу увійти в акаунт.'), findsOneWidget);
    expect(find.text('Оператор підтримки'), findsOneWidget);
  });

  testWidgets('empty history shows its own placeholder', (tester) async {
    final env = _Env(0)..service.emptyHistory = true;
    await tester.pumpWidget(env.app());
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Повідомлень ще немає'), findsOneWidget);
  });

  testWidgets('error shows retry and retry recovers', (tester) async {
    final env = _Env(1);
    await tester.pumpWidget(env.app());
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Повторити'), findsOneWidget);
    env.api.failureRate = 0;
    await tester.tap(find.text('Повторити'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Не можу увійти в акаунт.'), findsOneWidget);
  });

  testWidgets('send: sending -> delivered, typing, reply, unread',
      (tester) async {
    final env = _Env(0);
    await tester.pumpWidget(env.app());
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'Привіт');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();
    expect(find.textContaining('надсилається'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('доставлено'), findsWidgets);
    expect(find.text('Оператор друкує…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Оператор друкує…'), findsNothing);
    expect(find.textContaining('Дякуємо за звернення'), findsOneWidget);
    expect(find.byKey(const Key('unread-count')), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('timeout gives "not delivered" and retry works',
      (tester) async {
    final env = _Env(0);
    await tester.pumpWidget(env.app());
    await tester.pump(const Duration(seconds: 1));
    env.service.slowNetwork = true;
    await tester.enterText(find.byType(TextField), 'Алло');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump(const Duration(seconds: 4));
    expect(find.textContaining('не доставлено'), findsOneWidget);
    env.service.slowNetwork = false;
    await tester.pump(const Duration(seconds: 3)); // дочекатись "повільного" таймера
    await tester.tap(find.text('Надіслати повторно'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('не доставлено'), findsNothing);
    await tester.pump(const Duration(seconds: 6)); // відповідь оператора
  });

  testWidgets('leaving the screen mid-send/typing causes no errors',
      (tester) async {
    final env = _Env(0);
    await tester.pumpWidget(env.app());
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'Привіт');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump(const Duration(seconds: 1)); // оператор «друкує»
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });

  test('broadcast feed has two listeners; a plain stream would throw',
      () async {
    final feed = ChatFeed(
      random: Random(1),
      minDelay: const Duration(milliseconds: 10),
      maxDelay: const Duration(milliseconds: 20),
    );
    final a = <ChatMessage>[];
    final b = <ChatMessage>[];
    feed.incoming.listen(a.add);
    feed.incoming.listen(b.add);
    feed.operatorReplyTo('x');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(a.length, 1);
    expect(b.length, 1);
    feed.dispose();

    final plain = StreamController<int>();
    plain.stream.listen((_) {});
    expect(() => plain.stream.listen((_) {}), throwsStateError);
    await plain.close();
  });
}
