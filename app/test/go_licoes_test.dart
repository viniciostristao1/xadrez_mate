import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/data/go_licoes.dart';
import 'package:xadrez_mate/engine/go.dart';

PontoGo p(int x, int y) => (x: x, y: y);

/// Percorre os passos de uma lição pelo motor, como o tutorial faz.
void main() {
  test('há 14 lições com ids únicos e pelo menos um passo cada', () {
    expect(licoesGo.length, 14);
    expect(licoesGo.map((l) => l.id).toSet().length, 14);
    for (final l in licoesGo) {
      expect(l.passos, isNotEmpty, reason: l.id);
    }
  });

  for (final licao in licoesGo) {
    test('lição "${licao.id}": cada passo é coerente com o motor', () {
      final g = licao.novaPartida();
      for (var i = 0; i < licao.passos.length; i++) {
        final passo = licao.passos[i];
        switch (passo.acao) {
          case AcaoGo.ver:
            break;
          case AcaoGo.jogar:
            final alvo = passo.alvo!;
            expect(g.podeJogar(alvo.x, alvo.y), isTrue,
                reason: '${licao.id} passo $i: alvo deve ser permitido');
            g.jogar(alvo.x, alvo.y);
            break;
          case AcaoGo.qualquerPermitido:
            final lista = g.jogadasPermitidas();
            expect(lista, isNotEmpty, reason: '${licao.id} passo $i');
            g.jogar(lista.first.x, lista.first.y);
            break;
          case AcaoGo.tentarProibido:
            final alvo = passo.alvo!;
            expect(g.motivoIlegal(alvo.x, alvo.y), isNotNull,
                reason: '${licao.id} passo $i: alvo deve ser PROIBIDO');
            break;
        }
      }
    });
  }

  test('lição de liberdades: 4 → 3 liberdades depois do lance', () {
    final l = licoesGo.firstWhere((l) => l.id == 'liberdades');
    final g = l.novaPartida();
    expect(g.libertades(2, 2).length, 4);
    g.jogar(2, 1);
    expect(g.libertades(2, 2).length, 3);
  });

  test('lição de captura: a branca some e a preta conta 1 prisioneiro', () {
    final l = licoesGo.firstWhere((l) => l.id == 'capturar');
    final g = l.novaPartida();
    expect(g.libertades(2, 2).length, 1);
    final lance = g.jogar(2, 3);
    expect(lance.capturadas, [p(2, 2)]);
    expect(g.corEm(2, 2), isNull);
    expect(g.capturadasPor(CorGo.preto), 1);
  });

  test('lição de suicídio: o centro é proibido e o motivo é suicídio', () {
    final l = licoesGo.firstWhere((l) => l.id == 'suicidio');
    final g = l.novaPartida();
    expect(g.motivoIlegal(2, 2), MotivoGo.suicidio);
  });

  test('lição de ko: depois da captura, a recaptura vira ko', () {
    final l = licoesGo.firstWhere((l) => l.id == 'ko');
    final g = l.novaPartida();
    g.jogar(2, 1);
    expect(g.vez, CorGo.branco);
    expect(g.motivoIlegal(1, 1), MotivoGo.ko);
  });

  test('lição de pontuação: pretas 10, brancas 16,5', () {
    final l = licoesGo.firstWhere((l) => l.id == 'pontuacao');
    final placar = l.novaPartida().pontuacao();
    expect(placar.pretas, 10);
    expect(placar.brancas, 16.5);
    expect(placar.vencedora, CorGo.branco);
    expect(l.mostrarTerritorio, isTrue);
  });

  test('lição "fugir": a pedra está em atari (1 liberdade) e some para 3 depois do lance', () {
    final g = licoesGo.firstWhere((l) => l.id == 'fugir').novaPartida();
    expect(g.libertades(2, 2).length, 1);
    g.jogar(2, 3);
    expect(g.libertades(2, 2).length, 3);
  });

  test('lição "ligar": a casa do meio liga as duas pretas num grupo só', () {
    final g = licoesGo.firstWhere((l) => l.id == 'ligar').novaPartida();
    expect(g.corEm(1, 2), CorGo.preto);
    expect(g.corEm(3, 2), CorGo.preto);
    g.jogar(2, 2);
    expect(g.libertades(1, 2).length, g.libertades(3, 2).length);
    expect(g.libertades(2, 2).length, 6);
  });

  test('lição "ataque_duplo": (2,1) deixa cada branca com uma liberdade', () {
    final g = licoesGo.firstWhere((l) => l.id == 'ataque_duplo').novaPartida();
    expect(g.libertades(1, 1).length, 2);
    expect(g.libertades(3, 1).length, 2);
    g.jogar(2, 1);
    expect(g.libertades(1, 1).length, 1);
    expect(g.libertades(3, 1).length, 1);
  });
}
