import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/data/aberturas_db.dart';
import 'package:xadrez_mate/screens/abertura_lesson_screen.dart';
import 'package:xadrez_mate/screens/aberturas_fundamentos_screen.dart';
import 'package:xadrez_mate/services/i18n.dart';
import 'package:xadrez_mate/theme/app_theme.dart';

/// Aberturas sem rolagem: em toda etapa, o botão de avançar fica dentro da
/// tela (360x680, a altura mínima suportada) e não há erro de overflow.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> prepara(WidgetTester tester, Size tela) async {
    tester.view.physicalSize = tela;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await I18n.instance.setIdioma(Idioma.pt);
    await tester.runAsync(() async {
      await AberturasDb.instance.load();
    });
  }

  Future<void> pump(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: home));
    await tester.pumpAndSettle();
  }

  /// Botão Próximo/Concluído (o último ElevatedButton da tela: fica por último).
  Finder botaoAvancar() => find.byType(ElevatedButton).last;

  testWidgets('Fundamentos: 6 páginas, cada uma cabe sem rolar', (tester) async {
    await prepara(tester, const Size(360, 680));
    await pump(tester, const AberturasFundamentosScreen());

    for (var i = 0; i < 6; i++) {
      expect(tester.takeException(), isNull, reason: 'página ${i + 1}');
      expect(find.text('${i + 1}/6'), findsOneWidget);
      final fundo = tester.getBottomLeft(botaoAvancar()).dy;
      expect(fundo, lessThanOrEqualTo(680), reason: 'página ${i + 1}');
      expect(find.byType(Scrollable), findsNothing);
      if (i < 5) {
        await tester.tap(botaoAvancar());
        await tester.pumpAndSettle();
      }
    }
    // na última página o botão é "Concluído ✓" (ele fecha a tela)
    expect(find.text('Concluído ✓'), findsOneWidget);
  });

  testWidgets('Aberturas com conteúdo: toda etapa cabe sem rolar (360x680)',
      (tester) async {
    await prepara(tester, const Size(360, 680));
    final prontas = AberturasDb.instance.todas.where((a) => a.steps.isNotEmpty).toList();
    expect(prontas, isNotEmpty);

    for (final a in prontas) {
      await pump(tester, AberturaLessonScreen(abertura: a));
      // uma etapa por tela; o laço vai até o botão Concluído (limite: 20 telas)
      for (var i = 0; i < 20; i++) {
        final rotulo = '${a.nome} tela ${i + 1}';
        expect(tester.takeException(), isNull, reason: rotulo);
        final fundo = tester.getBottomLeft(botaoAvancar()).dy;
        expect(fundo, lessThanOrEqualTo(680), reason: rotulo);
        expect(find.byType(Scrollable), findsNothing, reason: rotulo);
        if (find.text('Concluído ✓').evaluate().isNotEmpty) break;
        await tester.tap(botaoAvancar());
        await tester.pumpAndSettle();
      }
      expect(find.text('Concluído ✓'), findsOneWidget, reason: a.nome);
    }
  });

  testWidgets('a troca de etapa é animada (a tela não fica parada)', (tester) async {
    await prepara(tester, const Size(412, 915));
    final ruy = AberturasDb.instance.todas.firstWhere((a) => a.nome == 'Ruy Lopez' && a.steps.isNotEmpty);
    await pump(tester, AberturaLessonScreen(abertura: ruy));
    await tester.tap(botaoAvancar());
    await tester.pump(const Duration(milliseconds: 100));
    // no meio da animação há duas camadas (a etapa saindo e a nova entrando)
    expect(find.byType(FadeTransition), findsWidgets);
    await tester.pumpAndSettle();
  });
}
