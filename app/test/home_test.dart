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

  Future<void> pump(WidgetTester tester,
      {VoidCallback? onConfig, VoidCallback? onGoAprender}) async {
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
        onGoAprender: onGoAprender,
        onConfig: onConfig ?? () {},
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('Go: Jogar livre fica em cima de Aprender o Go',
      (tester) async {
    await pump(tester);
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    final jogar = tester.getTopLeft(find.text('Jogar livre')).dy;
    final aprender = tester.getTopLeft(find.text('Aprender o Go')).dy;
    expect(jogar, lessThan(aprender));
  });

  testWidgets('seletor Go ao lado do logo troca os cartões',
      (tester) async {
    var aprender = false;
    await pump(tester, onGoAprender: () => aprender = true);
    // começa em Xadrez
    expect(find.text('Mates'), findsOneWidget);
    expect(find.text('Aprender o Go'), findsNothing);

    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(find.text('Mates'), findsNothing);
    expect(find.text('Aprender o Go'), findsOneWidget);
    expect(find.text('Jogar livre'), findsOneWidget);

    await tester.tap(find.text('Aprender o Go'));
    await tester.pumpAndSettle();
    expect(aprender, isTrue);

    await tester.tap(find.text('Xadrez'));
    await tester.pumpAndSettle();
    expect(find.text('Mates'), findsOneWidget);
  });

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
    // O seletor Xadrez | Go fica ao lado do logo, sem ocupar linha extra.
    expect(find.text('Go'), findsOneWidget);
  });
}
