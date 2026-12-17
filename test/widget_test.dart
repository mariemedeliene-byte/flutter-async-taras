import 'package:flutter_navigation_taras/main.dart';
import 'package:flutter_navigation_taras/router.dart';
import 'package:flutter_navigation_taras/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    appState.logOut();
    appState.clearCart();
  });

  testWidgets('оформлення без входу веде на /login, після входу - на /checkout',
      (tester) async {
    await tester.pumpWidget(const FoodApp());
    await tester.pumpAndSettle();
    appState.addToCart('2', '1');

    router.go('/checkout');
    await tester.pumpAndSettle();
    expect(find.text('Вхід'), findsOneWidget);

    appState.logIn();
    await tester.pumpAndSettle();
    expect(find.text('Оформлення замовлення'), findsOneWidget);
  });

  testWidgets('оформлення з порожнім кошиком веде на /restaurants',
      (tester) async {
    await tester.pumpWidget(const FoodApp());
    appState.logIn();
    router.go('/checkout');
    await tester.pumpAndSettle();
    expect(find.text('Оформлення замовлення'), findsNothing);
    expect(router.state.uri.path, '/restaurants');
  });

  testWidgets('страва у вкладці «Ресторани» зберігається після «Кошика»',
      (tester) async {
    await tester.pumpWidget(const FoodApp());
    router.go('/restaurants/2/dish/1');
    await tester.pumpAndSettle();
    expect(find.text('Піца Маргарита'), findsWidgets);

    await tester.tap(find.text('Кошик'));
    await tester.pumpAndSettle();
    expect(find.text('Кошик порожній'), findsOneWidget);

    await tester.tap(find.text('Ресторани'));
    await tester.pumpAndSettle();
    expect(find.text('У кошик'), findsOneWidget);
  });

  testWidgets('обрана адреса повертається в кошик', (tester) async {
    await tester.pumpWidget(const FoodApp());
    router.go('/cart');
    await tester.pumpAndSettle();
    expect(find.text('Адресу не обрано'), findsOneWidget);

    await tester.tap(find.text('Обрати адресу'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('вул. Лесі Українки, 7'));
    await tester.pumpAndSettle();
    expect(find.text('вул. Лесі Українки, 7'), findsOneWidget);
  });

  testWidgets('невідома адреса показує errorBuilder', (tester) async {
    await tester.pumpWidget(const FoodApp());
    router.go('/nope');
    await tester.pumpAndSettle();
    expect(find.text('Сторінку не знайдено'), findsOneWidget);
  });
}
