import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/data/trilha_passos.dart';
import 'package:xadrez_mate/engine/trilha.dart';
import 'package:xadrez_mate/engine/trilha_partida.dart';
import 'package:xadrez_mate/screens/home_screen.dart';
import 'package:xadrez_mate/screens/regras_screen.dart';
import 'package:xadrez_mate/screens/trilha_guia_screen.dart';
import 'package:xadrez_mate/screens/trilha_home_screen.dart';
import 'package:xadrez_mate/screens/trilha_jogo_screen.dart';
import 'package:xadrez_mate/services/trilha_partida_service.dart';
import 'package:xadrez_mate/theme/app_colors.dart';
import 'package:xadrez_mate/widgets/celebracao.dart';
import 'package:xadrez_mate/widgets/trilha_tabuleiro.dart';

import 'apoio_telas.dart';

final _tabuleiro = find.byType(TrilhaTabuleiro);

TrilhaTabuleiro tabuleiro(WidgetTester t) => t.widget(_tabuleiro);

Future<void> tocar(WidgetTester t, int p) async {
  final r = t.getRect(_tabuleiro);
  await t.tapAt(r.topLeft + GeoTrilha(r.width).ponto(p));
  await t.pumpAndSettle();
}

/// Toca no ponto e espera o rival responder.
Future<void> jogar(WidgetTester t, int p) async {
  await tocar(t, p);
  await t.pump(const Duration(milliseconds: 1100));
  await t.pumpAndSettle();
}

PartidaTrilha partida(WidgetTester t) =>
    t.state<TrilhaJogoScreenState>(find.byType(TrilhaJogoScreen)).partida;

PosicaoTrilha andando(
  List<int> pretas,
  List<int> brancas, {
  CorTrilha vez = CorTrilha.preto,
  int parado = 0,
}) => PosicaoTrilha.montada(
  pretas: pretas,
  brancas: brancas,
  vez: vez,
  parado: parado,
);

/// 13→12 fecha uma trilha e, tirando qualquer branca, vence a rodada.
PosicaoTrilha quase() => andando([0, 8, 13, 17], [5, 16, 21]);

Future<void> vencerRodada(WidgetTester t) async {
  await tocar(t, 13);
  await tocar(t, 12);
  await tocar(t, 5);
}

Widget jogo({
  AjustesTrilha ajustes = const AjustesTrilha(),
  PosicaoTrilha? inicial,
  CorTrilha comeca = CorTrilha.preto,
}) => TrilhaJogoScreen(
  ajustes: ajustes,
  semente: 5,
  retomar: inicial == null
      ? null
      : PartidaTrilha(meta: ajustes.meta, inicial: inicial, comeca: comeca),
);

