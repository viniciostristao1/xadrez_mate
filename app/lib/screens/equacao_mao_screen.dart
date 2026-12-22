import 'package:flutter/material.dart';

import '../engine/equacao.dart';
import '../theme/app_colors.dart';
import '../widgets/equacao_cartas.dart';
import '../widgets/equacao_mesa.dart';

// Tutorial: uma mão de exemplo, um passo por vez. A mesa fica em cima; o que
// mudou brilha, o resto escurece, e um balão explica em uma frase.

/// As etapas da barra do alto (as mesmas 6 da partida).
const fasesMao = ['Cartas', '1ª aposta', 'Conta', '2ª aposta', 'Lado', 'Revelar'];

/// O que aparece sobre o feltro.
enum Cena {
  alvos,
  mesa,
  ordem,
  monta,
  contas,
  lado,
  revelacao,
  divisao,
  mesmoLado,
  empate,
  raros,
}

/// O que fica aceso na [Cena.mesa]; o resto escurece. Vazio = tudo aceso.
enum Foco { voce, rival, pote, operadores }

class PassoMao {
  final String titulo;
  final String texto;

  /// Índice em [fasesMao]; −1 = antes da mão, 6 = depois dela.
  final int fase;
  final Cena cena;
  final Set<Foco> foco;
  final int pote, fichasVoce, fichasRival;

  /// Cartas na mesa: "o8" = 8 Ouro (o, p, b, k = preto); "?" = fechada.
  final List<String> voce, rival;
  final String opsVoce, opsRival;

  /// Cartas que chegaram neste passo (podem ser "√" e "×"): vão na moldura.
  final List<String> novasVoce, novasRival;

  /// Etiqueta de cada jogador: sobre as cartas novas ou ao lado da placa.
  final String? seloVoce, seloRival;

  /// Observação curta no pé da mesa.
  final String? nota;

  /// Lado aceso na [Cena.lado]: 0 Baixo, 1 Alto, 2 Os dois.
  final int lado;

  const PassoMao(this.titulo, this.texto,
      {required this.fase,
      this.cena = Cena.mesa,
      this.foco = const {},
      this.pote = 0,
      this.fichasVoce = 20,
      this.fichasRival = 20,
      this.voce = const [],
      this.rival = const [],
      this.opsVoce = '+−÷',
      this.opsRival = '+−÷',
      this.novasVoce = const [],
      this.novasRival = const [],
      this.seloVoce,
      this.seloRival,
      this.nota,
      this.lado = 0});
}

/// A mão de exemplo (as contas saem do motor).
const cartasVoce = ['b4', 'p9', 'k2', 'o10'];
const cartasRival = ['p3', 'o7', 'b5', 'k1'];

