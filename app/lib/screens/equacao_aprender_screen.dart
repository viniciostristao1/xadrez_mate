import 'package:flutter/material.dart';

import '../engine/equacao.dart';
import '../theme/app_colors.dart';
import '../widgets/equacao_cartas.dart';
import '../widgets/perguntas_animadas.dart';

/// Uma lição: texto, um exemplo em cartas e, às vezes, um exercício.
class LicaoEq {
  final String titulo;
  final String texto;

  /// Exemplo pronto (conta mostrada em cartas).
  final Conta? exemplo;

  /// Exercício: montar, com [mao], a conta mais perto de [alvo].
  final Mao Function()? mao;
  final Alvo? alvo;

  const LicaoEq(this.titulo, this.texto, {this.exemplo, this.mao, this.alvo});
}

Numero _n(int v, [CorCarta c = CorCarta.prata]) => Numero(v, c);

final licoesEquacao = <LicaoEq>[
  const LicaoEq(
    'O objetivo',
    'É um pôquer de contas. Com as suas cartas você monta uma conta e tenta '
        'chegar o mais perto possível de 1 (Baixo) ou de 20 (Alto). '
        'Quem chegar mais perto leva as fichas do pote.',
  ),
  const LicaoEq(
    'As suas cartas',
    'Você começa com os operadores +, − e ÷. Recebe um número fechado (só você '
        'vê) e dois abertos, e depois um quarto número. Os números vão de 0 a '
        '10. Na conta entram TODAS as cartas: 4 números e 3 operadores.',
  ),
  LicaoEq(
    'A ordem da conta',
    'Vale a matemática normal: primeiro × e ÷, depois + e −. Neste exemplo, '
        '5 ÷ 10 = 0,5 é feito antes; depois 2 − 0,5 + 0 = 1,5. Ficou a 0,5 do 1.',
    exemplo: Conta(
      [Termo(_n(2)), Termo(_n(5)), Termo(_n(10)), Termo(_n(0))],
      const [Op.menos, Op.dividir, Op.mais],
    ),
  ),
  LicaoEq(
    'Pratique: perto de 20',
    'Monte a conta que chega mais perto de 20. Toque nos números e '
        'operadores, um de cada vez. A lâmpada mostra a melhor.',
    mao: () => Mao(numeros: [_n(10), _n(9), _n(1), _n(8)]),
    alvo: Alvo.alto,
  ),
  LicaoEq(
    'A carta √',
    'Se vier uma √, você fica com ela e ainda recebe um número. Ela vale para '
        'um número só (√9 = 3), cada número aceita uma só, e é obrigatório '
        'usar. Toque na √ e depois no número.',
    mao: () => Mao(numeros: [_n(9), _n(4), _n(8), _n(8)], raizes: 1),
    alvo: Alvo.baixo,
  ),
  LicaoEq(
    'A carta ×',
    'Se vier um ×, ele é obrigatório: troca o + ou o − por ele (ou um × que '
        'você já tenha). O ÷ nunca sai. Depois vem mais um número. Aqui o − '
        'saiu: monte perto de 20.',
    mao: () => Mao(
        numeros: [_n(4), _n(8), _n(7), _n(2)],
        ops: [Op.mais, Op.dividir, Op.vezes]),
    alvo: Alvo.alto,
  ),
  const LicaoEq(
    'As apostas',
    'Um sorteio antes da 1ª mão diz quem começa; depois alterna. '
        'Cada mão custa 1 ficha de entrada. Há uma volta de apostas antes do 4º '
        'número e outra depois de escritas as contas. Você pode passar, '
        'apostar, pagar, aumentar ou desistir. Ninguém aposta mais do que o '
        'outro tem. Há 90 segundos para escrever as contas; '
        'quem não terminar completa na revelação.',
  ),
  const LicaoEq(
    'Baixo, Alto ou Os dois',
    'Depois da aposta final você escolhe o lado sem saber o do rival, e '
        'não pode mais trocar. Lados '
        'diferentes: o pote é dividido. Mesmo lado: o mais perto leva tudo. '
        '"Os dois" usa as duas contas e precisa vencer os dois lados, senão '
        'perde o pote.',
  ),
  const LicaoEq(
    'Empate',
    'Se as distâncias forem iguais: no Alto ganha quem tem o número mais alto; '
        'no Baixo, quem tem o número mais baixo. Se os números também forem '
        'iguais, decide a cor: Ouro > Prata > Bronze > Preto (no Baixo vale o '
        'contrário). O símbolo no centro da carta mostra a cor: ◆ Ouro, ● Prata, ▲ Bronze, ■ Preto.',
  ),
];

class EquacaoAprenderScreen extends StatefulWidget {
  const EquacaoAprenderScreen({super.key});

  @override
  State<EquacaoAprenderScreen> createState() => _EquacaoAprenderScreenState();
}

class _EquacaoAprenderScreenState extends State<EquacaoAprenderScreen> {
  int _i = 0;
  Conta? _conta;

  void _ir(int i) => setState(() {
        _i = i;
        _conta = null;
      });

  @override
  Widget build(BuildContext context) {
    final l = licoesEquacao[_i];
    final ultima = _i == licoesEquacao.length - 1;
    Mao? mao;
    var acertou = false;
    if (l.mao != null) {
      mao = l.mao!();
      final melhor = distancia(melhorConta(mao, l.alvo!), l.alvo!);
      acertou = _conta != null && distancia(_conta, l.alvo!) <= melhor + 1e-9;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Aprender o Equation HL')),
      body: SafeArea(
        child: Column(
          children: [
            ProgressoPerguntas(passo: _i, total: licoesEquacao.length),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: TrocaDePergunta(
                  chave: '$_i',
                  child: Column(
                    children: [
                      Text(l.titulo,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 20,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 10),
                      Text(l.texto,
                          style: TextStyle(
                              color: AppColors.text,
                              fontSize: 15,
                              height: 1.4)),
                      const SizedBox(height: 14),
                      if (l.exemplo != null) _exemplo(l.exemplo!),
                      if (mao != null) ...[
                        MontadorConta(
                          key: ValueKey('licao$_i'),
                          mao: mao,
                          alvoDica: l.alvo,
                          onMudou: (c) => setState(() => _conta = c),
                        ),
                        if (_conta != null)
                          Text(
                            acertou
                                ? '✓ Essa é a melhor conta!'
                                : 'Dá para chegar mais perto de ${formatar(l.alvo!.valor)}.',
                            style: TextStyle(
                                color: acertou ? AppColors.ok : AppColors.dim,
                                fontWeight: FontWeight.w800),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Row(
                children: [
                  if (_i > 0) ...[
                    OutlinedButton(
                        onPressed: () => _ir(_i - 1),
                        child: const Text('Anterior')),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: ultima
                          ? () => Navigator.of(context).pop()
                          : () => _ir(_i + 1),
                      child: Text(ultima ? 'Concluir' : 'Próxima'),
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

  Widget _exemplo(Conta c) => Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                for (var i = 0; i < c.termos.length; i++) ...[
                  CartaEq.numero(c.termos[i].numero,
                      raizes: c.termos[i].raizes),
                  const SizedBox(width: 4),
                  if (i < c.ops.length) ...[
                    CartaEq.operador(c.ops[i].simbolo),
                    const SizedBox(width: 4),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text('= ${formatar(c.resultado)}',
              style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 24,
                  fontWeight: FontWeight.w900)),
        ],
      );
}
