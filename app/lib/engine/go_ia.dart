import 'dart:math' as math;

import 'go.dart';

/// Rival do Go, em três níveis:
///   1 — Iniciante: captura quando pode (quase sempre) e joga perto das
///       pedras. Não tem plano: é para o aluno ganhar às vezes.
///   2 — Intermediário: escolhe o lance que mais aumenta a sua vantagem na
///       contagem (um lance à frente), mas às vezes pega o 2º ou 3º melhor.
///   3 — Avançado: sempre o lance que mais aumenta a vantagem na contagem.
///
/// Em todos: nunca enche o próprio olho (no nível 1, ele não joga ali; nos
/// outros, a contagem já penaliza isso), e passa quando o humano passou e ele
/// já está ganhando. Não é um motor forte: é um adversário de treino.
class GoIA {
  final math.Random _rnd;

  /// 1 = Iniciante, 2 = Intermediário, 3 = Avançado.
  final int nivel;

  GoIA({int? semente, this.nivel = 1}) : _rnd = math.Random(semente);

  /// Próximo lance do rival (quem joga em [p].vez). Devolve null para passar.
  PontoGo? escolher(GoPartida p) =>
      nivel <= 1 ? _escolherIniciante(p) : _escolherPelaContagem(p);

  PontoGo? _escolherIniciante(GoPartida p) {
    final cor = p.vez;
    final capturas = <PontoGo>[];
    final normais = <PontoGo>[];
    for (final q in p.jogadasPermitidas()) {
      if (p.capturaria(q.x, q.y)) {
        capturas.add(q);
      } else if (!p.olhoDe(q.x, q.y, cor)) {
        normais.add(q);
      }
    }

    if (p.ultimoFoiPasse && p.pontuacao().vencedora == cor) return null;
    if (capturas.isNotEmpty && _rnd.nextDouble() < 0.85) {
      return capturas[_rnd.nextInt(capturas.length)];
    }
    if (normais.isEmpty) return null;

    final perto = normais.where((q) => _temPedraPerto(p, q)).toList();
    final escolhas =
        perto.isNotEmpty && _rnd.nextDouble() < 0.8 ? perto : normais;
    return escolhas[_rnd.nextInt(escolhas.length)];
  }

  PontoGo? _escolherPelaContagem(GoPartida p) {
    final cor = p.vez;
    if (p.ultimoFoiPasse && p.pontuacao().vencedora == cor) return null;

    final candidatos = p
        .jogadasPermitidas()
        .where((q) => !p.olhoDe(q.x, q.y, cor))
        .toList();
    if (candidatos.isEmpty) return null;
    candidatos.shuffle(_rnd); // empates saem em ordem variada

    // Nota = vantagem do rival na contagem depois do lance. Simula e desfaz.
    final notas = <({PontoGo ponto, double nota})>[];
    for (final q in candidatos) {
      p.jogar(q.x, q.y);
      final s = p.pontuacao();
      final meus = cor == CorGo.preto ? s.pretas.toDouble() : s.brancas;
      final dele = cor == CorGo.preto ? s.brancas : s.pretas.toDouble();
      notas.add((ponto: q, nota: meus - dele));
      p.desfazer();
    }
    notas.sort((a, b) => b.nota.compareTo(a.nota));

    if (nivel == 2 && notas.length > 1 && _rnd.nextDouble() < 0.3) {
      final topo = notas.take(3).toList();
      return topo[_rnd.nextInt(topo.length)].ponto;
    }
    return notas.first.ponto;
  }

  /// Há pedra a até 2 casas do ponto (para jogar junto do que já existe).
  bool _temPedraPerto(GoPartida p, PontoGo q) {
    for (var dy = -2; dy <= 2; dy++) {
      for (var dx = -2; dx <= 2; dx++) {
        final x = q.x + dx;
        final y = q.y + dy;
        if (p.dentro(x, y) && p.corEm(x, y) != null) return true;
      }
    }
    return false;
  }
}