const passosMao = <PassoMao>[
  PassoMao('O objetivo',
      'Faça uma conta que chegue o mais perto possível de 1 ou de 20.',
      fase: -1, cena: Cena.alvos),
  PassoMao('O que cada um tem', '20 fichas e três operadores: +, − e ÷.',
      fase: -1, foco: {Foco.voce, Foco.rival, Foco.operadores}),
  PassoMao('Quem começa?',
      'O maior número: você, com o 8. Nas próximas mãos, a vez alterna.',
      fase: -1,
      foco: {Foco.voce, Foco.rival},
      novasVoce: ['o8'],
      novasRival: ['p5'],
      seloVoce: 'você começa',
      nota: 'Estas cartas ficam fora da 1ª mão.'),
  PassoMao('A entrada', 'Cada um põe 1 ficha no pote. O\u00a0pote\u00a0é\u00a0o\u00a0prêmio.',
      fase: 0,
      foco: {Foco.pote},
      pote: 2, fichasVoce: 19, fichasRival: 19,
      seloVoce: '−1', seloRival: '−1'),
  PassoMao('A carta fechada',
      'Cada um recebe um número que só o dono vê. O seu é o 4.',
      fase: 0,
      foco: {Foco.voce},
      pote: 2, fichasVoce: 19, fichasRival: 19,
      novasVoce: ['b4'], novasRival: ['?'],
      seloVoce: 'só você vê'),
  PassoMao('Uma carta aberta',
      'Agora uma carta que os dois veem: 9 para você, 7 para o rival.',
      fase: 0,
      foco: {Foco.voce, Foco.rival},
      pote: 2, fichasVoce: 19, fichasRival: 19,
      voce: ['b4'], rival: ['?'],
      novasVoce: ['p9'], novasRival: ['o7'],
      seloVoce: 'nova', seloRival: 'nova'),
  PassoMao('Chegou uma √', 'Ela fica com você e traz mais um número: o 2.',
      fase: 0,
      foco: {Foco.voce},
      pote: 2, fichasVoce: 19, fichasRival: 19,
      voce: ['b4', 'p9'], rival: ['?', 'o7'],
      novasVoce: ['√', 'k2'],
      seloVoce: 'chegaram agora'),
  PassoMao('O rival tirou um ×',
      'Ele fica com o × e ganha o 5, mas tem de largar o + ou o −.',
      fase: 0,
      foco: {Foco.rival},
      pote: 2, fichasVoce: 19, fichasRival: 19,
      voce: ['b4', 'p9', 'k2'], rival: ['?', 'o7'],
      opsVoce: '+−÷√', opsRival: '+÷',
      novasRival: ['×', 'b5'],
      seloRival: 'largou o −'),
  PassoMao('Sua vez de apostar',
      'Você pode passar ou apostar. Aposta 2, e o rival paga 2.',
      fase: 1,
      foco: {Foco.voce, Foco.rival, Foco.pote},
      pote: 6, fichasVoce: 17, fichasRival: 17,
      voce: ['b4', 'p9', 'k2'], rival: ['?', 'o7', 'b5'],
      opsVoce: '+−÷√', opsRival: '+×÷',
      seloVoce: 'apostou 2', seloRival: 'pagou 2'),
  PassoMao('Se alguém desistir',
      'Perde o que já pôs, e o outro\u00a0leva\u00a0o\u00a0pote.',
      fase: 1,
      foco: {Foco.pote},
      pote: 6, fichasVoce: 17, fichasRival: 17,
      voce: ['b4', 'p9', 'k2'], rival: ['?', 'o7', 'b5'],
      opsVoce: '+−÷√', opsRival: '+×÷'),
  PassoMao('O quarto número',
      'Mais um número aberto: 10 para você, 1 para o rival.',
      fase: 2,
      foco: {Foco.voce, Foco.rival},
      pote: 6, fichasVoce: 17, fichasRival: 17,
      voce: ['b4', 'p9', 'k2'], rival: ['?', 'o7', 'b5'],
      opsVoce: '+−÷√', opsRival: '+×÷',
      novasVoce: ['o10'], novasRival: ['k1'],
      seloVoce: 'nova', seloRival: 'nova'),
  PassoMao('A ordem da conta', 'Primeiro a √, depois × e ÷, e\u00a0por\u00a0fim\u00a0+\u00a0e\u00a0−.',
      fase: 2, cena: Cena.ordem),
  PassoMao('Monte a conta do 1',
      'Toque nas cartas até usar todas. Na partida, são 90 segundos.',
      fase: 2, cena: Cena.monta),
  PassoMao('Suas duas contas',
      'A do 1 é a melhor: ficou a 0,06 do alvo. A do 20 ficou a 1,35.',
      fase: 2, cena: Cena.contas),
  PassoMao('A aposta final',
      'Sua conta do 1 é ótima: você aposta 3, e o rival paga.',
      fase: 3,
      foco: {Foco.voce, Foco.rival, Foco.pote},
      pote: 12, fichasVoce: 14, fichasRival: 14,
      voce: cartasVoce, rival: ['?', 'o7', 'b5', 'k1'],
      opsVoce: '+−÷√', opsRival: '+×÷',
      seloVoce: 'apostou 3', seloRival: 'pagou 3'),
  PassoMao('Escolha o lado',
      'Cada um escolhe em segredo e não troca mais. Você vai de Baixo.',
      fase: 4, cena: Cena.lado,
      pote: 12, fichasVoce: 14, fichasRival: 14),
  PassoMao('E “Os dois”?',
      'Você teria de vencer os dois lados. Perdeu um, não leva nada.',
      fase: 4, cena: Cena.lado, lado: 2,
      pote: 12, fichasVoce: 14, fichasRival: 14),
  PassoMao('A revelação',
      'Todos mostram as contas. A carta fechada do rival era um 3.',
      fase: 5, cena: Cena.revelacao,
      pote: 12, fichasVoce: 14, fichasRival: 14),
  PassoMao('Lados diferentes', 'O pote é dividido: 6\u00a0fichas\u00a0para\u00a0cada\u00a0um.',
      fase: 5, cena: Cena.divisao, pote: 12),
  PassoMao('Se fosse o mesmo lado',
      'O mais perto do alvo leva tudo: 1,06 ganha de 3,14.',
      fase: 5, cena: Cena.mesmoLado,
      pote: 12, fichasVoce: 26, fichasRival: 14),
  PassoMao('Mesma distância?',
      'No Alto vence o maior número; no Baixo, o menor. Depois, a\u00a0cor.',
      fase: 6, cena: Cena.empate),
  PassoMao('Casos raros', 'Acontecem pouco e estão também nas Regras.',
      fase: 6, cena: Cena.raros),
  PassoMao('Pronto!',
      'Quem ficar sem fichas perde a partida. Agora jogue no Fácil.',
      fase: 6, nota: 'Cada mão tem baralho novo.'),
];

