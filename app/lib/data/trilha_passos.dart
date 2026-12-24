import 'package:flutter/material.dart' show IconData, Icons;

import '../engine/trilha.dart';

// O Tutorial e as lições da Trilha: uma lista de passos, cada um com uma frase
// e, às vezes, uma jogada para o aluno fazer no tabuleiro. O aluno é sempre das
// pretas. `trilha_licoes_test.dart` refaz todos os passos no motor.

/// O que o aluno tem de fazer num passo.
class PedidoTrilha {
  /// Jogadas que servem, como (de, para); vazio = qualquer uma permitida.
  final List<(int?, int)> servem;

  /// Serve qualquer jogada que feche uma trilha.
  final bool fechar;

  /// Peças que servem para tirar; vazio = qualquer uma permitida.
  final List<int> tirar;

  /// O que dizer quando ele tira outra.
  final String? outraPeca;

  const PedidoTrilha(this.servem, {this.tirar = const [], this.outraPeca})
    : fechar = false;

  const PedidoTrilha.fechar({this.tirar = const [], this.outraPeca})
    : servem = const [],
      fechar = true;

  bool serve(PosicaoTrilha p, int? de, int para) => fechar
      ? p.fecha(de, para)
      : servem.isEmpty || servem.contains((de, para));

  /// As jogadas permitidas em [p] que servem (sem olhar qual peça sai).
  Iterable<JogadaTrilha> jogadas(PosicaoTrilha p) =>
      p.jogadas().where((j) => serve(p, j.de, j.para));
}

class PassoTrilha {
  final String titulo, texto;

  /// Etapa da barra do alto (só no Tutorial).
  final int etapa;

  /// Posição do passo; nula = continua de onde o anterior parou.
  final PosicaoTrilha? pos;

  /// O rival joga sozinho ao abrir o passo: vale a primeira que for permitida.
  final List<JogadaTrilha> rival;

  final PedidoTrilha? pede;

  /// Frase para quando a trilha fecha e falta tirar a peça.
  final String textoTirar;

  /// Pontos acesos; vazio = tudo aceso.
  final List<int> foco;

  final (int, int)? risco;

  /// Texto ou ícone no vão do meio.
  final Object? centro;

  const PassoTrilha(
    this.titulo,
    this.texto, {
    this.etapa = 0,
    this.pos,
    this.rival = const [],
    this.pede,
    this.textoTirar = 'Fechou! Toque numa peça branca para tirar.',
    this.foco = const [],
    this.risco,
    this.centro,
  });
}

class LicaoTrilha {
  final String id, titulo, resumo;
  final IconData icone;
  final List<PassoTrilha> passos;
  const LicaoTrilha(this.id, this.icone, this.titulo, this.resumo, this.passos);
}

/// Ainda pondo peças, na vez das pretas. As mãos saem de quem pôs mais.
PosicaoTrilha _pondo(List<int> pretas, List<int> brancas) {
  final postas = pretas.length > brancas.length
      ? pretas.length
      : brancas.length;
  return PosicaoTrilha.montada(
    pretas: pretas,
    brancas: brancas,
    maoPretas: pecasPorJogador - postas,
    maoBrancas: pecasPorJogador - postas,
  );
}

/// Todas as peças já postas, na vez das pretas.
PosicaoTrilha _andando(List<int> pretas, List<int> brancas) =>
    PosicaoTrilha.montada(pretas: pretas, brancas: brancas);

JogadaTrilha _poe(int para) => (de: null, para: para, tira: null);
JogadaTrilha _move(int de, int para) => (de: de, para: para, tira: null);

const etapasTutorialTrilha = [
  'Tabuleiro',
  'Pôr',
  'Trilha',
  'Mover',
  'Voar',
  'Fim',
];

