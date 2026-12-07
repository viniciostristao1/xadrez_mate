import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/data/go_licoes.dart';
import 'package:xadrez_mate/engine/go.dart';
import 'package:xadrez_mate/engine/go_ia.dart';

void main() {
  test('nível 3 captura quando há uma pedra branca em atari', () {
    // lição "capturar": a branca em (2,2) tem uma liberdade, em (2,3)
    final g = licoesGo.firstWhere((l) => l.id == 'capturar').novaPartida();
    final ponto = GoIA(semente: 1, nivel: 3).escolher(g);
    expect(ponto, (x: 2, y: 3));
  });

  test('todos os níveis devolvem só lances permitidos, em partidas inteiras', () {
    for (final nivel in [1, 2, 3]) {
      for (final semente in [1, 2, 3]) {
        final g = GoPartida(tamanho: 9);
        final pretas = GoIA(semente: semente, nivel: nivel);
        final brancas = GoIA(semente: semente + 50, nivel: nivel);
        var jogadas = 0;
        while (!g.encerrada && jogadas < 120) {
          final ia = g.vez == CorGo.preto ? pretas : brancas;
          final ponto = ia.escolher(g);
          if (ponto == null) {
            g.passar();
          } else {
            expect(g.podeJogar(ponto.x, ponto.y), isTrue,
                reason: 'nível $nivel, semente $semente, lance $jogadas');
            g.jogar(ponto.x, ponto.y);
          }
          jogadas++;
        }
        // a partida termina (dois passes) ou chega ao limite sem erro
        expect(jogadas, lessThanOrEqualTo(120));
      }
    }
  });
}
