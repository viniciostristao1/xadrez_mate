import 'dart:math' as math;

import 'go.dart';

/// Rival simples para o Go (iniciante de verdade, feito para o aluno ganhar
/// às vezes). Regras de escolha, nesta ordem:
///   1. captura quando pode (quase sempre);
///   2. nunca enche o próprio olho (isso mataria o próprio grupo);
///   3. joga perto das pedras, para formar grupos;
///   4. passa quando não há lance útil, ou quando o humano passou e ele já
///      está ganhando.
class GoIA {
  final math.Random _rnd;

  GoIA({int? semente}) : _rnd = math.Random(semente);

  /// Próximo lance do rival (quem joga em [p].vez). Devolve null para passar.
  PontoGo? escolher(GoPartida p) {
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
