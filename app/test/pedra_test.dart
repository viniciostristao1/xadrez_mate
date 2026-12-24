import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/data/go_licoes.dart';
import 'package:xadrez_mate/screens/go_jogo_screen.dart';
import 'package:xadrez_mate/screens/go_tutorial_screen.dart';
import 'package:xadrez_mate/widgets/go_tabuleiro.dart';
import 'package:xadrez_mate/widgets/pedra.dart';
import 'package:xadrez_mate/widgets/trilha_tabuleiro.dart';

import 'apoio_telas.dart';

/// Pedido do dono (24/12/2026): pedra e botão sempre do tamanho do 13×13. Antes
/// disso o pedido foi lido errado duas vezes (v0.29.1 encolheu o tabuleiro,
/// v0.29.2 e v0.29.3 encolheram os botões de baixo).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('uma medida só: 5×5, 9×9 e 13×13 iguais; no 19×19 o que couber', () {
    const lado = 375.0;
    for (final n in [5, 9, 13]) {
      expect(casaDaPedra(lado, n), casaPadrao(lado), reason: '$n');
    }
    expect(casaDaPedra(lado, 19), lado / 19);
    // na Trilha também, e sobra espaço entre as peças vizinhas
    expect(2 * raioPedra(lado), lessThan(GeoTrilha(lado).passo));
  });

  testWidgets(
    'o tabuleiro ocupa a largura toda e os botões têm a mesma altura',
    (t) async {
      final alturas = <double>{};
      for (final tela in [
        for (final n in [9, 13, 19]) GoJogoScreen(tamanho: n),
        GoTutorialScreen(licao: licoesGo[1], onConcluida: () {}),
      ]) {
        await montar(t, tela, tamanho: const Size(407, 880));
        expect(t.getSize(find.byType(GoTabuleiro)).width, 407 - 32);
        for (final e in find.bySubtype<ButtonStyleButton>().evaluate()) {
          alturas.add((e.renderObject! as RenderBox).size.height);
        }
      }
      expect(alturas, {48.0});
    },
  );

  testWidgets('lição do Go: os botões cabem numa linha em 360 px', (t) async {
    await montar(t, GoTutorialScreen(licao: licoesGo[1], onConcluida: () {}));
    final centros = {
      for (final e in find.bySubtype<ButtonStyleButton>().evaluate())
        t.getCenter(find.byWidget(e.widget)).dy,
    };
    expect(centros.length, 1);
    // só de ler: a Dica continua no lugar, e o toque explica
    await t.tap(find.text('Dica'));
    await t.pumpAndSettle();
    expect(find.text('Este passo é só de ler.'), findsOneWidget);
  });
}
