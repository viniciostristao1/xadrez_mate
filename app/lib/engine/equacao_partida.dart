import 'dart:math';

import 'equacao.dart';

/// [Fase.completar]: lado já travado, falta terminar a conta para revelar.
enum Fase { aposta1, contas, aposta2, escolha, completar, fim }

/// "1 ficha", "2 fichas".
String fichasTxt(int n) => n == 1 ? '1 ficha' : '$n fichas';

const jogador = 0;
const rival = 1;

/// Partida de 1 contra 1: fichas, apostas e distribuição. Quando um × cai para
/// o jogador, [vezesPendente] fica true até ele escolher o descarte.
class Partida {
  final Random random;
  final bool rivalForte;
  final fichas = [20, 20];
  final maos = [Mao(), Mao()];
  var baralho = <Carta>[];
  var pote = 0;
  var fase = Fase.fim;
  var rodada = 0;

  /// Quanto cada um colocou na rodada de apostas atual.
  final _naRodada = [0, 0];
  final _jaFalou = [false, false];
  var vez = jogador;

  bool vezesPendente = false;
  int _numerosMeta = 0;

  /// Sorteio antes da 1ª mão: [seu número, o do rival].
  var ordem = <Numero>[];

  /// Quem começa a mão: o maior do sorteio na 1ª, depois alterna.
  var quemComeca = jogador;

  String avisoRival = '';
  String resultado = '';

  /// Fichas de cada um antes da entrada desta mão.
  var inicioDaRodada = [20, 20];

  /// Quanto o jogador ganhou (+) ou perdeu (−) em cada mão já jogada.
  final historico = <int>[];

  /// Quem venceu cada lado na revelação (só os lados jogados).
  final vencedorDoLado = <Alvo, int>{};

  /// Ganho (+) ou perda (−) do jogador na mão atual.
  int get saldoDaRodada => fichas[jogador] - inicioDaRodada[jogador];

  void _fechar() {
    fase = Fase.fim;
    historico.add(saldoDaRodada);
  }
  Declaracao? declaracaoRival;
  Declaracao? minhaDeclaracao;

  /// Contas que o jogador escreveu antes da aposta final (pode não ter
  /// terminado nenhuma: os 90 s são para preparar, não eliminam).
  Declaracao? minhasContas;

  /// Lado travado pelo jogador na escolha; vazio antes disso.
  var meusLados = <Alvo>{};

  /// true quando o confronto chegou às contas (mostra a fechada do rival).
  bool mostrouCartas = false;

  /// Volta de apostas em que alguém desistiu; null se a mão não acabou assim.
  Fase? desistenciaEm;

  Partida({Random? random, this.rivalForte = true})
      : random = random ?? Random();

  bool get acabou => fase == Fase.fim && (fichas[0] == 0 || fichas[1] == 0);

  /// Alguém ficou com 0 fichas: as apostas que faltam nesta mão são puladas.
  bool get semApostas => fichas[jogador] == 0 || fichas[rival] == 0;

  int get paraPagar => max(0, _naRodada[1 - vez] - _naRodada[vez]);

  /// Maior aumento possível (ninguém aposta mais do que o outro pode pagar).
  int get maxAumento =>
      max(0, min(fichas[vez] - paraPagar, fichas[1 - vez]));

  void novaRodada() {
    assert(fase == Fase.fim && !acabou);
    rodada++;
    baralho = baralhoNovo(random);
    if (rodada == 1) {
      // as cartas do sorteio ficam fora do baralho da 1ª mão
      ordem = [_tirarNumero(), _tirarNumero()];
      quemComeca =
          ordem[jogador].forca > ordem[rival].forca ? jogador : rival;
    } else {
      quemComeca = 1 - quemComeca;
    }
    pote = 0;
    inicioDaRodada = [fichas[0], fichas[1]];
    vencedorDoLado.clear();
    resultado = '';
    avisoRival = '';
    declaracaoRival = null;
    minhaDeclaracao = null;
    minhasContas = null;
    meusLados = {};
    mostrouCartas = false;
    desistenciaEm = null;
    for (var i = 0; i < 2; i++) {
      maos[i] = Mao();
      fichas[i] -= 1;
      pote += 1;
      maos[i].numeros.add(_tirarFechada());
    }
    _numerosMeta = 3;
    fase = Fase.aposta1;
    _distribuir();
  }