/// Linhas da [Cena.raros].
const casosRaros = <(IconData, String)>[
  (Icons.timer_off_outlined, 'Acabou o tempo? Termine a conta na revelação.'),
  (Icons.flag_outlined, 'Não conseguiu? Entregue a mão: o rival leva o pote.'),
  (Icons.call_split, 'Pote ímpar: a ficha que sobra na divisão sai do jogo.'),
  (Icons.replay, 'A carta fechada é sempre número: × e √ voltam ao baralho.'),
];

/// Cartas "o8", "p5"… (ver [PassoMao.voce]); null para "?".
Numero? cartaDoPasso(String s) => s == '?'
    ? null
    : Numero(
        int.parse(s.substring(1)),
        const {
          'o': CorCarta.ouro,
          'p': CorCarta.prata,
          'b': CorCarta.bronze,
          'k': CorCarta.preto,
        }[s[0]]!);

class EquacaoMaoScreen extends StatefulWidget {
  const EquacaoMaoScreen({super.key});

  @override
  State<EquacaoMaoScreen> createState() => _EquacaoMaoScreenState();
}

class _EquacaoMaoScreenState extends State<EquacaoMaoScreen> {
  int _i = 0;

  /// A conta que o aluno montou já é a melhor possível.
  bool _otima = false;

  static final _maoVoce = Mao(
      numeros: [for (final s in cartasVoce) cartaDoPasso(s)!], raizes: 1);
  static final _maoRival = Mao(
      numeros: [for (final s in cartasRival) cartaDoPasso(s)!],
      ops: [Op.mais, Op.vezes, Op.dividir]);
  static final _voceBaixo = melhorConta(_maoVoce, Alvo.baixo)!;
  static final _voceAlto = melhorConta(_maoVoce, Alvo.alto)!;
  static final _rivalBaixo = melhorConta(_maoRival, Alvo.baixo)!;
  static final _rivalAlto = melhorConta(_maoRival, Alvo.alto)!;

  static const _corVoce = Color(0xFF3B82F6);
  static const _corRival = Color(0xFFD9606B);

  void _ir(int i) => setState(() {
        _i = i;
        _otima = false;
      });

