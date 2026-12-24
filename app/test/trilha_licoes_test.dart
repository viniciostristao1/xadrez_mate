import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/data/trilha_passos.dart';
import 'package:xadrez_mate/engine/trilha.dart';

/// Tudo que pode acontecer num passo, para cada jeito de o aluno acertar.
List<PosicaoTrilha> _fazer(PassoTrilha s, PosicaoTrilha de, String onde) {
  var p = s.pos ?? de;
  if (s.rival.isNotEmpty) {
    expect(p.vez, CorTrilha.branco, reason: '$onde: o rival joga de brancas');
    final j = s.rival.where(p.permitida);
    expect(j, isNotEmpty, reason: '$onde: nenhuma jogada do rival é permitida');
    p = p.aplicar(j.first);
  }
  final pede = s.pede;
  if (pede == null) return [p];

  expect(p.vez, CorTrilha.preto, reason: '$onde: o aluno é das pretas');
  final js = pede.jogadas(p).toList();
  expect(js, isNotEmpty, reason: '$onde: nada do que se pede é permitido');
  for (final (de, para) in pede.servem) {
    expect(
      js.any((j) => j.de == de && j.para == para),
      isTrue,
      reason: '$onde: ($de, $para) não é permitida',
    );
  }
  final certas = [
    for (final j in js)
      if (pede.tirar.isEmpty || j.tira == null || pede.tirar.contains(j.tira))
        j,
  ];
  if (pede.tirar.isNotEmpty) {
    expect(
      {for (final j in certas) j.tira},
      pede.tirar.toSet(),
      reason: '$onde: peça a tirar que não pode sair',
    );
    expect(pede.outraPeca, isNotNull, reason: onde);
  }
  return [for (final j in certas) p.aplicar(j)];
}

void _percorrer(String nome, List<PassoTrilha> passos) {
  var chegadas = [PosicaoTrilha()];
  for (final (i, s) in passos.indexed) {
    final onde = '$nome, passo ${i + 1} (${s.titulo})';
    chegadas = [for (final de in chegadas) ..._fazer(s, de, onde)];
  }
}

PassoTrilha _passo(String id, String titulo) => licoesTrilha
    .firstWhere((l) => l.id == id)
    .passos
    .firstWhere((s) => s.titulo == titulo);

