import 'trilha.dart';
import 'trilha_ia.dart';

/// Uma boa jogada e o motivo, em uma frase para quem está aprendendo.
typedef DicaTrilha = ({JogadaTrilha jogada, String motivo});

/// A jogada que o nível Avançado faria. Se a trilha já foi fechada e só falta
/// tirar a peça, passe [de] e [para]: a dica fica sendo qual tirar.
DicaTrilha dicaTrilha(PosicaoTrilha p, {(int?, int)? fechou, int? semente}) {
  final ia = TrilhaIA(semente: semente);
  if (fechou == null) {
    final j = ia.melhor(p);
    return (jogada: j, motivo: motivoDaJogada(p, j));
  }
  final (de, para) = fechou;
  final j = ia.melhor(
    p,
    entre: [
      for (final j in p.jogadas())
        if (j.de == de && j.para == para) j,
    ],
  );
  return (jogada: j, motivo: motivoDaTirada(p, j));
}

String motivoDaJogada(PosicaoTrilha p, JogadaTrilha j) {
  final eu = p.vez, ele = eu.oposta, d = p.aplicar(j);
  if (d.fim?.vencedora == eu) return 'Com esta você vence a rodada.';
  if (j.tira != null) return 'Fecha uma trilha e tira uma peça do rival.';

  final quase = contarBits(d.ameacas(eu));
  if (p.ameacas(ele) & 1 << j.para != 0) {
    return quase > 0
        ? 'Tapa a trilha do rival e deixa uma sua quase pronta.'
        : 'Tapa o ponto onde o rival ia fechar uma trilha.';
  }
  if (quase >= 2) {
    return 'Deixa duas trilhas quase prontas: o rival só tapa uma.';
  }
  if (j.de != null && p.emTrilha(j.de!) && quase > 0) {
    return 'Abre a trilha para fechar de novo na próxima.';
  }
  if (quase > contarBits(p.ameacas(eu))) {
    return 'Deixa uma trilha a um passo de fechar.';
  }
  if (_saidas(p, ele) - _saidas(d, ele) >= 2) {
    return 'Aperta o rival: as peças dele ficam com menos saída.';
  }
  if (j.de == null) {
    final n = contarBits(vizinhosTrilha[j.para]);
    return 'Bom lugar: dali saem $n caminhos.';
  }
  return _saidas(d, eu) > _saidas(p, eu)
      ? 'Dá mais saída às suas peças.'
      : 'É a jogada mais segura agora.';
}

String motivoDaTirada(PosicaoTrilha p, JogadaTrilha j) {
  final ele = p.vez.oposta, d = p.aplicar(j);
  if (d.fim?.vencedora == p.vez) return 'Sem ela o rival perde a rodada.';
  final antes = contarBits(p.semTirar(j.de, j.para).ameacas(ele));
  return contarBits(d.ameacas(ele)) < antes
      ? 'Tire esta: ela ia fechar uma trilha.'
      : 'Tire esta: é a que mais ajuda o rival.';
}

int _saidas(PosicaoTrilha p, CorTrilha c) => pontosDe(
  p.bits(c),
).fold(0, (n, q) => n + contarBits(vizinhosTrilha[q] & p.vazios));