  @override
  Widget build(BuildContext context) {
    final p = passosMao[_i];
    final ultimo = _i == passosMao.length - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Tutorial'), toolbarHeight: 48),
      body: SafeArea(
        child: Column(
          children: [
            _BarraFases(passo: _i),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: MesaDeFeltro(children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: LayoutBuilder(
                        key: ValueKey(_i),
                        // cabe sempre: desenhada com 318 ou mais de largura, a cena
                        // encolhe inteira se faltar espaço
                        builder: (context, c) => Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                                width: c.maxWidth.clamp(318, 420).toDouble(),
                                // a mesa é um desenho: a letra grande do
                                // aparelho vale para o balão
                                child: MediaQuery.withNoTextScaling(
                                    child: _cena(p))),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
              child: _Balao(titulo: p.titulo, texto: p.texto),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 52,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(52, 50)),
                      onPressed: _i == 0 ? null : () => _ir(_i - 1),
                      child: const Icon(Icons.arrow_back,
                          semanticLabel: 'Anterior'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: ultimo
                          ? () => Navigator.of(context).pop()
                          : () => _ir(_i + 1),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(ultimo
                            ? 'Concluir'
                            : _otima
                                ? 'Ficou ótima! Próximo'
                                : 'Próximo'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cena(PassoMao p) => switch (p.cena) {
        Cena.alvos => _alvos(),
        Cena.mesa => _mesa(p),
        Cena.ordem => _ordem(),
        Cena.monta => MontadorConta(
            mao: _maoVoce,
            naMesa: Alvo.baixo,
            alvoDica: Alvo.baixo,
            onMudou: (c) {
              final otima = c != null &&
                  distancia(c, Alvo.baixo) <=
                      distancia(_voceBaixo, Alvo.baixo) + 1e-9;
              if (otima != _otima) setState(() => _otima = otima);
            },
          ),
        Cena.contas => _coluna([
            _bloco('Alvo: 1', _voceBaixo, Alvo.baixo, aceso: true),
            const SizedBox(height: 18),
            _bloco('Alvo: 20', _voceAlto, Alvo.alto, aceso: false),
          ]),
        Cena.lado => _lado(p),
        Cena.revelacao => _frente(p, _rivalAlto, Alvo.alto,
            destaque: cartaDoPasso(cartasRival.first),
            meio: PoteMesa(pote: p.pote)),
        Cena.divisao => _frente(p, _rivalAlto, Alvo.alto,
            meio: _pagamento([
              const Icon(Icons.arrow_upward, color: ouroMesa, size: 24),
              _txt('6', 25, cor: ouroMesa),
              _fichaOuro,
              _txt('pote ${p.pote}', 17, peso: FontWeight.w400),
              _fichaOuro,
              _txt('6', 25, cor: ouroMesa),
              const Icon(Icons.arrow_downward, color: ouroMesa, size: 24),
            ])),
        Cena.mesmoLado => _frente(p, _rivalBaixo, Alvo.baixo,
            meio: _pagamento([
              _txt('pote', 17, peso: FontWeight.w400),
              _fichaOuro,
              _txt('${p.pote}', 25, cor: ouroMesa),
              const Icon(Icons.arrow_downward, color: ouroMesa, size: 24),
            ])),
        Cena.empate => _empate(),
        Cena.raros => _raros(),
      };

  // ---- peças ----

  static const _fichaOuro = Ficha(tamanho: 22, cor: Color(0xFFC9971B));

  Widget _txt(String s, double tamanho,
          {Color cor = Colors.white,
          FontWeight peso = FontWeight.w900,
          TextAlign alinha = TextAlign.center}) =>
      Text(s,
          textAlign: alinha,
          style: TextStyle(
              color: cor, fontSize: tamanho, fontWeight: peso, height: 1.25));

  Widget _coluna(List<Widget> filhos) =>
      Column(mainAxisSize: MainAxisSize.min, children: filhos);

  Widget _linha(List<Widget> filhos, {double espaco = 8}) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, w) in filhos.indexed) ...[
              if (i > 0) SizedBox(width: espaco),
              w,
            ],
          ],
        ),
      );

  Widget _luz(bool aceso, Widget w) => Opacity(opacity: aceso ? 1 : .36, child: w);

  Widget _carta(String s) => s == '?'
      ? const CartaEq.verso(largura: larguraNumero)
      : '+−×÷√'.contains(s)
          ? CartaEq.operador(s, largura: larguraNumero)
          : CartaEq.numero(cartaDoPasso(s)!, largura: larguraNumero);

  Widget _pagamento(List<Widget> filhos) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Brilho(
          raio: 30,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: _linha(filhos),
          ),
        ),
      );

  // ---- cenas ----

  Widget _alvos() {
    Widget alvo(String n, String nome) => _coluna([
          Container(
            width: 118,
            height: 118,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF07302D),
              border: Border.all(color: ouroMesa, width: 5),
              boxShadow: const [
                BoxShadow(color: Color(0xA6E8C468), blurRadius: 22)
              ],
            ),
            child: _txt(n, 54),
          ),
          const SizedBox(height: 12),
          Selo(nome),
        ]);
    return _linha([alvo('1', 'Baixo'), _txt('ou', 22), alvo('20', 'Alto')],
        espaco: 16);
  }

  Widget _mesa(PassoMao p) {
    final tudo = p.foco.isEmpty;
    final pote = PoteMesa(pote: p.pote);
    return _coluna([
      _jogador(p, rival: true),
      if (p.foco.contains(Foco.pote))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Brilho(
              raio: 34,
              child: pote),
        )
      else
        _luz(tudo, pote),
      _jogador(p, rival: false),
      if (p.nota != null) ...[
        const SizedBox(height: 12),
        _txt(p.nota!, 18, peso: FontWeight.w500),
      ],
    ]);
  }

  /// Placa e cartas de um jogador na [Cena.mesa].
  Widget _jogador(PassoMao p, {required bool rival}) {
    final cartas = rival ? p.rival : p.voce;
    final novas = rival ? p.novasRival : p.novasVoce;
    final ops = rival ? p.opsRival : p.opsVoce;
    final selo = rival ? p.seloRival : p.seloVoce;
    final aceso = p.foco.isEmpty || p.foco.contains(rival ? Foco.rival : Foco.voce);
    final opsAcesos = p.foco.isEmpty || p.foco.contains(Foco.operadores);
    // a carta nova é o assunto: as antigas escurecem; numa aposta, ficam meio
    // acesas, porque o assunto é a ficha
    final cartasAcesas = p.foco.isEmpty;
    // só as cartas novas de quem está em foco ganham a moldura
    final emMoldura = aceso && novas.isNotEmpty;
    Widget embaixo(Widget w) => Padding(
        padding: EdgeInsets.fromLTRB(
            2, 0, 2, emMoldura ? Brilho.borda : 0),
        child: w);
    final placa = PlacaJogador(
        nome: rival ? 'Rival' : 'Você',
        fichas: rival ? p.fichasRival : p.fichasVoce,
        rival: rival);
    return _coluna([
      if (selo != null && novas.isEmpty)
        _linha([
          _luz(aceso || p.foco.contains(Foco.pote), placa),
          Selo(selo),
        ])
      else
        _luz(aceso, placa),
      const SizedBox(height: 8),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final s in cartas) embaixo(_luz(cartasAcesas, _carta(s))),
            if (emMoldura)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: _coluna([
                  if (selo != null) ...[Selo(selo), const SizedBox(height: 5)],
                  Brilho(child: _linha([for (final s in novas) _carta(s)], espaco: 4)),
                ]),
              )
            else
              for (final s in novas) embaixo(_luz(false, _carta(s))),
            if (cartas.isNotEmpty || novas.isNotEmpty) const SizedBox(width: 8),
            for (final o in ops.split(''))
              embaixo(_luz(opsAcesos, CartaEq.operador(o, largura: larguraOperador))),
          ],
        ),
      ),
    ]);
  }

  Widget _ordem() {
    Widget linha(int n, String conta, String r) => Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xCC07201E),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              CircleAvatar(
                  radius: 14,
                  backgroundColor: ouroMesa,
                  child: _txt('$n', 17, cor: Colors.black)),
              const SizedBox(width: 12),
              Expanded(child: _txt(conta, 21, alinha: TextAlign.left)),
              _txt('= $r', 23, cor: ouroMesa),
            ],
          ),
        );
    final exemplo = Conta([
      Termo(cartaDoPasso('p9')!, 1),
      Termo(cartaDoPasso('o8')!),
      Termo(cartaDoPasso('b4')!),
      Termo(cartaDoPasso('k2')!),
    ], [Op.mais, Op.dividir, Op.vezes]);
    return _coluna([
      const Selo('um exemplo'),
      const SizedBox(height: 10),
      ContaEmCartas.de(exemplo, largura: 54, larguraOp: 40),
      const SizedBox(height: 8),
      linha(1, '√9', '3'),
      linha(2, '8 ÷ 4 × 2', '4'),
      linha(3, '3 + 4', '7'),
    ]);
  }

  Widget _bloco(String nome, Conta c, Alvo alvo, {required bool aceso}) {
    final conta = ContaEmCartas.de(c, largura: 50, larguraOp: 38);
    return Opacity(
      opacity: aceso ? 1 : .62,
      child: _coluna([
        Selo(nome),
        const SizedBox(height: 8),
        aceso
            ? Brilho(child: conta)
            : Padding(padding: const EdgeInsets.all(Brilho.borda), child: conta),
        const SizedBox(height: 4),
        _linha([
          _txt('= ${formatar(c.resultado)}', 27),
          _txt('a ${formatar(distancia(c, alvo))} do alvo', 18,
              cor: aceso ? ouroMesa : Colors.white, peso: FontWeight.w700),
        ], espaco: 14),
      ]),
    );
  }

  Widget _lado(PassoMao p) {
    final baixo = formatar(_voceBaixo.resultado);
    final alto = formatar(_voceAlto.resultado);
    Widget botao(int i, String nome, String valor) {
      final aceso = p.lado == i;
      final corpo = Container(
        width: 90,
        height: 92,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: aceso ? _corVoce : const Color(0xCC07201E),
          borderRadius: BorderRadius.circular(9),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: _coluna([
            _txt(nome, 19),
            const SizedBox(height: 4),
            _txt(valor, 17, peso: FontWeight.w500),
          ]),
        ),
      );
      return aceso
          ? Brilho(raio: 13, child: corpo)
          : _luz(false, Padding(padding: const EdgeInsets.all(3), child: corpo));
    }

    return _coluna([
      _luz(false, PlacaJogador(nome: 'Rival', fichas: p.fichasRival, rival: true)),
      const SizedBox(height: 8),
      _linha([
        const Icon(Icons.lock_outline, color: Colors.white70, size: 22),
        _txt('escolha secreta', 18, peso: FontWeight.w500, cor: Colors.white70),
      ]),
      _luz(false, PoteMesa(pote: p.pote)),
      PlacaJogador(nome: 'Você', fichas: p.fichasVoce),
      const SizedBox(height: 14),
      _linha([
        botao(0, 'Baixo', baixo),
        botao(1, 'Alto', alto),
        botao(2, 'Os dois', '$baixo\n$alto'),
      ], espaco: 6),
    ]);
  }

  /// As duas contas frente a frente, com o pote no [meio]. Você vai de Baixo.
  Widget _frente(PassoMao p, Conta doRival, Alvo ladoRival,
      {required Widget meio, Numero? destaque}) {
    Widget resultado(Conta c, Alvo lado, Color cor) => _linha([
          Selo(lado.nome, cor: cor, tinta: Colors.white),
          _txt('= ${formatar(c.resultado)}', 22),
        ], espaco: 12);
    return _coluna([
      PlacaJogador(nome: 'Rival', fichas: p.fichasRival, rival: true),
      const SizedBox(height: 6),
      ContaEmCartas.de(doRival, largura: 46, larguraOp: 34, destaque: destaque),
      const SizedBox(height: 5),
      resultado(doRival, ladoRival, _corRival),
      meio,
      resultado(_voceBaixo, Alvo.baixo, _corVoce),
      const SizedBox(height: 5),
      ContaEmCartas.de(_voceBaixo, largura: 46, larguraOp: 34),
      const SizedBox(height: 6),
      PlacaJogador(nome: 'Você', fichas: p.fichasVoce),
    ]);
  }

  Widget _empate() {
    Widget cor(String carta, String nome) => _coluna([
          CartaEq.numero(cartaDoPasso(carta)!, largura: 62),
          const SizedBox(height: 6),
          _txt(nome, 18, peso: FontWeight.w700),
        ]);
    return _coluna([
      const Selo('mesmo número: vale a cor'),
      const SizedBox(height: 16),
      _linha([
        const Icon(Icons.arrow_back, color: ouroMesa, size: 26),
        _txt('no Alto, vence a mais forte', 19, cor: ouroMesa),
      ]),
      const SizedBox(height: 14),
      _linha([
        cor('o7', 'Ouro'),
        cor('p7', 'Prata'),
        cor('b7', 'Bronze'),
        cor('k7', 'Preto'),
      ], espaco: 12),
      const SizedBox(height: 14),
      _linha([
        _txt('no Baixo, vence a mais fraca', 19, cor: ouroMesa),
        const Icon(Icons.arrow_forward, color: ouroMesa, size: 26),
      ]),
    ]);
  }

  Widget _raros() => _coluna([
        for (final (icone, texto) in casosRaros)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            child: Row(
              children: [
                CircleAvatar(
                    radius: 21,
                    backgroundColor: const Color(0xCC07201E),
                    child: Icon(icone, color: ouroMesa, size: 25)),
                const SizedBox(width: 12),
                Expanded(
                    child: _txt(texto, 18,
                        peso: FontWeight.w500, alinha: TextAlign.left)),
              ],
            ),
          ),
      ]);
}

