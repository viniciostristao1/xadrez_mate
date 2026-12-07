import '../engine/go.dart';

/// O que o aluno deve fazer num passo da lição.
enum AcaoGo {
  /// Só ler o balão e tocar em "Próximo".
  ver,

  /// Jogar exatamente no [PassoGo.alvo].
  jogar,

  /// Jogar em qualquer ponto permitido (os pontinhos mostram quais são).
  qualquerPermitido,

  /// Tentar jogar no [PassoGo.alvo], que é um ponto PROIBIDO: o app explica o motivo.
  tentarProibido,
}

/// Um passo da lição: o balão de dica e o que o aluno deve fazer.
class PassoGo {
  final String texto;
  final AcaoGo acao;
  final PontoGo? alvo;

  /// Se houver, destaca as liberdades da pedra neste ponto (quadradinhos).
  final PontoGo? liberdadesDe;

  const PassoGo(this.texto, this.acao, {this.alvo, this.liberdadesDe});
}

/// Uma lição curta: posição inicial montada + passos com balões.
class LicaoGo {
  final String id;
  final String titulo;
  final String resumo;
  final int tamanho;
  final CorGo vez;
  final List<PontoGo> pretas;
  final List<PontoGo> brancas;

  /// Mostra o território (casas controladas) desde o início da lição.
  final bool mostrarTerritorio;
  final List<PassoGo> passos;

  const LicaoGo({
    required this.id,
    required this.titulo,
    required this.resumo,
    required this.tamanho,
    required this.vez,
    required this.passos,
    this.pretas = const [],
    this.brancas = const [],
    this.mostrarTerritorio = false,
  });

  /// Monta a posição inicial da lição.
  GoPartida novaPartida() => GoPartida(
        tamanho: tamanho,
        vez: vez,
        pretas: pretas,
        brancas: brancas,
      );
}