  /// A fechada é sempre um número: × ou √ voltam para o baralho.
  Numero _tirarFechada() {
    final k = baralho.indexWhere((c) => c.numero != null);
    final n = baralho.removeAt(k).numero!;
    if (k > 0) baralho.shuffle(random);
    return n;
  }

  /// Número a mais (ou do sorteio): × ou √ que saírem são descartados.
  Numero _tirarNumero() {
    while (baralho.first.numero == null) {
      baralho.removeAt(0);
    }
    return baralho.removeAt(0).numero!;
  }

  /// Completa as mãos até [_numerosMeta] números. Uma carta especial vale uma
  /// vez por vaga: depois dela vem obrigatoriamente um número.
  void _distribuir() {
    for (var i = 0; i < 2; i++) {
      while (maos[i].numeros.length < _numerosMeta) {
        final c = baralho.removeAt(0);
        if (c.numero != null) {
          maos[i].numeros.add(c.numero!);
          continue;
        }
        if (c.raiz) {
          maos[i].raizes++;
        } else if (i == jogador) {
          vezesPendente = true;
          return;
        } else {
          maos[i].receberVezes(_descarteDoRival());
        }
        maos[i].numeros.add(_tirarNumero());
      }
    }
    if (fase == Fase.aposta1) _abrirApostas();
  }

  /// Troca o + (ou o −) pelo ×, que alcança o 20 com mais facilidade.
  Op? _descarteDoRival() => maos[rival].descartesDeVezes.first;

  void escolherDescarte(Op? op) {
    assert(vezesPendente);
    maos[jogador].receberVezes(op);
    maos[jogador].numeros.add(_tirarNumero());
    vezesPendente = false;
    _distribuir();
  }

  void _abrirApostas() {
    _naRodada.fillRange(0, 2, 0);
    _jaFalou.fillRange(0, 2, false);
    vez = quemComeca;
    if (semApostas) _proximaFase();
  }

  void _proximaFase() {
    if (fase == Fase.aposta1) {
      // 4º número e, em seguida, a escrita das contas
      fase = Fase.contas;
      _numerosMeta = 4;
      _distribuir();
    } else {
      fase = Fase.escolha;
    }
  }

  bool get apostando =>
      (fase == Fase.aposta1 || fase == Fase.aposta2) && !vezesPendente;

  /// Guarda as contas escritas e abre a aposta final. Quem não terminou
  /// continua na mão e completa a conta na revelação, como na série.
  void guardarContas(Declaracao contas) {
    assert(fase == Fase.contas && !vezesPendente);
    minhasContas = contas;
    avisoRival = ''; // o da primeira aposta não vale para a final
    fase = Fase.aposta2;
    _abrirApostas();
  }

  /// Passar (se não há o que pagar) ou pagar.
  void pagar() {
    assert(apostando);
    _colocar(min(paraPagar, fichas[vez]));
    _jaFalou[vez] = true;
    if (_jaFalou[1 - vez] && _naRodada[0] == _naRodada[1]) {
      _proximaFase();
    } else {
      vez = 1 - vez;
    }
  }

  void aumentar(int valor) {
    assert(apostando && valor > 0 && valor <= maxAumento);
    _colocar(paraPagar + valor);
    _jaFalou[vez] = true;
    vez = 1 - vez;
  }

  void desistir() {
    assert(apostando);
    desistenciaEm = fase;
    final ganhador = 1 - vez;
    fichas[ganhador] += pote;
    resultado = ganhador == jogador
        ? 'O rival desistiu. Você levou ${fichasTxt(pote)}.'
        : 'Você desistiu. O rival levou ${fichasTxt(pote)}.';
    pote = 0;
    _fechar();
  }

  void _colocar(int v) {
    fichas[vez] -= v;
    _naRodada[vez] += v;
    pote += v;
  }

  // ------------------------------------------------------------------
  // Rival (nunca olha a carta fechada do jogador)
  // ------------------------------------------------------------------

  /// Chance (0 a 1) de o rival vencer em cada alvo, sorteando o que ele não vê.
  List<double> chancesDoRival({int amostras = 40}) {
    final vistos = {
      for (final n in maos[rival].numeros) n.forca,
      for (final n in maos[jogador].numeros.skip(1)) n.forca,
    };
    final livres = [
      for (var v = 0; v <= 10; v++)
        for (final c in CorCarta.values)
          if (!vistos.contains(v * 4 + c.index)) Numero(v, c),
    ];
    final vitorias = [0.0, 0.0];
    for (var s = 0; s < amostras; s++) {
      livres.shuffle(random);
      var k = 0;
      final eu = maos[rival].copia();
      final outro = maos[jogador].copia();
      outro.numeros[0] = livres[k++];
      while (eu.numeros.length < 4) {
        eu.numeros.add(livres[k++]);
      }
      while (outro.numeros.length < 4) {
        outro.numeros.add(livres[k++]);
      }
      for (final a in Alvo.values) {
        final dEu = distancia(melhorConta(eu, a), a);
        final dOutro = distancia(melhorConta(outro, a), a);
        if (comparar(a, dEu, eu, dOutro, outro) > 0) vitorias[a.index]++;
      }
    }
    return [for (final v in vitorias) v / amostras];
  }