/// As 6 etapas da mão: cheias as que passaram, parcial a de agora.
class _BarraFases extends StatelessWidget {
  final int passo;
  const _BarraFases({required this.passo});

  @override
  Widget build(BuildContext context) {
    final fase = passosMao[passo].fase;
    final daFase = [
      for (var i = 0; i < passosMao.length; i++)
        if (passosMao[i].fase == fase) i
    ];
    final parte = (daFase.indexOf(passo) + 1) / daFase.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      child: Row(
        children: [
          for (final (i, nome) in fasesMao.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                          minHeight: 6,
                          value: i < fase
                              ? 1
                              : i == fase
                                  ? parte
                                  : 0,
                          color: AppColors.accent,
                          backgroundColor: AppColors.surfaceAlt),
                    ),
                    const SizedBox(height: 5),
                    SizedBox(
                      height: 17,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(nome,
                            style: TextStyle(
                                color: i == fase ? AppColors.text : AppColors.dim,
                                fontSize: 13,
                                fontWeight: i == fase
                                    ? FontWeight.w900
                                    : FontWeight.w500)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// O balão branco com a frase do passo, apontando para a mesa.
class _Balao extends StatelessWidget {
  final String titulo, texto;
  const _Balao({required this.titulo, required this.texto});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          CustomPaint(size: const Size(30, 12), painter: _Ponta()),
          Container(
            width: double.infinity,
            // altura mínima de 2 linhas: a mesa não muda de tamanho a cada passo
            constraints: BoxConstraints(
                minHeight: 106,
                maxHeight: MediaQuery.sizeOf(context).height * .34),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Text(titulo,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Color.lerp(AppColors.accent, Colors.black, .55),
                          fontSize: 22,
                          height: 1.25,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text(texto,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Color(0xFF1D1E1C), fontSize: 18, height: 1.3)),
                ],
              ),
            ),
          ),
        ],
      );
}

class _Ponta extends CustomPainter {
  @override
  void paint(Canvas c, Size s) => c.drawPath(
      Path()
        ..moveTo(s.width / 2, 0)
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close(),
      Paint()..color = Colors.white);

  @override
  bool shouldRepaint(_Ponta o) => false;
}