final tutorialTrilha = <PassoTrilha>[
  PassoTrilha(
    'O objetivo',
    'Ponha três peças suas em linha e tire uma peça do rival.',
    pos: _pondo([3, 4, 5], [10, 16, 14]),
    foco: const [3, 4, 5],
  ),
  PassoTrilha(
    'O tabuleiro',
    'São 24 pontos. As peças ficam nos pontos e andam pelas linhas.',
    pos: PosicaoTrilha(),
  ),
  PassoTrilha(
    'O que é uma trilha',
    'Três pontos seguidos na mesma linha, deitada ou em pé.',
    pos: _pondo([1, 4, 7], [18, 19, 20]),
    foco: const [1, 4, 7, 18, 19, 20],
  ),
  PassoTrilha(
    'Parece, mas não é',
    'Na diagonal não vale: não há linha ligando os cantos.',
    pos: _pondo([0, 3, 6], []),
    risco: const (0, 6),
  ),
  PassoTrilha(
    'As peças',
    'São nove para cada um. Você fica com as pretas e começa.',
    pos: PosicaoTrilha(),
  ),
  const PassoTrilha(
    'Ponha a primeira',
    'Toque no ponto aceso. Ele é bom: dali saem quatro caminhos.',
    etapa: 1,
    pede: PedidoTrilha([(null, 4)]),
  ),
  PassoTrilha(
    'A vez do rival',
    'É uma peça de cada vez, até os dois porem as nove.',
    etapa: 1,
    rival: [_poe(16)],
  ),
  const PassoTrilha(
    'Espalhe as peças',
    'Ponha a segunda em outro ponto de quatro caminhos.',
    etapa: 1,
    pede: PedidoTrilha([(null, 10)]),
  ),
  PassoTrilha(
    'Perigo!',
    'O rival tem duas em linha: falta um ponto para ele fechar.',
    etapa: 1,
    rival: [_poe(17)],
    foco: const [15, 16, 17],
  ),
  const PassoTrilha(
    'Tape o ponto',
    'Ponha a sua ali antes dele.',
    etapa: 1,
    pede: PedidoTrilha([(null, 15)]),
  ),
  PassoTrilha(
    'Duas chances de uma vez',
    'Ponha no canto: ficam duas linhas a um ponto de fechar.',
    etapa: 1,
    rival: [_poe(14)],
    pede: const PedidoTrilha([(null, 3)]),
  ),
  PassoTrilha(
    'Ele só tapa uma',
    'O rival ocupou um lado, e o outro ficou livre.',
    etapa: 2,
    rival: [_poe(5)],
    foco: const [3, 10, 18],
  ),
  const PassoTrilha(
    'Feche a trilha',
    'Toque no ponto que falta.',
    etapa: 2,
    pede: PedidoTrilha([(null, 18)]),
    textoTirar: 'Três em linha! Toque numa peça do rival para tirar.',
  ),
  PassoTrilha(
    'Peça protegida',
    'Peça que está numa trilha não sai. Feche a sua e veja.',
    etapa: 2,
    pos: PosicaoTrilha.montada(
      pretas: [3, 8, 10],
      brancas: [12, 13, 14, 22],
      maoPretas: 5,
      maoBrancas: 5,
    ),
    pede: const PedidoTrilha([(null, 18)]),
    textoTirar: 'As três em linha têm cadeado. Só a solta pode sair.',
  ),
  PassoTrilha(
    'Acabaram as nove',
    'Agora ninguém põe mais: cada um move uma peça por vez.',
    etapa: 3,
    pos: _andando([3, 18, 9, 4, 22], [5, 13, 16, 17, 23, 7]),
  ),
  const PassoTrilha(
    'Um passo por vez',
    'Toque na peça acesa e depois no ponto vizinho.',
    etapa: 3,
    pede: PedidoTrilha([(9, 10)], tirar: [17], outraPeca: 'Tire a acesa.'),
    textoTirar: 'Fechou andando! Tire a peça acesa.',
  ),
  PassoTrilha(
    'Saia da trilha…',
    'Para tirar outra, abra a trilha: leve a peça para o lado.',
    etapa: 3,
    rival: [_move(23, 14)],
    pede: const PedidoTrilha([(10, 9)]),
  ),
  PassoTrilha(
    '…e feche de novo',
    'O rival não alcançou o ponto. Volte e tire mais uma.',
    etapa: 3,
    rival: [_move(7, 6)],
    pede: const PedidoTrilha([(9, 10)]),
  ),
  PassoTrilha(
    'Só três peças',
    'Quem fica com três voa: vai para qualquer ponto vazio.',
    etapa: 4,
    pos: _andando([0, 1, 20], [4, 6, 12, 19, 21]),
    pede: const PedidoTrilha([(20, 2)]),
  ),
  PassoTrilha(
    'Dez jogadas',
    'Com alguém em três, dez jogadas sem tirar nada: perde quem tem menos.',
    etapa: 4,
    pos: _andando([0, 1, 2], [4, 6, 12, 21]),
    centro: '10',
  ),
  PassoTrilha(
    'Duas peças: acabou',
    'Feche e tire: com só duas peças, o rival perde a rodada.',
    etapa: 5,
    pos: _andando([0, 8, 13, 17], [5, 16, 21]),
    pede: const PedidoTrilha([(13, 12)]),
  ),
  PassoTrilha(
    'Sem saída, também',
    'Rival que não consegue mover perde. Tape a última saída.',
    etapa: 5,
    pos: _andando([2, 3, 5, 8, 10, 21], [0, 1, 4, 9]),
    pede: const PedidoTrilha([(8, 7)]),
  ),
  PassoTrilha(
    'Três rodadas',
    'Ganha a partida quem vencer duas. Quem vence uma escolhe quem começa a '
        'próxima.',
    etapa: 5,
    pos: PosicaoTrilha(),
    centro: '2 × 1',
  ),
  PassoTrilha(
    'O relógio',
    'Cada jogada tem 90 segundos, como na série. Dá para desligar.',
    etapa: 5,
    pos: PosicaoTrilha(),
    centro: '1:30',
  ),
  PassoTrilha(
    'Pronto!',
    'Comece no Iniciante. A lâmpada sugere a jogada e diz por quê.',
    etapa: 5,
    pos: PosicaoTrilha(),
    centro: Icons.lightbulb,
  ),
];

