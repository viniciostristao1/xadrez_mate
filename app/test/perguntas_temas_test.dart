import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/data/aberturas_db.dart';
import 'package:xadrez_mate/data/defesa_db.dart';
import 'package:xadrez_mate/data/tatica_db.dart';
import 'package:xadrez_mate/models/abertura.dart';
import 'package:xadrez_mate/screens/abertura_lesson_screen.dart';
import 'package:xadrez_mate/screens/aberturas_fundamentos_screen.dart';
import 'package:xadrez_mate/screens/aberturas_home_screen.dart';
import 'package:xadrez_mate/screens/defesa_home_screen.dart';
import 'package:xadrez_mate/screens/tatica_home_screen.dart';
import 'package:xadrez_mate/services/i18n.dart';
import 'package:xadrez_mate/theme/app_theme.dart';

/// Tática, Defesa e Aberturas: uma pergunta por vez, com animação
/// (mesmo formato de Jogar e Mates).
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
      await TaticaDb.instance.load();
      await DefesaDb.instance.load();
      await AberturasDb.instance.load();
    });
  }

  Future<void> pump(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: home));
    await tester.pumpAndSettle();
  }

  group('Tática', () {
    String? tema;
    int? nivel;

    Future<void> abre(WidgetTester tester,
        {Size tela = const Size(360, 640)}) async {
      await prepara(tester, tela);
      tema = null;
      nivel = null;
      await pump(
        tester,
        TaticaHomeScreen(
          onDbLoaded: () async {},
          onStartTatica: (t, l) {
            tema = t;
            nivel = l;
          },
        ),
      );
    }

    testWidgets('1ª pergunta: só os 3 temas, sem níveis', (tester) async {
      await abre(tester);
      expect(find.text(S.perguntaTemaTatica), findsOneWidget);
      expect(find.text('Espeto'), findsOneWidget);
      expect(find.text('Descoberta'), findsOneWidget);
      expect(find.text('Sacrifício'), findsOneWidget);
      expect(find.text(S.perguntaDificuldade), findsNothing);
      expect(find.text('Fácil'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tema -> dificuldade (com contagem) -> inicia e recomeça',
        (tester) async {
      await abre(tester);
      await tester.tap(find.text('Descoberta'));
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaDificuldade), findsOneWidget);
      expect(find.text(S.perguntaTemaTatica), findsNothing);
      for (final l in [1, 2, 3]) {
        final n = TaticaDb.instance.countTemaLevel('descoberta', l);
        expect(find.text('$n ${S.problemas(n)}'), findsWidgets);
      }
      expect(tema, isNull, reason: 'só inicia depois da dificuldade');

      await tester.tap(find.text('Médio'));
      await tester.pumpAndSettle();
      expect(tema, 'descoberta');
      expect(nivel, 2);
      expect(find.text(S.perguntaTemaTatica), findsOneWidget);
    });

    testWidgets('voltar (seta) volta da dificuldade para os temas',
        (tester) async {
      await abre(tester);
      await tester.tap(find.text('Sacrifício'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaTemaTatica), findsOneWidget);
    });

    testWidgets('cabe em 360x640 nas duas perguntas', (tester) async {
      await abre(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Espeto'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Defesa', () {
    String? tema;
    int? nivel;

    Future<void> abre(WidgetTester tester) async {
      await prepara(tester, const Size(360, 640));
      tema = null;
      nivel = null;
      await pump(
        tester,
        DefesaHomeScreen(
          onDbLoaded: () async {},
          onStartDefesa: (t, l) {
            tema = t;
            nivel = l;
          },
        ),
      );
    }

    testWidgets('1ª pergunta: os 5 temas; escolher um leva aos níveis',
        (tester) async {
      await abre(tester);
      expect(find.text(S.perguntaTemaDefesa), findsOneWidget);
      for (final t in [
        S.defenderMate,
        S.salvarPeca,
        S.contraAtaque,
        S.neutralizar,
      ]) {
        expect(find.text(t), findsOneWidget);
      }
      // o 5º pode estar abaixo da dobra em tela pequena: rola até ele
      await tester.dragUntilVisible(
        find.text(S.defesaPrecisa),
        find.byType(SingleChildScrollView),
        const Offset(0, -150),
      );
      expect(find.text(S.defesaPrecisa), findsOneWidget);
      expect(find.text('Fácil'), findsNothing);

      await tester.tap(find.text(S.defesaPrecisa));
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaDificuldade), findsOneWidget);
      await tester.tap(find.text('Difícil'));
      await tester.pumpAndSettle();
      expect(tema, 'defesaPrecisa');
      expect(nivel, 3);
      expect(find.text(S.perguntaTemaDefesa), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Aberturas', () {
    // O texto 'Aberturas' também é o título da barra: pega o do cartão.
    Finder opcaoAberturas() => find.descendant(
          of: find.byType(Scrollable),
          matching: find.text('Aberturas'),
        );

    Future<void> abre(WidgetTester tester) async {
      await prepara(tester, const Size(360, 640));
      await pump(tester, const AberturasHomeScreen());
    }

    testWidgets('começa só com "O que você quer estudar?"', (tester) async {
      await abre(tester);
      expect(find.text(S.perguntaEstudarAbertura), findsOneWidget);
      expect(find.text('Fundamentos'), findsOneWidget);
      expect(opcaoAberturas(), findsOneWidget); // a opção (fora da barra)
      expect(find.text(S.perguntaTipoAbertura), findsNothing);
      expect(find.text('Brancas'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Fundamentos abre a página e as perguntas recomeçam',
        (tester) async {
      await abre(tester);
      await tester.tap(find.text('Fundamentos'));
      await tester.pumpAndSettle();
      expect(find.byType(AberturasFundamentosScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaEstudarAbertura), findsOneWidget);
    });

    testWidgets('estudar -> tipo -> abertura -> abre a lição', (tester) async {
      await abre(tester);
      // 1) Aberturas
      await tester.tap(opcaoAberturas());
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaTipoAbertura), findsOneWidget);
      expect(find.text(S.perguntaEstudarAbertura), findsNothing);
      for (final t in ['Brancas', 'Pretas vs 1.e4', 'Pretas vs 1.d4', 'Flanco']) {
        expect(find.text(t), findsOneWidget);
      }

      // 2) tipo: o 1º tipo que tenha alguma abertura pronta
      final db = AberturasDb.instance;
      final cor = [
        (AberturaCor.brancas, 'Brancas'),
        (AberturaCor.pretasVsE4, 'Pretas vs 1.e4'),
        (AberturaCor.pretasVsD4, 'Pretas vs 1.d4'),
        (AberturaCor.flanco, 'Flanco'),
      ].firstWhere((c) => db.porCor(c.$1).any((a) => a.steps.isNotEmpty));
      await tester.tap(find.text(cor.$2));
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaAbertura), findsOneWidget);
      expect(find.text(S.perguntaTipoAbertura), findsNothing);

      // 3) abertura pronta abre a lição
      final pronta = db.porCor(cor.$1).firstWhere((a) => a.steps.isNotEmpty);
      await tester.tap(find.text('${pronta.nome} (${pronta.eco})'));
      await tester.pumpAndSettle();
      expect(find.byType(AberturaLessonScreen), findsOneWidget);

      // ao voltar da lição, a lista do tipo continua à mostra
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaAbertura), findsOneWidget);
    });

    testWidgets('abertura sem conteúdo fica "em breve" e não abre',
        (tester) async {
      await abre(tester);
      final db = AberturasDb.instance;
      final emBreve = db.todas.where((a) => a.steps.isEmpty).toList();
      if (emBreve.isEmpty) return; // todas prontas: nada a verificar
      final a = emBreve.first;
      await tester.tap(opcaoAberturas());
      await tester.pumpAndSettle();
      final rotulo = switch (a.cor) {
        AberturaCor.brancas => 'Brancas',
        AberturaCor.pretasVsE4 => 'Pretas vs 1.e4',
        AberturaCor.pretasVsD4 => 'Pretas vs 1.d4',
        AberturaCor.flanco => 'Flanco',
      };
      await tester.tap(find.text(rotulo));
      await tester.pumpAndSettle();
      expect(find.textContaining('em breve'), findsWidgets);
      await tester.tap(find.text('${a.nome} (${a.eco})'));
      await tester.pumpAndSettle();
      expect(find.byType(AberturaLessonScreen), findsNothing);
      expect(find.text(S.perguntaAbertura), findsOneWidget);
    });

    testWidgets('voltar (seta) sobe uma pergunta por vez; na 1ª fecha',
        (tester) async {
      await abre(tester);
      await tester.tap(opcaoAberturas());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brancas'));
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaAbertura), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaTipoAbertura), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text(S.perguntaEstudarAbertura), findsOneWidget);
    });
  });

  testWidgets('textos das novas perguntas existem em pt, en e es',
      (tester) async {
    await I18n.instance.load();
    for (final i in [Idioma.pt, Idioma.en, Idioma.es]) {
      await I18n.instance.setIdioma(i);
      for (final t in [
        S.perguntaTemaTatica,
        S.perguntaTemaDefesa,
        S.perguntaEstudarAbertura,
        S.perguntaTipoAbertura,
        S.perguntaAbertura,
      ]) {
        expect(t.trim(), isNotEmpty);
      }
    }
    await I18n.instance.setIdioma(Idioma.pt);
  });
}