/// As 7 lições do tutorial, da mais simples à contagem final. Cada posição
/// é verificada pelo motor nos testes (`test/go_licoes_test.dart`).
const licoesGo = <LicaoGo>[
  LicaoGo(
    id: 'tabuleiro',
    titulo: 'O tabuleiro',
    resumo: 'Onde as pedras são colocadas',
    tamanho: 5,
    vez: CorGo.preto,
    passos: [
      PassoGo(
        'O Go se joga sobre os cruzamentos das linhas, não nas casas. '
        'Cada cruzamento vazio é um lance possível.',
        AcaoGo.ver,
      ),
      PassoGo(
        'Toque em qualquer cruzamento vazio para colocar uma pedra preta. '
        'Os pontinhos mostram onde é permitido jogar.',
        AcaoGo.qualquerPermitido,
      ),
      PassoGo(
        'Pronto! A pedra fica no cruzamento. No Go as pedras não se movem '
        'depois de colocadas.',
        AcaoGo.ver,
      ),
    ],
  ),
  LicaoGo(
    id: 'turnos',
    titulo: 'Pretas, brancas e passe',
    resumo: 'Quem começa e como a vez passa',
    tamanho: 5,
    vez: CorGo.preto,
    passos: [
      PassoGo(
        'As pretas começam. Depois as jogadas se alternam: uma pedra por vez, '
        'de cada lado.',
        AcaoGo.ver,
      ),
      PassoGo(
        'Sua vez: jogue uma pedra preta em qualquer ponto permitido.',
        AcaoGo.qualquerPermitido,
      ),
      PassoGo(
        'Agora são as brancas. Escolha outro ponto permitido.',
        AcaoGo.qualquerPermitido,
      ),
      PassoGo(
        'Quando não quer jogar, você pode passar. Dois passes seguidos '
        'encerram a partida.',
        AcaoGo.ver,
      ),
    ],
  ),
  LicaoGo(
    id: 'liberdades',
    titulo: 'Liberdades',
    resumo: 'As casas vazias que mantêm a pedra viva',
    tamanho: 5,
    vez: CorGo.preto,
    brancas: [(x: 2, y: 2)],
    passos: [
      PassoGo(
        'Liberdade é uma casa vazia encostada numa pedra. A pedra branca do '
        'centro tem 4 liberdades (quadradinhos).',
        AcaoGo.ver,
        liberdadesDe: (x: 2, y: 2),
      ),
      PassoGo(
        'Jogue uma pedra preta logo acima da pedra branca.',
        AcaoGo.jogar,
        alvo: (x: 2, y: 1),
      ),
      PassoGo(
        'Agora a pedra branca tem 3 liberdades. Quanto menos liberdades, '
        'mais perto de ser capturada.',
        AcaoGo.ver,
        liberdadesDe: (x: 2, y: 2),
      ),
    ],
  ),
  LicaoGo(
    id: 'capturar',
    titulo: 'Capturar',
    resumo: 'Tirar do tabuleiro a pedra sem liberdades',
    tamanho: 5,
    vez: CorGo.preto,
    brancas: [(x: 2, y: 2)],
    pretas: [(x: 1, y: 2), (x: 3, y: 2), (x: 2, y: 1)],
    passos: [
      PassoGo(
        'Esta pedra branca está cercada e tem só uma liberdade (quadradinho), '
        'embaixo dela.',
        AcaoGo.ver,
        liberdadesDe: (x: 2, y: 2),
      ),
      PassoGo(
        'Jogue na última liberdade para capturá-la.',
        AcaoGo.jogar,
        alvo: (x: 2, y: 3),
      ),
      PassoGo(
        'Capturada! Quem captura tira do tabuleiro as pedras do adversário '
        'que ficaram sem liberdades.',
        AcaoGo.ver,
      ),
    ],
  ),
  LicaoGo(
    id: 'suicidio',
    titulo: 'Suicídio é proibido',
    resumo: 'Não pode jogar onde a pedra morre na hora',
    tamanho: 5,
    vez: CorGo.preto,
    brancas: [(x: 1, y: 2), (x: 3, y: 2), (x: 2, y: 1), (x: 2, y: 3)],
    passos: [
      PassoGo(
        'O centro está cercado por quatro pedras brancas. Ali não há '
        'nenhuma liberdade.',
        AcaoGo.ver,
      ),
      PassoGo(
        'Toque no centro para tentar jogar ali.',
        AcaoGo.tentarProibido,
        alvo: (x: 2, y: 2),
      ),
      PassoGo(
        'Só é permitido jogar ali se o lance capturar antes. Se não capturar, '
        'a pedra estaria morta logo depois de colocada.',
        AcaoGo.ver,
      ),
    ],
  ),
  LicaoGo(
    id: 'ko',
    titulo: 'Ko (recaptura)',
    resumo: 'Por que nem sempre dá para recapturar já',
    tamanho: 5,
    vez: CorGo.preto,
    pretas: [(x: 1, y: 0), (x: 0, y: 1), (x: 1, y: 2)],
    brancas: [(x: 1, y: 1), (x: 2, y: 0), (x: 3, y: 1), (x: 2, y: 2)],
    passos: [
      PassoGo(
        'Veja o ponto vazio no meio. Quem jogar ali captura a pedra branca '
        'do centro.',
        AcaoGo.ver,
      ),
      PassoGo(
        'Jogue a pedra preta no ponto vazio e capture.',
        AcaoGo.jogar,
        alvo: (x: 2, y: 1),
      ),
      PassoGo(
        'Agora a branca quer recapturar logo em seguida. Toque no centro para '
        'tentar.',
        AcaoGo.tentarProibido,
        alvo: (x: 1, y: 1),
      ),
      PassoGo(
        'Isso é o ko: a recaptura imediata repetiria a posição, então fica '
        'proibida por enquanto. A branca precisa jogar em outro lugar.',
        AcaoGo.qualquerPermitido,
      ),
    ],
  ),
  LicaoGo(
    id: 'pontuacao',
    titulo: 'Quem ganha',
    resumo: 'Pedras, território e a compensação (komi)',
    tamanho: 5,
    vez: CorGo.preto,
    pretas: [
      (x: 1, y: 0),
      (x: 1, y: 1),
      (x: 1, y: 2),
      (x: 1, y: 3),
      (x: 1, y: 4),
    ],
    brancas: [
      (x: 3, y: 0),
      (x: 3, y: 1),
      (x: 3, y: 2),
      (x: 3, y: 3),
      (x: 3, y: 4),
    ],
    mostrarTerritorio: true,
    passos: [
      PassoGo(
        'Ao final, cada lado soma as pedras no tabuleiro e as casas de '
        'território: vazias e cercadas só pelas suas pedras.',
        AcaoGo.ver,
      ),
      PassoGo(
        'As casas marcadas com a cor de um lado são dele. A coluna do meio, '
        'entre as duas paredes, é neutra.',
        AcaoGo.ver,
      ),
      PassoGo(
        'As brancas ganham 6,5 pontos de compensação (komi), por jogarem '
        'depois.',
        AcaoGo.ver,
      ),
      PassoGo(
        'Resultado aqui: pretas 10, brancas 16,5. Vence quem somar mais.',
        AcaoGo.ver,
      ),
    ],
  ),
];