/// Abre [tela] por cima de outra, para o "voltar" e a casinha terem aonde ir.
class _Inicio extends StatelessWidget {
  final Widget tela;
  const _Inicio(this.tela);
  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => tela)),
      child: const Text('abrir'),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('início', () {
    testWidgets('quatro logos na mesma linha em 360 px; Trilha tem 4 cartões', (
      t,
    ) async {
      final abertos = <String>[];
      await montar(
        t,
        HomeScreen(
          onJogar: () {},
          onMates: () {},
          onTatica: () {},
          onDefesa: () {},
          onTrJogar: () => abertos.add('jogar'),
          onTrTutorial: () => abertos.add('tutorial'),
          onTrAprender: () => abertos.add('aprender'),
          onTrRegras: () => abertos.add('regras'),
          onConfig: () {},
        ),
      );
      final nomes = ['Xadrez', 'Go', 'Equation HL', 'Trilha'];
      final centros = [for (final n in nomes) t.getCenter(find.text(n))];
      for (var i = 1; i < nomes.length; i++) {
        expect(centros[i].dx, greaterThan(centros[i - 1].dx));
        expect(centros[i].dy, closeTo(centros[0].dy, 2));
      }
      await t.tap(find.text('Trilha'));
      await t.pumpAndSettle();
      await foto(t, 'trilha_home');
      for (final n in ['Jogar', 'Tutorial', 'Aprender a Trilha', 'Regras']) {
        await t.tap(find.text(n));
        await t.pumpAndSettle();
      }
      expect(abertos, ['jogar', 'tutorial', 'aprender', 'regras']);
    });

    testWidgets('no Go o cartão é "Jogar", como nos outros', (t) async {
      await montar(
        t,
        HomeScreen(
          onJogar: () {},
          onMates: () {},
          onTatica: () {},
          onDefesa: () {},
          onConfig: () {},
        ),
      );
      await t.tap(find.text('Go'));
      await t.pumpAndSettle();
      expect(find.text('Jogar'), findsOneWidget);
      expect(find.text('Jogar livre'), findsNothing);
    });
  });

  group('entrada', () {
    testWidgets('já vem como na série, e o que se troca fica guardado', (
      t,
    ) async {
      await montar(t, const TrilhaJogarScreen());
      await foto(t, 'trilha_entrada');
      expect(find.text('Contra o rival · Iniciante · Pretas'), findsOneWidget);
      expect(find.text('90 segundos'), findsOneWidget);
      expect(find.text('Melhor de 3'), findsOneWidget);
      for (final (botao, opcao) in const [
        ('Nível', 'Avançado'),
        ('Jogar de', 'Brancas'),
        ('Relógio', 'Sem relógio'),
        ('Rodadas', 'Uma só'),
      ]) {
        await t.ensureVisible(find.text(botao));
        await t.tap(find.text(botao));
        await t.pumpAndSettle();
        await t.tap(find.text(opcao).last);
        await t.pumpAndSettle();
      }
      final a = await TrilhaPartidaService.ajustes();
      expect(
        (a.nivel, a.cor, a.relogio, a.meta),
        (3, CorTrilha.branco, false, 1),
      );
      await montar(t, const TrilhaJogarScreen());
      expect(find.text('Contra o rival · Avançado · Brancas'), findsOneWidget);
    });

    testWidgets('"Primeira vez?" leva ao Tutorial e some depois dele', (
      t,
    ) async {
      await montar(t, const TrilhaJogarScreen());
      await t.tap(find.text('Primeira vez?'));
      await t.pumpAndSettle();
      expect(find.byType(TrilhaGuiaScreen), findsOneWidget);
      await _percorrer(t, tutorialTrilha, tutorial: true);
      await t.tap(find.text('Jogar agora'));
      await t.pumpAndSettle();
      expect(find.text('O que vamos jogar?'), findsOneWidget);
      expect(find.text('Primeira vez?'), findsNothing);
    });

    testWidgets(
      'partida em andamento: retomar continua, nova pede confirmação',
      (t) async {
        await montar(t, const TrilhaJogarScreen());
        await t.ensureVisible(find.text('Nova partida'));
        await t.tap(find.text('Nova partida'));
        await t.pumpAndSettle();
        await jogar(t, 4);
        expect(partida(t).jogadas.length, 2);
        await t.pageBack();
        await t.pumpAndSettle();
        expect(
          find.textContaining('Iniciante · Pretas · Rodada 1 · 0 × 0'),
          findsOneWidget,
        );
        await t.tap(find.text('Retomar partida'));
        await t.pumpAndSettle();
        expect(partida(t).jogadas.length, 2);
        await t.pageBack();
        await t.pumpAndSettle();

        await t.ensureVisible(find.text('Nova partida'));
        await t.tap(find.text('Nova partida'));
        await t.pumpAndSettle();
        expect(find.text('Descartar a partida em andamento?'), findsOneWidget);
        await t.tap(find.text('Cancelar'));
        await t.pumpAndSettle();
        expect(await TrilhaPartidaService.carregar(), isNotNull);
      },
    );
  });

  group('partida', () {
    testWidgets('pôr, o rival responde, desfazer e refazer', (t) async {
      await montar(t, jogo());
      expect(find.text('Ponha uma peça'), findsOneWidget);
      await tocar(t, 4);
      expect(find.text('Rival pensando…'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1100));
      await t.pumpAndSettle();
      expect(partida(t).jogadas.length, 2);
      expect(find.textContaining('O rival pôs uma peça.'), findsOneWidget);

      final antes = partida(t).pos;
      await t.tap(find.text('Desfazer'));
      await t.pumpAndSettle();
      expect(partida(t).jogadas, isEmpty);
      await t.tap(find.text('Refazer'));
      await t.pumpAndSettle();
      expect(
        (partida(t).pos.pretas, partida(t).pos.brancas),
        (antes.pretas, antes.brancas),
      );
    });

    testWidgets('botão apagado não some: tocado, explica o que falta', (
      t,
    ) async {
      await montar(t, jogo());
      for (final (botao, frase) in const [
        ('Desfazer', 'Ainda não há jogada sua para desfazer.'),
        ('Refazer', 'Só dá para refazer depois de desfazer.'),
      ]) {
        await t.tap(find.text(botao));
        await t.pumpAndSettle();
        expect(find.textContaining(frase), findsOneWidget, reason: botao);
      }
      await montar(
        t,
        jogo(ajustes: const AjustesTrilha(contraRival: false, relogio: false)),
      );
      await t.tap(find.text('Dica'));
      await t.pumpAndSettle();
      expect(
        find.textContaining('A dica só existe contra o rival.'),
        findsOneWidget,
      );
    });

    testWidgets('toque errado explica e não joga', (t) async {
      await montar(t, jogo(inicial: andando([0, 1, 4, 9], [2, 3, 5, 16])));
      Future<void> diz(int p, String frase) async {
        await tocar(t, p);
        expect(find.textContaining(frase), findsOneWidget);
        expect(partida(t).jogadas, isEmpty);
      }

      await diz(6, 'Primeiro toque na peça sua que vai andar.');
      await diz(2, 'Essa peça é do outro jogador.');
      await diz(0, 'Essa peça está presa');
      await tocar(t, 4);
      expect(pontosDe(tabuleiro(t).destinos), [7]);
      await diz(10, 'Ela só anda para um ponto vizinho');
      await diz(3, 'Esse ponto já tem uma peça.');
    });

    testWidgets('fechar: escolhe qual tirar; a do cadeado não sai', (t) async {
      final p = PosicaoTrilha.montada(
        pretas: [3, 8, 10],
        brancas: [12, 13, 14, 22],
        maoPretas: 5,
        maoBrancas: 5,
      );
      await montar(t, jogo(inicial: p));
      await tocar(t, 18);
      expect(find.text('Trilha! Tire uma peça do rival'), findsOneWidget);
      expect(pontosDe(tabuleiro(t).tiraveis), [22]);
      await tocar(t, 13);
      expect(find.textContaining('Essa está numa trilha'), findsOneWidget);
      expect(partida(t).jogadas, isEmpty);
      // desistir de fechar também vale
      await t.tap(find.text('Desfazer'));
      await t.pumpAndSettle();
      expect(tabuleiro(t).pos.corEm(18), isNull);
      await tocar(t, 18);
      await tocar(t, 22);
      expect(partida(t).jogadas.single, (de: null, para: 18, tira: 22));
      await t.pump(const Duration(seconds: 2)); // o rival responde
      await t.pumpAndSettle();
    });

    testWidgets(
      'dica: acende a jogada, diz por quê e segue até a peça a tirar',
      (t) async {
        final p = PosicaoTrilha.montada(
          pretas: [8, 9, 12],
          brancas: [2, 18, 19],
          maoPretas: 6,
          maoBrancas: 6,
        );
        await montar(t, jogo(inicial: p));
        await t.tap(find.text('Dica'));
        await t.pumpAndSettle();
        expect(pontosDe(tabuleiro(t).dica), [17]);
        expect(
          find.textContaining('Fecha uma trilha e tira uma peça do rival.'),
          findsOneWidget,
        );
        await tocar(t, 17);
        expect(
          find.textContaining('Tire esta: ela ia fechar uma trilha.'),
          findsOneWidget,
        );
        expect([18, 19], contains(pontosDe(tabuleiro(t).dica).single));
        await foto(t, 'trilha_dica');
        await tocar(t, 18);
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
      },
    );

    testWidgets('o perigo não é avisado sozinho; quem mostra é a Dica', (
      t,
    ) async {
      final p = PosicaoTrilha.montada(
        pretas: [4, 9],
        brancas: [18, 19],
        maoPretas: 7,
        maoBrancas: 7,
      );
      await montar(t, jogo(inicial: p));
      expect(find.textContaining('Cuidado'), findsNothing);
      expect(tabuleiro(t).dica, 0);
      await t.tap(find.text('Dica'));
      await t.pumpAndSettle();
      expect(pontosDe(tabuleiro(t).dica), [20]);
    });

    testWidgets('o rival voa: o aviso diz por quê, e a recusa também', (
      t,
    ) async {
      // as três brancas estão cercadas: a única saída é voar
      await montar(t, jogo(inicial: andando([1, 9, 11, 14, 22], [0, 2, 21])));
      await tocar(t, 11);
      await jogar(t, 15);
      expect(voouTrilha(partida(t).jogadas.last), isTrue);
      expect(find.text('3 peças · pode voar'), findsOneWidget);
      final voou = find.textContaining('O rival voou: quem tem só 3 peças');
      expect(voou, findsOneWidget);
      expect(find.byIcon(Icons.flight), findsOneWidget);
      await foto(t, 'trilha_voo');

      // com cinco peças, imitar o rival não vale
      await tocar(t, 22);
      final pos = partida(t).pos;
      await tocar(t, pontosDe(pos.vazios & ~pos.destinos(22)).first);
      expect(
        find.textContaining('Só voa quem tem 3 peças. Você tem 5'),
        findsOneWidget,
      );

      // explicado uma vez, na jogada seguinte o aviso fala de outra coisa
      await jogar(t, pontosDe(pos.destinos(22)).first);
      expect(voou, findsNothing);
    });

    testWidgets('ficou com três peças: o aviso diz que agora você voa', (
      t,
    ) async {
      // 14→2 fecha para as brancas. O Avançado espera: três peças dão asas
      await montar(t, jogo(inicial: andando([5, 15, 17, 18], [0, 1, 14, 22])));
      await tocar(t, 15);
      await jogar(t, 11);
      expect(partida(t).jogadas.last.tira, isNotNull);
      expect(find.textContaining('Com 3, agora você voa'), findsOneWidget);
      expect(find.text('Toque na peça que vai voar'), findsOneWidget);
      expect(find.text('3 peças · pode voar'), findsOneWidget);
      await foto(t, 'trilha_voce_voa');
    });

    testWidgets('fim da rodada: placar, motivo e quem venceu escolhe', (
      t,
    ) async {
      await montar(t, jogo(inicial: quase()));
      await vencerRodada(t);
      await foto(t, 'trilha_fim');
      expect(find.text('Você venceu a rodada 1!'), findsOneWidget);
      expect(
        find.textContaining('O rival ficou com só duas peças.'),
        findsOneWidget,
      );
      expect(find.text('Você 1 × 0 Rival'), findsOneWidget);
      expect(find.byType(Confete), findsNothing, reason: 'festa é da partida');
      expect(await TrilhaPartidaService.conhece(), isTrue);

      await t.tap(find.text('O rival começa'));
      await t.pump(const Duration(milliseconds: 1100));
      await t.pumpAndSettle();
      expect(partida(t).rodada, 2);
      expect(partida(t).comeca, CorTrilha.branco);
      expect(partida(t).jogadas.length, 1, reason: 'o rival abriu');
      expect(find.text('Ponha uma peça'), findsOneWidget);
    });

    testWidgets('o rival vence a rodada e escolhe começar', (t) async {
      // vez das brancas (rival), que fecham e deixam as pretas com duas
      await montar(
        t,
        jogo(
          inicial: andando([5, 16, 21], [0, 8, 13, 17], vez: CorTrilha.branco),
          ajustes: const AjustesTrilha(nivel: 3),
        ),
      );
      await t.pump(const Duration(milliseconds: 1100));
      await t.pumpAndSettle();
      expect(find.text('O rival venceu a rodada 1'), findsOneWidget);
      expect(find.text('O rival venceu e escolheu começar.'), findsOneWidget);
      await t.tap(find.text('Próxima rodada'));
      await t.pump(const Duration(milliseconds: 1100));
      await t.pumpAndSettle();
      expect(partida(t).jogadas.length, 1);
    });

    testWidgets('fim da partida: festa, próximo nível e nada guardado', (
      t,
    ) async {
      await montar(
        t,
        jogo(inicial: quase(), ajustes: const AjustesTrilha(meta: 1)),
      );
      await vencerRodada(t);
      expect(find.text('Você venceu a partida!'), findsOneWidget);
      expect(find.byType(Confete), findsOneWidget);
      expect(await TrilhaPartidaService.carregar(), isNull);
      await t.tap(find.text('Tentar o Intermediário'));
      await t.pumpAndSettle();
      expect(find.text('Trilha · Intermediário'), findsOneWidget);
      expect(partida(t).jogadas, isEmpty);
      expect((await TrilhaPartidaService.ajustes()).nivel, 2);
    });

    testWidgets('empate: não conta, e começa quem não tinha começado', (
      t,
    ) async {
      await montar(
        t,
        jogo(
          inicial: andando([0, 8, 13], [5, 16, 21], parado: 19),
          ajustes: const AjustesTrilha(meta: 1, contraRival: false),
        ),
      );
      await tocar(t, 0);
      await tocar(t, 1);
      expect(find.text('Rodada 1 empatada'), findsOneWidget);
      expect(find.text('Empate'), findsOneWidget);
      expect(find.textContaining('Agora as brancas começam.'), findsOneWidget);
      await t.tap(find.text('Próxima rodada'));
      await t.pumpAndSettle();
      expect(find.text('Brancas: ponha uma peça'), findsOneWidget);
    });

    testWidgets('impasse: conta no meio do tabuleiro e avisa', (t) async {
      await montar(
        t,
        jogo(inicial: andando([0, 8, 13, 17], [5, 16, 21], parado: 8)),
      );
      expect(find.text('6'), findsOneWidget);
      expect(
        find.textContaining('Se ninguém tirar peça em 6 jogadas'),
        findsOneWidget,
      );
    });

    testWidgets('dois jogadores: sem rival, cada um na sua vez', (t) async {
      await montar(t, jogo(ajustes: const AjustesTrilha(contraRival: false)));
      expect(find.text('Pretas: ponha uma peça'), findsOneWidget);
      await tocar(t, 4);
      expect(find.text('Brancas: ponha uma peça'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      expect(partida(t).jogadas.length, 1);
      await t.tap(find.text('Desfazer'));
      await t.pumpAndSettle();
      expect(partida(t).jogadas, isEmpty);

      await montar(
        t,
        jogo(
          inicial: quase(),
          ajustes: const AjustesTrilha(contraRival: false),
        ),
      );
      await vencerRodada(t);
      expect(find.text('As pretas venceram a rodada 1!'), findsOneWidget);
      await t.tap(find.text('Brancas começam'));
      await t.pumpAndSettle();
      expect(find.text('Brancas: ponha uma peça'), findsOneWidget);
    });

    testWidgets('a casinha volta ao início; nova partida pede confirmação', (
      t,
    ) async {
      await montar(t, _Inicio(jogo()));
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      await jogar(t, 4);
      await t.tap(find.text('Nova'));
      await t.pumpAndSettle();
      expect(find.text('Começar outra partida?'), findsOneWidget);
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(partida(t).jogadas.length, 2);
      await t.tap(find.text('Nova'));
      await t.pumpAndSettle();
      await t.tap(find.text('Nova partida'));
      await t.pumpAndSettle();
      expect(partida(t).jogadas, isEmpty);
      await t.tap(find.byTooltip('Início'));
      await t.pumpAndSettle();
      expect(find.text('abrir'), findsOneWidget);
    });
  });

  group('relógio', () {
    Future<void> passar(WidgetTester t, int segundos) async {
      for (var i = 0; i < segundos; i++) {
        await t.pump(const Duration(seconds: 1));
      }
    }

    /// Segundos que a ficha mostra (montar a tela já gasta um ou outro).
    int restam(WidgetTester t) {
      final ficha = find.textContaining(RegExp(r'^\d:\d\d$'));
      final [m, s] = t.widget<Text>(ficha).data!.split(':');
      return int.parse(m) * 60 + int.parse(s);
    }

    testWidgets('90 s por jogada; no fim o app joga e avisa', (t) async {
      await montar(t, jogo());
      final inicio = restam(t);
      expect(inicio, inInclusiveRange(88, segundosPorJogada));
      await passar(t, 30);
      expect(restam(t), inicio - 30);
      await passar(t, inicio - 31);
      expect((restam(t), partida(t).jogadas.length), (1, 0));
      await passar(t, 1);
      expect(partida(t).jogadas.length, 1);
      expect(
        find.textContaining('O tempo acabou: o app jogou por você.'),
        findsOneWidget,
      );
      await t.pump(const Duration(milliseconds: 1100));
      await t.pumpAndSettle();
      // o aviso não some com a resposta do rival
      expect(partida(t).jogadas.length, 2);
      expect(find.textContaining('O tempo acabou'), findsOneWidget);
      expect(restam(t), greaterThan(85));
    });

    testWidgets('acaba na hora de tirar: o app tira por você', (t) async {
      await montar(
        t,
        jogo(
          inicial: PosicaoTrilha.montada(
            pretas: [0, 1],
            brancas: [10, 16],
            maoPretas: 7,
            maoBrancas: 7,
          ),
        ),
      );
      await tocar(t, 2);
      await passar(t, 91);
      expect(partida(t).jogadas.first.tira, isNotNull);
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
    });

    testWidgets('liga e desliga no meio da partida, sem mexer nela', (t) async {
      final ficha = find.byIcon(Icons.timer_outlined);
      await montar(t, jogo(ajustes: const AjustesTrilha(relogio: false)));
      await jogar(t, 4);
      expect(partida(t).jogadas.length, 2);
      expect(ficha, findsNothing);

      await t.tap(find.text('Relógio'));
      await t.pumpAndSettle();
      expect(find.textContaining('Relógio ligado: 90'), findsOneWidget);
      expect(restam(t), greaterThan(85));
      await passar(t, 20);
      expect(restam(t), lessThan(75));
      expect(partida(t).jogadas.length, 2);
      await foto(t, 'trilha_relogio');

      await t.tap(find.text('Relógio'));
      await t.pumpAndSettle();
      expect(find.textContaining('Relógio desligado'), findsOneWidget);
      expect(ficha, findsNothing);
      await passar(t, 200);
      expect(partida(t).jogadas.length, 2);

      // ligou de novo: 90 segundos inteiros, e a escolha fica guardada
      await t.tap(find.text('Relógio'));
      await t.pumpAndSettle();
      expect(restam(t), greaterThan(85));
      expect((await TrilhaPartidaService.ajustes()).relogio, isTrue);
      expect((await TrilhaPartidaService.carregar())!.ajustes.relogio, isTrue);
    });

    testWidgets('longe da tela o tempo não corre', (t) async {
      await montar(t, jogo());
      await passar(t, 5);
      final saiu = restam(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await passar(t, 200);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      expect(partida(t).jogadas, isEmpty);
      expect(restam(t), saiu);
    });

    testWidgets('sem relógio não há ficha nem fim de tempo', (t) async {
      await montar(t, jogo(ajustes: const AjustesTrilha(relogio: false)));
      expect(find.byIcon(Icons.timer_outlined), findsNothing);
      await passar(t, 200);
      expect(partida(t).jogadas, isEmpty);
    });
  });

  group('guia', () {
    testWidgets('tutorial do começo ao fim, só tocando no que está aceso', (
      t,
    ) async {
      await montar(
        t,
        TrilhaGuiaScreen(
          titulo: 'Tutorial',
          passos: tutorialTrilha,
          etapas: etapasTutorialTrilha,
        ),
      );
      await _percorrer(t, tutorialTrilha, tutorial: true);
      expect(find.text('Concluir'), findsOneWidget);
    });

    testWidgets('as 14 lições do começo ao fim, com a Dica', (t) async {
      await montar(
        t,
        const TrilhaLicoesScreen(),
        tamanho: const Size(400, 900),
      );
      await t.tap(find.text('1. O tabuleiro'));
      await t.pumpAndSettle();
      for (final (i, l) in licoesTrilha.indexed) {
        expect(find.text(l.titulo), findsWidgets);
        await _percorrer(t, l.passos, tutorial: false);
        final fim = i < licoesTrilha.length - 1 ? 'Próxima lição' : 'Concluir';
        await t.tap(find.text(fim));
        await t.pumpAndSettle();
      }
      expect(find.text('Qual lição?'), findsOneWidget);
      expect(find.textContaining('✓ Concluída'), findsNWidgets(14));
      expect((await TrilhaPartidaService.licoesFeitas()).length, 14);
    });

    testWidgets('sem fazer a jogada não avança; voltar refaz o passo', (
      t,
    ) async {
      final l = licoesTrilha.firstWhere((l) => l.id == 'fechar');
      await montar(t, TrilhaGuiaScreen(titulo: l.titulo, passos: l.passos));
      await t.tap(find.text('Próximo'));
      await t.pumpAndSettle();
      expect(find.text('Primeiro faça a jogada deste passo.'), findsOneWidget);
      await tocar(t, 4);
      expect(find.textContaining('não é a deste passo'), findsOneWidget);
      await tocar(t, 1);
      await t.tap(find.text('Próximo'));
      await t.pumpAndSettle();
      expect(find.text('Falta tirar uma peça branca.'), findsOneWidget);
      await tocar(t, 13);
      expect(find.text('Muito bem!'), findsOneWidget);
      await t.tap(find.text('Próximo'));
      await t.pumpAndSettle();
      expect(find.text('Em pé também vale'), findsOneWidget);
      await t.tap(find.byIcon(Icons.arrow_back));
      await t.pumpAndSettle();
      expect(find.text('Falta um'), findsOneWidget);
      expect(tabuleiro(t).pos.corEm(1), isNull);
    });

    testWidgets('tirar a peça que não ajuda explica por quê', (t) async {
      final l = licoesTrilha.firstWhere((l) => l.id == 'tapar');
      await montar(
        t,
        TrilhaGuiaScreen(titulo: l.titulo, passos: [l.passos.last]),
      );
      await tocar(t, 17);
      await tocar(t, 2);
      expect(find.textContaining('Assim o perigo continua'), findsOneWidget);
      await tocar(t, 19);
      expect(find.text('Muito bem!'), findsOneWidget);
    });
  });

  testWidgets('regras: o texto inteiro aparece', (t) async {
    await montar(
      t,
      const RegrasScreen(arquivo: 'assets/trilha_regras.md'),
      tamanho: const Size(360, 6000),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await t.pumpAndSettle();
    expect(find.text('Objetivo'), findsOneWidget);
    expect(find.text('Adaptações deste app'), findsOneWidget);
    expect(find.textContaining('Cada jogada tem 90 segundos.'), findsOneWidget);
  });

  // estourar a tela faz o teste falhar sozinho
  for (final (nome, tamanho, letra) in const [
    ('360×640', Size(360, 640), 1.0),
    ('360×680 com letra grande', Size(360, 680), 1.5),
    ('407×880', Size(407, 880), 1.0),
    ('tablet', Size(800, 1200), 1.0),
  ]) {
    testWidgets('cabe em $nome, nos três temas', (t) async {
      for (final tema in AppPalette.all) {
        Future<void> tela(Widget w) async {
          await montar(t, w, tamanho: tamanho, letra: letra, tema: tema);
        }

        await tela(const TrilhaJogarScreen());
        await tela(jogo());
        expect(t.getSize(_tabuleiro).width, greaterThan(letra > 1 ? 180 : 250));
        await tela(jogo(inicial: quase()));
        await vencerRodada(t);
        expect(t.getSize(_tabuleiro).width, greaterThan(130));
        await tela(
          jogo(
            inicial: quase(),
            ajustes: const AjustesTrilha(meta: 1, nivel: 2),
          ),
        );
        await vencerRodada(t);
        for (final passos in [tutorialTrilha, licoesTrilha[3].passos]) {
          await tela(
            TrilhaGuiaScreen(
              titulo: 'x',
              passos: passos,
              etapas: passos == tutorialTrilha ? etapasTutorialTrilha : null,
            ),
          );
          expect(
            t.getSize(_tabuleiro).width,
            greaterThan(letra > 1 ? 120 : 170),
          );
        }
      }
    });
  }
}

/// Faz todos os passos: no Tutorial, tocando no que está aceso; nas lições,
/// pedindo a Dica. Para no último, já cumprido.
Future<void> _percorrer(
  WidgetTester t,
  List<PassoTrilha> passos, {
  required bool tutorial,
}) async {
  for (final (i, s) in passos.indexed) {
    expect(find.text(s.titulo), findsWidgets, reason: 'passo ${i + 1}');
    await foto(
      t,
      'trilha_${tutorial ? 'tutorial' : passos.hashCode}_${'$i'.padLeft(2, '0')}',
    );
    for (var toques = 0; s.pede != null; toques++) {
      expect(toques, lessThan(4), reason: s.titulo);
      if (find.textContaining('Muito bem!').evaluate().isNotEmpty ||
          find.textContaining('Você venceu').evaluate().isNotEmpty) {
        break;
      }
      if (!tutorial) {
        await t.tap(find.text('Dica'));
        await t.pumpAndSettle();
      }
      final w = tabuleiro(t);
      // o que chama a atenção na tela naquela hora
      final aceso = w.dica != 0
          ? w.dica
          : w.tiraveis != 0 && w.foco == 0
          ? w.tiraveis
          : w.destinos != 0
          ? w.destinos
          : w.foco;
      await tocar(t, aceso == 0 ? 4 : pontosDe(aceso).first);
    }
    if (i < passos.length - 1) {
      await t.tap(find.text('Próximo'));
      await t.pumpAndSettle();
    }
  }
}
