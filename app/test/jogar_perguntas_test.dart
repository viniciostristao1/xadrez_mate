import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/engine/chess.dart';
import 'package:xadrez_mate/screens/jogar_home_screen.dart';
import 'package:xadrez_mate/screens/jogo_screen.dart';
import 'package:xadrez_mate/services/i18n.dart';
import 'package:xadrez_mate/services/partida_service.dart';
import 'package:xadrez_mate/theme/app_theme.dart';

/// Tela Jogar: Retomar partida / Nova partida, botões de Nível e de cor
/// (mostram o último valor) e Dois jogadores.
void main() {
  final salvaExemplo = {
    'v': 1,
    'modo': 'contraRival',
    'level': 2,
    'cor': 'black',
    'fen': Board.fenInicial,
    'sans': ['e4', 'e5', 'Nf3'],
    'infos': [null, null, null],
    'snaps': [],
    'elapsed': 271,
  };

  int? nivel;
  ChessColor? cor;
  int iniciou = 0;
  Map<String, dynamic>? retomada;

  Future<void> abre(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
    Size tela = const Size(360, 640),
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    tester.view.physicalSize = tela;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await I18n.instance.setIdioma(Idioma.pt);
    nivel = null;
    cor = null;
    iniciou = 0;
    retomada = null;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.atual,
      home: JogarHomeScreen(
        onStart: (n, c) {
          nivel = n;
          cor = c;
          iniciou++;
        },
        onStartDoisJogadores: (_, _) {},
        onRetomar: (m) => retomada = m,
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('sem partida salva: Nova partida, nível, cor e dois jogadores',
      (tester) async {
    await abre(tester);
    expect(find.text(S.perguntaHub), findsOneWidget);
    expect(find.text(S.retomarPartida), findsNothing);
    expect(find.text(S.novaPartida), findsOneWidget);
    expect(find.text(S.doisJogadores), findsOneWidget);
    // botão de nível mostra o padrão (Iniciante) e o de cor, Brancas
    expect(find.text(S.nivelLabel), findsOneWidget);
    expect(find.text(S.nivelRival(3)), findsWidgets);
    expect(find.text('Treino de precisão'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Nova partida começa na hora com o nível e a cor padrão',
      (tester) async {
    await abre(tester);
    await tester.tap(find.text(S.novaPartida));
    await tester.pumpAndSettle();
    expect(iniciou, 1);
    expect(nivel, 3);
    expect(cor, ChessColor.white);
    expect(find.text(S.perguntaHub), findsOneWidget, reason: 'volta ao início');
  });

  testWidgets('botão de nível troca o nível e ele fica lembrado',
      (tester) async {
    await abre(tester);
    await tester.tap(find.text(S.nivelLabel));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaNivel), findsOneWidget);
    for (var n = 1; n <= 5; n++) {
      expect(find.text(S.nivelRival(n)), findsWidgets);
    }
    await tester.tap(find.text(S.nivelRival(5)));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaNivel), findsNothing, reason: 'lista fechou');

    await tester.tap(find.text(S.novaPartida));
    await tester.pumpAndSettle();
    expect(nivel, 5);

    // reabrindo a tela, o último nível continua valendo
    final prefs = await SharedPreferences.getInstance();
    await abre(tester, prefs: {'jogo_ultimo_nivel': prefs.getInt('jogo_ultimo_nivel')!});
    await tester.tap(find.text(S.novaPartida));
    await tester.pumpAndSettle();
    expect(nivel, 5);
  });

  testWidgets('botão de cor troca para Pretas', (tester) async {
    await abre(tester);
    await tester.tap(find.text(S.corLabel));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaCor), findsOneWidget);
    await tester.tap(find.text(S.pretas).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.novaPartida));
    await tester.pumpAndSettle();
    expect(cor, ChessColor.black);
  });

  testWidgets('com partida salva: Retomar mostra o resumo e chama onRetomar',
      (tester) async {
    await abre(tester,
        prefs: {'jogo_partida_salva': jsonEncode(salvaExemplo)});
    expect(find.text(S.retomarPartida), findsOneWidget);
    expect(find.textContaining(S.nivelRival(2)), findsWidgets);
    expect(find.textContaining('04:31'), findsOneWidget);
    expect(find.textContaining(S.nLances(3)), findsOneWidget);
    await tester.tap(find.text(S.retomarPartida));
    await tester.pumpAndSettle();
    expect(retomada, isNotNull);
    expect(retomada!['level'], 2);
    expect(iniciou, 0);
  });

  testWidgets('Nova partida com salva pede confirmação; cancelar não inicia',
      (tester) async {
    await abre(tester,
        prefs: {'jogo_partida_salva': jsonEncode(salvaExemplo)});
    await tester.tap(find.text(S.novaPartida));
    await tester.pumpAndSettle();
    expect(find.text(S.descartarTitulo), findsOneWidget);
    await tester.tap(find.text(S.cancelar));
    await tester.pumpAndSettle();
    expect(iniciou, 0);
    expect(find.text(S.retomarPartida), findsOneWidget);

    await tester.tap(find.text(S.novaPartida));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text(S.novaPartida)));
    await tester.pumpAndSettle();
    expect(iniciou, 1);
    expect(await PartidaService.carregar(), isNull);
    expect(find.text(S.retomarPartida), findsNothing);
  });

  testWidgets('dois jogadores: opções e começar; voltar (seta) volta ao início',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await I18n.instance.setIdioma(Idioma.pt);
    OrientacaoPecas? recebida;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.atual,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => JogarHomeScreen(
                  onStart: (_, _) {},
                  onStartDoisJogadores: (o, _) => recebida = o,
                ),
              )),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.doisJogadores));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaPartida2p), findsOneWidget);
    expect(find.text(S.perguntaHub), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaHub), findsOneWidget);
    expect(find.text('abrir'), findsNothing, reason: 'ainda na tela Jogar');

    await tester.tap(find.text(S.doisJogadores));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.comecarPartida));
    await tester.pumpAndSettle();
    expect(recebida, OrientacaoPecas.comoEsta);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget, reason: 'fechou a tela Jogar');
  });

  testWidgets('cabe em tela pequena (360x640), com e sem partida salva',
      (tester) async {
    await abre(tester);
    expect(tester.takeException(), isNull);
    await abre(tester,
        prefs: {'jogo_partida_salva': jsonEncode(salvaExemplo)});
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(S.nivelLabel));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('textos novos existem em pt, en e es', (tester) async {
    await I18n.instance.load();
    for (final i in [Idioma.pt, Idioma.en, Idioma.es]) {
      await I18n.instance.setIdioma(i);
      for (final t in [
        S.perguntaHub,
        S.retomarPartida,
        S.nivelLabel,
        S.corLabel,
        S.nLances(4),
        S.descartarTitulo,
        S.descartarTexto,
        S.cancelar,
        S.perguntaNivel,
        S.perguntaCor,
        S.perguntaPartida2p,
      ]) {
        expect(t.trim(), isNotEmpty);
      }
    }
    await I18n.instance.setIdioma(Idioma.en);
    expect(S.perguntaNivel, contains('opponent'));
    await I18n.instance.setIdioma(Idioma.pt);
  });
}
