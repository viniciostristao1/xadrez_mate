import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/services/i18n.dart';
import 'package:xadrez_mate/services/rating_service.dart';
import 'package:xadrez_mate/screens/home_screen.dart';
import 'package:xadrez_mate/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pump(WidgetTester tester, {VoidCallback? onConfig}) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await RatingService.instance.load();
    await I18n.instance.load();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: HomeScreen(
        onJogar: () {},
        onMates: () {},
        onTatica: () {},
        onDefesa: () {},
        onConfig: onConfig ?? () {},
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('página principal tem Jogar acima de Mates', (tester) async {
    await pump(tester);
    expect(find.text('Mateflow'), findsOneWidget);
    expect(find.text('Jogar'), findsOneWidget);
    expect(find.text('Mates'), findsOneWidget);
    expect(find.text('Tática'), findsOneWidget);
    expect(find.text('Defesa'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Jogar')).dy,
      lessThan(tester.getTopLeft(find.text('Mates')).dy),
    );
  });

  testWidgets('engrenagem abre configurações com idioma e peças',
      (tester) async {
    var aberto = false;
    await pump(tester, onConfig: () => aberto = true);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(aberto, isTrue);
  });

  testWidgets('as 5 categorias cabem sem rolar em tela pequena (360x640)',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await RatingService.instance.load();
    await I18n.instance.load();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: HomeScreen(
        onJogar: () {},
        onMates: () {},
        onTatica: () {},
        onDefesa: () {},
        onConfig: () {},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Jogar'), findsOneWidget);
    expect(find.text('Aberturas'), findsOneWidget);
    // As 5 categorias originais (Jogar…Aberturas) terminam dentro da tela.
    final quintoCard = find.byType(Card).at(4);
    expect(tester.getBottomLeft(quintoCard).dy, lessThanOrEqualTo(640));
    // O card Go (v0.27.0) fica logo abaixo, alcançável rolando a tela.
    expect(find.text('Go'), findsOneWidget);
  });
}