void main() {
  test('tutorial: todos os passos são possíveis no motor', () {
    _percorrer('tutorial', tutorialTrilha);
    // as etapas só avançam, e todas aparecem
    final etapas = [for (final s in tutorialTrilha) s.etapa];
    expect(etapas, [...etapas]..sort());
    expect(etapas.toSet(), {
      for (var i = 0; i < etapasTutorialTrilha.length; i++) i,
    });
  });

  test('são 14 lições, com nomes próprios', () {
    expect(licoesTrilha.length, 14);
    expect({for (final l in licoesTrilha) l.id}.length, 14);
  });

  for (final l in licoesTrilha) {
    test(
      'lição "${l.id}": todos os passos são possíveis no motor',
      () => _percorrer(l.id, l.passos),
    );
  }

  test('o texto diz a verdade sobre as posições', () {
    int ameacas(PassoTrilha s, CorTrilha c) => s.pos!.ameacas(c);

    // "falta um", "só um ponto fecha": um único ponto
    for (final (id, titulo) in const [
      ('fechar', 'Falta um'),
      ('fechar', 'Em pé também vale'),
      ('fechar', 'Cruzando os quadrados'),
      ('diagonal', 'Qual fecha de verdade?'),
    ]) {
      expect(
        contarBits(ameacas(_passo(id, titulo), CorTrilha.preto)),
        1,
        reason: titulo,
      );
    }
    // diagonal e vão do meio não são trilha
    for (final titulo in ['Na diagonal, não', 'Pelo vão, também não']) {
      final p = _passo('diagonal', titulo).pos!;
      expect(pontosDe(p.pretas).any(p.emTrilha), isFalse, reason: titulo);
    }
    expect(ameacas(_passo('tapar', 'Tape'), CorTrilha.branco), 1 << 20);
    // tirar uma das duas acaba com o perigo; tirar a outra, não
    final fecha = _passo('tapar', 'Fechar a sua vale mais').pos!;
    int perigo(int t) =>
        fecha.aplicar((de: null, para: 17, tira: t)).ameacas(CorTrilha.branco);
    expect([perigo(18), perigo(19)], [0, 0]);
    expect(perigo(2), isNot(0));

    // "todas protegidas": qualquer uma pode sair
    final todas = _passo('tirar', 'Todas protegidas?').pos!;
    expect(todas.tiraveis(CorTrilha.branco), todas.brancas);
    // pontos de quatro caminhos, e só eles
    expect({
      for (var p = 0; p < pontosTrilha; p++)
        if (contarBits(vizinhosTrilha[p]) == 4) p,
    }, _passo('lugares', 'Quatro caminhos').foco.toSet());
    expect(_passo('lugares', 'Amontoar prende').pos!.moviveis, 0);

    // o canto em L deixa duas, e é o único ponto que deixa
    for (final (titulo, canto) in [
      ('Ocupe o canto', 3),
      ('Agora sozinho', 20),
    ]) {
      final p =
          _passo('duas_chances', titulo).pos ??
          _passo('duas_chances', 'O canto em L').pos!;
      final bons = [
        for (final j in p.jogadas())
          if (contarBits(p.aplicar(j).ameacas(CorTrilha.preto)) >= 2) j.para,
      ];
      expect(bons, [canto], reason: titulo);
    }
  });

  test(
    'abrir a trilha: o rival não alcança; com a branca encostada, alcança',
    () {
      final p = _passo('abre_fecha', 'Trilha pronta').pos!;
      for (final (de, para) in _passo('abre_fecha', 'Abra').pede!.servem) {
        final d = p.aplicar((de: de, para: para, tira: null));
        expect(d.jogadas().any((j) => j.para == de), isFalse);
        expect(d.ameacas(CorTrilha.preto) & 1 << de!, isNot(0));
      }
      final q = _passo('abre_fecha', 'Antes de abrir, olhe').pos!;
      final d = q.aplicar((de: 10, para: 9, tira: null));
      expect(d.jogadas().any((j) => j.para == 10), isTrue);
    },
  );

  test('os fins de rodada ensinados acontecem mesmo', () {
    PosicaoTrilha depois(PassoTrilha s, PosicaoTrilha p) =>
        p.aplicar(s.pede!.jogadas(p).first);
    final duas = tutorialTrilha.firstWhere(
      (s) => s.titulo == 'Duas peças: acabou',
    );
    expect(depois(duas, duas.pos!).fim, (
      vencedora: CorTrilha.preto,
      motivo: MotivoFimTrilha.duasPecas,
    ));
    final presa = tutorialTrilha.firstWhere(
      (s) => s.titulo == 'Sem saída, também',
    );
    expect(depois(presa, presa.pos!).fim, (
      vencedora: CorTrilha.preto,
      motivo: MotivoFimTrilha.semSaida,
    ));
    final licao = _passo('prender', 'Tape a última saída');
    expect(depois(licao, _passo('prender', 'Outro jeito de vencer').pos!).fim, (
      vencedora: CorTrilha.preto,
      motivo: MotivoFimTrilha.semSaida,
    ));
  });

  test('frases curtas: cabem no balão', () {
    final todos = [
      ...tutorialTrilha,
      for (final l in licoesTrilha) ...l.passos,
    ];
    for (final s in todos) {
      expect(s.titulo.length, lessThanOrEqualTo(26), reason: s.titulo);
      expect(s.texto.length, lessThanOrEqualTo(85), reason: s.texto);
      expect(s.textoTirar.length, lessThanOrEqualTo(60), reason: s.textoTirar);
    }
  });
}