  /// Faz um lance de aposta do rival.
  void jogarRival() {
    assert(apostando && vez == rival);
    final chance = rivalForte
        ? chancesDoRival().reduce(max)
        : 0.25 + random.nextDouble() * 0.6;
    final pagarQuanto = paraPagar;
    final blefe = random.nextDouble() < 0.08;
    if ((chance > 0.72 || blefe) && maxAumento > 0 && pagarQuanto < 6) {
      final v = min(maxAumento, chance > 0.85 ? 5 : (chance > 0.78 ? 3 : 1));
      avisoRival = pagarQuanto > 0
          ? 'Rival pagou e aumentou $v.'
          : 'Rival apostou $v.';
      aumentar(v);
    } else if (pagarQuanto > 0 && chance < 0.3 + 0.03 * min(pagarQuanto, 8)) {
      avisoRival = 'Rival desistiu.';
      desistir();
    } else {
      avisoRival = pagarQuanto > 0 ? 'Rival pagou.' : 'Rival passou.';
      pagar();
    }
  }

  Declaracao declararRival() {
    final mao = maos[rival];
    final baixo = melhorConta(mao, Alvo.baixo);
    final alto = melhorConta(mao, Alvo.alto);
    final dBaixo = distancia(baixo, Alvo.baixo);
    final dAlto = distancia(alto, Alvo.alto);
    if (rivalForte && dBaixo < 0.11 && dAlto < 0.51) {
      return Declaracao(baixo: baixo, alto: alto);
    }
    final bool vaiBaixo;
    if (rivalForte) {
      final c = chancesDoRival(amostras: 50);
      vaiBaixo = c[0] >= c[1];
    } else {
      vaiBaixo = dBaixo <= dAlto;
    }
    return vaiBaixo ? Declaracao(baixo: baixo) : Declaracao(alto: alto);
  }

  /// Trava o lado (Baixo, Alto ou os dois): depois disto não dá para trocar.
  /// O rival declara agora, sem ver a escolha do jogador.
  void escolherLado(Set<Alvo> lados) {
    assert(fase == Fase.escolha && lados.isNotEmpty);
    meusLados = {...lados};
    declaracaoRival = declararRival();
    fase = Fase.completar;
  }

  /// O jogador não montou a conta do lado que escolheu: o rival leva o pote.
  void entregar() {
    assert(fase == Fase.completar);
    fichas[rival] += pote;
    resultado = 'Você não montou a conta. O rival levou ${fichasTxt(pote)}.';
    pote = 0;
    declaracaoRival = null;
    _fechar();
  }

  /// Confronto final, com a conta de cada lado travado em [escolherLado].
  void revelar(Declaracao minha) {
    assert(fase == Fase.completar);
    assert(Alvo.values.every((a) => minha.joga(a) == meusLados.contains(a)));
    final dele = declaracaoRival!;
    minhaDeclaracao = minha;
    final partes =
        repartir(pote, minha, maos[jogador], dele, maos[rival]);
    fichas[0] += partes[0];
    fichas[1] += partes[1];
    resultado = partes[0] > partes[1]
        ? 'Você levou ${fichasTxt(partes[0])} do pote.'
        : partes[0] < partes[1]
            ? 'O rival levou ${fichasTxt(partes[1])} do pote.'
            : 'O pote foi dividido: ${fichasTxt(partes[0])} para cada um.';
    for (final a in Alvo.values) {
      if (!minha.joga(a) && !dele.joga(a)) continue;
      vencedorDoLado[a] = !dele.joga(a)
          ? jogador
          : !minha.joga(a)
              ? rival
              : comparar(a, distancia(minha.conta(a), a), maos[jogador],
                          distancia(dele.conta(a), a), maos[rival]) >
                      0
                  ? jogador
                  : rival;
    }
    pote = 0;
    mostrouCartas = true;
    _fechar();
  }
}