final licoesTrilha = <LicaoTrilha>[
  LicaoTrilha(
    'tabuleiro',
    Icons.filter_center_focus,
    'O tabuleiro',
    'Pontos, linhas e vizinhos',
    [
      PassoTrilha(
        'Três quadrados',
        'Um dentro do outro, ligados pelo meio dos lados.',
        pos: PosicaoTrilha(),
        foco: const [1, 4, 7, 9, 10, 11, 12, 13, 14, 16, 19, 22],
      ),
      PassoTrilha(
        'Ponha uma peça',
        'Toque em qualquer ponto vazio.',
        pos: PosicaoTrilha(),
        pede: const PedidoTrilha([]),
      ),
      PassoTrilha(
        'Vizinhos',
        'São os pontos ligados por uma linha, sem nada no meio. Este tem '
            'quatro.',
        pos: _pondo([4], []),
        foco: const [1, 3, 4, 5, 7],
      ),
      PassoTrilha(
        'No canto, só dois',
        'Quanto menos vizinhos, mais fácil a peça ficar presa.',
        pos: _pondo([0], []),
        foco: const [0, 1, 9],
      ),
    ],
  ),
  LicaoTrilha(
    'fechar',
    Icons.linear_scale,
    'Fechar uma trilha',
    'Três peças suas em linha',
    [
      PassoTrilha(
        'Falta um',
        'Você tem duas em linha. Ponha a terceira.',
        pos: _pondo([0, 2, 10], [5, 13, 16]),
        pede: const PedidoTrilha.fechar(),
      ),
      PassoTrilha(
        'Em pé também vale',
        'Procure a linha em pé que está quase.',
        pos: _pondo([5, 8, 20], [0, 10, 16]),
        pede: const PedidoTrilha.fechar(),
      ),
      PassoTrilha(
        'Cruzando os quadrados',
        'A linha também passa de um quadrado para o outro.',
        pos: _pondo([3, 16, 22], [4, 9, 13]),
        pede: const PedidoTrilha.fechar(),
      ),
    ],
  ),
  LicaoTrilha(
    'diagonal',
    Icons.block,
    'Parece, mas não é',
    'Diagonal e vão do meio não valem',
    [
      PassoTrilha(
        'Na diagonal, não',
        'Os cantos ficam na mesma reta, mas não há linha entre eles.',
        pos: _pondo([0, 3, 6], []),
        risco: const (0, 6),
      ),
      PassoTrilha(
        'Pelo vão, também não',
        'No meio do tabuleiro não passa linha nenhuma.',
        pos: _pondo([10, 11, 12], []),
        risco: const (11, 12),
      ),
      PassoTrilha(
        'Qual fecha de verdade?',
        'Só um ponto vazio fecha uma trilha sua. Toque nele.',
        pos: _pondo([3, 6, 10], [4, 11, 15]),
        pede: const PedidoTrilha.fechar(),
      ),
    ],
  ),
  LicaoTrilha(
    'tapar',
    Icons.front_hand_outlined,
    'Tapar a do rival',
    'Duas em linha pedem resposta',
    [
      PassoTrilha(
        'Sinal de perigo',
        'Duas brancas em linha e o terceiro ponto vazio: na próxima ele fecha.',
        pos: _pondo([4, 9], [18, 19]),
        foco: const [18, 19, 20],
      ),
      PassoTrilha(
        'Tape',
        'Onde a branca fecharia? Ponha a sua ali.',
        pos: _pondo([4, 9], [18, 19]),
        pede: const PedidoTrilha([(null, 20)]),
      ),
      PassoTrilha(
        'Fechar a sua vale mais',
        'Você também tem duas em linha. Feche e tire uma das que ameaçam.',
        pos: _pondo([8, 9, 12], [2, 18, 19]),
        pede: const PedidoTrilha(
          [(null, 17)],
          tirar: [18, 19],
          outraPeca: 'Assim o perigo continua. Tire uma das duas em linha.',
        ),
      ),
    ],
  ),
  LicaoTrilha(
    'tirar',
    Icons.person_remove_outlined,
    'Que peça tirar',
    'Nem toda peça pode sair',
    [
      PassoTrilha(
        'Com cadeado, não sai',
        'Peça que está numa trilha fica protegida.',
        pos: PosicaoTrilha.montada(
          pretas: [3, 4, 13],
          brancas: [10, 21, 22, 23],
          maoPretas: 5,
          maoBrancas: 5,
        ),
        foco: const [21, 22, 23],
      ),
      const PassoTrilha(
        'Tire a que dá',
        'Feche a sua trilha. Só uma branca pode sair.',
        pede: PedidoTrilha.fechar(),
      ),
      PassoTrilha(
        'Todas protegidas?',
        'Se todas estiverem em trilhas, aí pode tirar qualquer uma.',
        pos: _pondo([0, 9], [12, 13, 14]),
        foco: const [12, 13, 14],
      ),
      PassoTrilha(
        'Qual atrapalha mais?',
        'Feche e tire uma branca que está para fechar outra trilha.',
        pos: _pondo([11, 18, 20], [0, 1, 16]),
        pede: const PedidoTrilha(
          [(null, 19)],
          tirar: [0, 1],
          outraPeca: 'Essa não ameaçava nada. Tire uma das duas em linha.',
        ),
      ),
    ],
  ),
  LicaoTrilha(
    'lugares',
    Icons.hub_outlined,
    'Os melhores pontos',
    'Mais caminhos, menos risco de prender',
    [
      PassoTrilha(
        'Quatro caminhos',
        'Destes pontos a peça sai para quatro lados. É difícil ficar presa.',
        pos: PosicaoTrilha(),
        foco: const [4, 10, 13, 19],
      ),
      PassoTrilha(
        'Escolha um',
        'O rival já pegou um. Fique com outro ponto de quatro caminhos.',
        pos: _pondo([0], [10]),
        pede: const PedidoTrilha([(null, 4), (null, 13), (null, 19)]),
      ),
      PassoTrilha(
        'Amontoar prende',
        'Juntas no canto, estas pretas não têm para onde ir.',
        pos: _andando([0, 1, 4, 9], [2, 3, 5, 7, 10, 21]),
        foco: const [0, 1, 4, 9],
      ),
    ],
  ),
  LicaoTrilha(
    'duas_chances',
    Icons.call_split,
    'Duas chances de uma vez',
    'O rival só consegue tapar uma',
    [
      PassoTrilha(
        'O canto em L',
        'Duas peças no meio de lados vizinhos: o canto entre elas junta as '
            'duas linhas.',
        pos: _pondo([4, 10], [14, 16]),
        foco: const [3, 4, 10],
      ),
      const PassoTrilha(
        'Ocupe o canto',
        'Onde uma só peça deixa duas trilhas quase prontas?',
        pede: PedidoTrilha([(null, 3)]),
      ),
      PassoTrilha(
        'Feche a que sobrou',
        'O rival tapou uma. Feche a outra.',
        rival: [_poe(5)],
        pede: const PedidoTrilha.fechar(),
      ),
      PassoTrilha(
        'Agora sozinho',
        'Ache o canto que faz o mesmo com estas duas.',
        pos: _pondo([13, 19], [4, 9]),
        pede: const PedidoTrilha([(null, 20)]),
      ),
    ],
  ),
  LicaoTrilha(
    'mover',
    Icons.open_with,
    'Mover',
    'Um passo por vez, pela linha',
    [
      PassoTrilha(
        'Depois das nove',
        'Quando os dois já puseram tudo, cada um move uma peça por vez.',
        pos: _andando([0, 1, 10, 14, 19], [4, 8, 9, 13, 16]),
      ),
      const PassoTrilha(
        'Feche andando',
        'Uma peça sua está ao lado do ponto que falta. Toque nela e no ponto.',
        pede: PedidoTrilha.fechar(),
      ),
      PassoTrilha(
        'Não pula',
        'Peça não pula peça, nem anda dois pontos.',
        pos: _andando([0, 5, 9, 22], [4, 10, 13, 16]),
        risco: const (9, 11),
      ),
    ],
  ),
  LicaoTrilha(
    'abre_fecha',
    Icons.sync_alt,
    'Abrir e fechar',
    'A mesma trilha rende várias peças',
    [
      PassoTrilha(
        'Trilha pronta',
        'Sair dela e voltar fecha de novo, e cada volta tira uma peça.',
        pos: _andando([3, 4, 10, 18, 22], [5, 7, 13, 14, 16]),
        foco: const [3, 10, 18],
      ),
      const PassoTrilha(
        'Abra',
        'Leve uma peça da trilha para o lado.',
        pede: PedidoTrilha([(10, 9), (10, 11), (18, 19)]),
      ),
      PassoTrilha(
        'Feche de novo',
        'O rival não alcançou o ponto. Volte!',
        rival: [_move(7, 6)],
        pede: const PedidoTrilha.fechar(),
      ),
      PassoTrilha(
        'Antes de abrir, olhe',
        'Se uma branca encosta no ponto que você deixa, ela entra e tapa.',
        pos: _andando([3, 4, 10, 18], [5, 11, 14, 16]),
        foco: const [10, 11],
      ),
    ],
  ),
  LicaoTrilha(
    'trilha_dupla',
    Icons.swap_vert,
    'Trilha dupla',
    'Cada passo fecha uma',
    [
      PassoTrilha(
        'Uma peça, duas trilhas',
        'A peça do meio vai e volta, e cada passo fecha uma trilha.',
        pos: _andando([0, 2, 3, 4, 5], [11, 12, 14, 17, 19, 21]),
        foco: const [0, 1, 2, 3, 4, 5],
      ),
      const PassoTrilha(
        'Feche a de fora',
        'Mova a peça que serve às duas.',
        pede: PedidoTrilha([(4, 1)]),
      ),
      PassoTrilha(
        'Feche a de dentro',
        'Volte com a mesma peça: fecha outra vez.',
        rival: [_move(11, 6), _move(21, 22)],
        pede: const PedidoTrilha([(1, 4)]),
      ),
    ],
  ),
  LicaoTrilha(
    'prender',
    Icons.lock_outline,
    'Prender o rival',
    'Sem ter para onde andar, ele perde',
    [
      PassoTrilha(
        'Outro jeito de vencer',
        'Rival sem movimento perde a rodada. Na final da série, a segunda '
            'acabou assim.',
        pos: _andando([2, 13, 15, 18, 20, 21], [14, 19, 22, 23]),
        foco: const [14, 19, 22, 23],
      ),
      const PassoTrilha(
        'Tape a última saída',
        'Só uma branca ainda consegue andar. Feche o caminho dela.',
        pede: PedidoTrilha([(15, 16)]),
      ),
    ],
  ),
  LicaoTrilha(
    'voar',
    Icons.flight_takeoff,
    'Voar',
    'Com três peças, qualquer ponto vazio',
    [
      PassoTrilha(
        'A última força',
        'Com só três peças, elas saltam para qualquer ponto vazio.',
        pos: _andando([5, 21, 22], [4, 8, 10, 13, 16]),
        foco: const [5, 21, 22],
      ),
      const PassoTrilha(
        'Salte e feche',
        'Que salto fecha a sua trilha?',
        pede: PedidoTrilha.fechar(),
      ),
      PassoTrilha(
        'Quando ele voa',
        'Duas brancas em linha já são perigo, de qualquer distância. Tape.',
        pos: _andando([7, 10, 13, 14, 22], [0, 1, 19]),
        pede: const PedidoTrilha([(14, 2)]),
      ),
    ],
  ),
  LicaoTrilha(
    'impasse',
    Icons.hourglass_bottom,
    'Dez jogadas',
    'Quando ninguém tira nada',
    [
      PassoTrilha(
        'Começa a contagem',
        'Com alguém em três peças, cada um tem dez jogadas.',
        pos: _andando([5, 21, 22], [4, 8, 10, 13, 16]),
        centro: '10',
      ),
      const PassoTrilha(
        'Se ninguém tirar nada',
        'A rodada acaba e perde quem tem menos peças.',
        centro: '0',
      ),
      const PassoTrilha(
        'Tirou, volta a dez',
        'Cada peça tirada recomeça a contagem.',
        centro: '10',
      ),
      PassoTrilha(
        'Mesmo número?',
        'A rodada empata e não conta: joga-se outra.',
        pos: _andando([5, 21, 22], [4, 10, 13]),
        centro: '3 = 3',
      ),
    ],
  ),
  LicaoTrilha(
    'rodadas',
    Icons.emoji_events_outlined,
    'As três rodadas',
    'Quem vence duas leva a partida',
    [
      PassoTrilha(
        'Melhor de três',
        'A partida tem até três rodadas. Ganha quem vencer duas.',
        pos: PosicaoTrilha(),
        centro: '2 × 1',
      ),
      const PassoTrilha(
        'Quem começa',
        'Quem vence a rodada escolhe. Na final da série, todos preferiram '
            'começar.',
        centro: '1º',
      ),
      const PassoTrilha(
        '90 segundos',
        'É o tempo de cada jogada. Se acabar, o app joga por você.',
        centro: '1:30',
      ),
    ],
  ),
];
