import 'package:flutter/material.dart';

import '../engine/equacao.dart';
import '../theme/app_colors.dart';
import '../widgets/equacao_cartas.dart';
import '../widgets/equacao_mesa.dart';
import '../widgets/perguntas_animadas.dart';

/// Tutorial: uma rodada de exemplo, um passo por vez.
class PassoMao {
  final String titulo;
  final String texto;
  final int pote, fichasVoce, fichasRival;

  /// Cartas na mesa: "o8" = 8 Ouro (o, p, b, k = preto); "?" = fechada.
  final List<String> voce, rival;
  final String opsVoce, opsRival;

  /// Neste passo o aluno monta a conta.
  final bool monta;

  /// false: passo só de texto, sem a mesa.
  final bool mesa;

  const PassoMao(this.titulo, this.texto,
      {this.pote = 0,
      this.fichasVoce = 20,
      this.fichasRival = 20,
      this.voce = const [],
      this.rival = const [],
      this.opsVoce = '+−÷',
      this.opsRival = '+−÷',
      this.monta = false,
      this.mesa = true});
}

const passosMao = <PassoMao>[
  PassoMao(
      'Antes de começar',
      'Vocês são dois, com 20 fichas cada. Cada um tem três operadores: +, − e '
          '÷. O objetivo é fazer uma conta que dê perto de 1 ou perto de 20.'),
  PassoMao(
      'Antes da 1ª mão: quem começa',
      'Cada um tira um número. Você tirou 8 e o rival, 5: o maior começa, então '
          'é você. Essas duas cartas ficam fora só da 1ª mão. O sorteio é só uma '
          'vez; nas mãos seguintes a vez de começar alterna.',
      voce: ['o8'], rival: ['p5']),
  PassoMao(
      '1. A entrada',
      'Para participar da mão, cada um coloca 1 ficha no pote. O pote é o '
          'prêmio.',
      pote: 2, fichasVoce: 19, fichasRival: 19),
  PassoMao(
      '2. A carta fechada',
      'Cada um recebe um número que só o dono vê. O seu é 4. Você não sabe o '
          'do rival (a carta de costas). Se saísse × ou √, voltaria para o '
          'baralho até vir um número.',
      pote: 2, fichasVoce: 19, fichasRival: 19, voce: ['b4'], rival: ['?']),
  PassoMao(
      '3. Primeira carta aberta',
      'Agora uma carta à vista para cada um: você recebe um 9 e o rival um 7.',
      pote: 2, fichasVoce: 19, fichasRival: 19,
      voce: ['b4', 'p9'], rival: ['?', 'o7']),
  PassoMao(
      '4. Saiu uma √',
      'A sua segunda carta aberta é uma √. Ela fica com você e vem um número a '
          'mais: um 2.',
      pote: 2, fichasVoce: 19, fichasRival: 19,
      voce: ['b4', 'p9', 'k2'], rival: ['?', 'o7'], opsVoce: '+−÷√'),
  PassoMao(
      '5. O rival tira um ×',
      'A segunda carta aberta dele é um ×. Ele é obrigado a ficar com ele e '
          'tirar o + ou o −. Tirou o −. Depois recebe um número: 5.',
      pote: 2, fichasVoce: 19, fichasRival: 19,
      voce: ['b4', 'p9', 'k2'], rival: ['?', 'o7', 'b5'],
      opsVoce: '+−÷√', opsRival: '+×÷'),
  PassoMao(
      '6. Primeira aposta',
      'Você começa. Pode passar ou apostar. Você aposta 2 e o rival paga 2 '
          '(se desistisse, você levaria o pote).',
      pote: 6, fichasVoce: 17, fichasRival: 17,
      voce: ['b4', 'p9', 'k2'], rival: ['?', 'o7', 'b5'],
      opsVoce: '+−÷√', opsRival: '+×÷'),
  PassoMao(
      '7. O quarto número',
      'Cada um recebe mais um número aberto: você um 10, o rival um 1. Agora '
          'todos têm quatro números.',
      pote: 6, fichasVoce: 17, fichasRival: 17,
      voce: ['b4', 'p9', 'k2', 'o10'], rival: ['?', 'o7', 'b5', 'k1'],
      opsVoce: '+−÷√', opsRival: '+×÷'),
  PassoMao(
      '8. Fazer a conta',
      'Você tem 90 segundos. Use os 4 números, os 3 operadores e a √. Toque nas cartas e tente chegar '
          'perto de 1; a lâmpada mostra a melhor. Na partida dá '
          'para escrever também a do 20 e, se o tempo acabar, você termina na '
          'revelação.',
      pote: 6, fichasVoce: 17, fichasRival: 17,
      rival: ['?', 'o7', 'b5', 'k1'], opsRival: '+×÷', monta: true),
  PassoMao(
      '8. Suas duas opções',
      '• Para o 1: 4 + 2 ÷ 9 − √10 = 1,06 (faltou 0,06).\n'
          '• Para o 20: 9 − √2 ÷ 4 + 10 = 18,65 (faltou 1,35).\n'
          'A do 1 está muito melhor.',
      pote: 6, fichasVoce: 17, fichasRival: 17,
      voce: ['b4', 'p9', 'k2', 'o10'], rival: ['?', 'o7', 'b5', 'k1'],
      opsVoce: '+−÷√', opsRival: '+×÷'),
  PassoMao(
      '9. Aposta final',
      'Com as contas prontas, mais uma volta de apostas. Sua conta do 1 é '
          'ótima: você aposta 3 e o rival paga.',
      pote: 12, fichasVoce: 14, fichasRival: 14,
      voce: ['b4', 'p9', 'k2', 'o10'], rival: ['?', 'o7', 'b5', 'k1'],
      opsVoce: '+−÷√', opsRival: '+×÷'),
  PassoMao(
      '10. Escolher o lado',
      'Cada um escolhe em segredo: Baixo (1), Alto (20) ou Os dois. Você escolhe '
          'Baixo e não pode mais trocar. "Os dois" seria arriscado: teria de vencer os dois lados.',
      pote: 12, fichasVoce: 14, fichasRival: 14,
      voce: ['b4', 'p9', 'k2', 'o10'], rival: ['?', 'o7', 'b5', 'k1'],
      opsVoce: '+−÷√', opsRival: '+×÷'),
  PassoMao(
      '11. Revelação',
      '• A fechada do rival era um 3. Ele foi de Alto: 3 × 7 + 1 ÷ 5 = 21,2. '
          'Lados diferentes: o pote de 12 é dividido, 6 para cada um.\n\n'
          '• Se ele também fosse de Baixo, o melhor dele seria 3,14 e você levaria '
          'as 12 fichas.',
      fichasVoce: 20, fichasRival: 20,
      voce: ['b4', 'p9', 'k2', 'o10'], rival: ['p3', 'o7', 'b5', 'k1'],
      opsVoce: '+−÷√', opsRival: '+×÷'),
  PassoMao(
      'Casos especiais',
      '• Pote ímpar: na divisão, a ficha que sobra é descartada.\n'
          '• Mesma distância: no Alto vence quem tem o maior número; no Baixo, '
          'o menor. Se o número for igual, decide a cor: Ouro > Prata > '
          'Bronze > Preto (no Baixo vale o contrário).\n'
          '• Não conseguiu montar a conta na revelação? Você pode entregar a '
          'mão, e o rival leva o pote.',
      mesa: false),
  PassoMao(
      'Pronto!',
      'Começa outra mão, do passo 1, com baralho novo. Quem ficar sem fichas '
          'perde a partida. Agora jogue no Fácil, com um rival mais leve.'),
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

  @override
  Widget build(BuildContext context) {
    final p = passosMao[_i];
    final ultimo = _i == passosMao.length - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Tutorial')),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(value: (_i + 1) / passosMao.length),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TrocaDePergunta(
                  chave: '$_i',
                  child: Column(
                    children: [
                      Text(p.titulo,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 23,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      for (final linha in p.texto.split('\n'))
                        if (linha.isNotEmpty) _linha(linha),
                      const SizedBox(height: 14),
                      if (p.mesa) MesaDeFeltro(children: [
                        ..._lugar('Rival', p.fichasRival, p.rival, p.opsRival,
                            rival: true),
                        PoteMesa(pote: p.pote),
                        if (p.monta)
                          PlacaJogador(nome: 'Você', fichas: p.fichasVoce)
                        else
                          ..._lugar('Você', p.fichasVoce, p.voce, p.opsVoce),
                      ]),
                      if (p.monta) const SizedBox(height: 10),
                      if (p.monta)
                        MontadorConta(
                          mao: Mao(
                            numeros: [
                              for (final s in ['b4', 'p9', 'k2', 'o10'])
                                cartaDoPasso(s)!,
                            ],
                            raizes: 1,
                          ),
                          alvoDica: Alvo.baixo,
                          onMudou: (_) {},
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  if (_i > 0) ...[
                    OutlinedButton(
                        onPressed: () => setState(() => _i--),
                        child: const Text('Anterior')),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: ultimo
                          ? () => Navigator.of(context).pop()
                          : () => setState(() => _i++),
                      child: Text(ultimo ? 'Concluir' : 'Próximo'),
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

  /// Frase centralizada; com "• " vira um item separado, com marcador.
  Widget _linha(String linha) {
    final item = linha.startsWith('• ');
    final estilo = TextStyle(color: AppColors.text, fontSize: 18, height: 1.4);
    if (!item) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(linha, textAlign: TextAlign.center, style: estilo),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•  ',
              style: estilo.copyWith(
                  color: AppColors.accent, fontWeight: FontWeight.w900)),
          Expanded(child: Text(linha.substring(2), style: estilo)),
        ],
      ),
    );
  }

  List<Widget> _lugar(String nome, int fichas, List<String> cartas, String ops,
          {bool rival = false}) =>
      [
        PlacaJogador(nome: nome, fichas: fichas, rival: rival),
        if (cartas.isNotEmpty || ops.isNotEmpty) const SizedBox(height: 8),
        CartasNaMesa(
          numeros: [
            for (final s in cartas)
              s == '?'
                  ? const CartaEq.verso(largura: larguraNumero)
                  : CartaEq.numero(cartaDoPasso(s)!, largura: larguraNumero),
          ],
          operadores: [
            for (final o in ops.split(''))
              CartaEq.operador(o, largura: larguraOperador),
          ],
        ),
      ];
}
