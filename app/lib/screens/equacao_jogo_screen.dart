import 'dart:async';

import 'package:flutter/material.dart';

import '../engine/equacao.dart';
import '../engine/equacao_partida.dart';
import '../theme/app_colors.dart';
import '../widgets/equacao_cartas.dart';

/// Mesa do Equation HL: você contra o rival.
class EquacaoJogoScreen extends StatefulWidget {
  /// Partida pronta (testes); null = começa uma nova.
  final Partida? partida;

  const EquacaoJogoScreen({super.key, this.partida});

  @override
  State<EquacaoJogoScreen> createState() => _EquacaoJogoScreenState();
}

/// O que o jogador vai disputar.
enum _Lado { baixo, alto, osDois }

class _EquacaoJogoScreenState extends State<EquacaoJogoScreen> {
  late Partida p;
  Timer? _espera;
  _Lado _lado = _Lado.baixo;
  Conta? _conta;

  /// Em "Os dois": a conta do 1 já confirmada, enquanto monta a do 20.
  Conta? _contaBaixa;

  @override
  void initState() {
    super.initState();
    p = widget.partida ?? (Partida()..novaRodada());
    _agendarRival();
  }

  @override
  void dispose() {
    _espera?.cancel();
    super.dispose();
  }

  void _agir(VoidCallback f) {
    setState(f);
    _agendarRival();
  }

  void _agendarRival() {
    _espera?.cancel();
    if (!p.apostando || p.vez != rival) return;
    _espera = Timer(const Duration(milliseconds: 800), () {
      if (mounted) _agir(p.jogarRival);
    });
  }

  void _proximaRodada() => _agir(() {
        _conta = null;
        _contaBaixa = null;
        _lado = _Lado.baixo;
        p.novaRodada();
      });

  void _novaPartida({required bool forte}) => _agir(() {
        _conta = null;
        _contaBaixa = null;
        _lado = _Lado.baixo;
        p = Partida(rivalForte: forte)..novaRodada();
      });

  void _confirmarConta() {
    final c = _conta!;
    if (_lado == _Lado.osDois && _contaBaixa == null) {
      setState(() {
        _contaBaixa = c;
        _conta = null;
      });
      return;
    }
    _agir(() => p.revelar(switch (_lado) {
          _Lado.baixo => Declaracao(baixo: c),
          _Lado.alto => Declaracao(alto: c),
          _Lado.osDois => Declaracao(baixo: _contaBaixa, alto: c),
        }));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Equation HL'),
        actions: [
          PopupMenuButton<bool>(
            icon: const Icon(Icons.restart_alt),
            tooltip: 'Nova partida',
            onSelected: (forte) => _novaPartida(forte: forte),
            itemBuilder: (_) => const [
              PopupMenuItem(value: false, child: Text('Nova partida · Fácil')),
              PopupMenuItem(value: true, child: Text('Nova partida · Difícil')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
          child: Column(
            children: [
              _lugar('Rival · ${p.rivalForte ? 'Difícil' : 'Fácil'}', rival),
              const SizedBox(height: 8),
              _mesa(),
              const SizedBox(height: 8),
              _lugar('Você', jogador),
              const SizedBox(height: 10),
              ..._acoes(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lugar(String nome, int quem) {
    final m = p.maos[quem];
    final esconde = quem == rival && !p.mostrouCartas;
    final decl = p.fase != Fase.fim
        ? null
        : (quem == rival ? p.declaracaoRival : p.minhaDeclaracao);
    return Column(
      children: [
        Text('$nome  ·  ${p.fichas[quem]} fichas',
            style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
                fontSize: 13)),
        // suas cartas aparecem no montador na hora da conta
        if (!(quem == jogador && p.fase == Fase.contas)) ...[
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                for (var i = 0; i < m.numeros.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: i == 0 && esconde
                        ? const CartaEq.verso(largura: 36)
                        : CartaEq.numero(m.numeros[i], largura: 36),
                  ),
                const SizedBox(width: 10),
                for (final op in m.ops)
                  Padding(
                    padding: const EdgeInsets.only(right: 3),
                    child: CartaEq.operador(op.simbolo, largura: 28),
                  ),
                for (var i = 0; i < m.raizes; i++)
                  const Padding(
                    padding: EdgeInsets.only(right: 3),
                    child: CartaEq.operador('√', largura: 28),
                  ),
              ],
            ),
          ),
          if (quem == jogador && p.fase != Fase.fim)
            Text('a 1ª carta é fechada: o rival não vê',
                style: TextStyle(color: AppColors.faint, fontSize: 11)),
        ],
        if (decl != null)
          for (final a in Alvo.values)
            if (decl.joga(a))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${a.nome}: ${decl.conta(a)} = ${formatar(decl.conta(a)!.resultado)}',
                  style: TextStyle(color: AppColors.dim, fontSize: 13),
                ),
              ),
      ],
    );
  }

  Widget _mesa() {
    final texto = p.fase == Fase.fim ? p.resultado : p.avisoRival;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0F5C55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text('Rodada ${p.rodada}  ·  Pote: ${p.pote}',
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15)),
          if (texto.isNotEmpty)
            Text(texto,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      ),
    );
  }

  List<Widget> _acoes() {
    if (p.vezesPendente) return _escolhaDoVezes();
    switch (p.fase) {
      case Fase.aposta1:
      case Fase.aposta2:
        return _apostas();
      case Fase.contas:
        return _contas();
      case Fase.fim:
        return [
          if (p.acabou) ...[
            Text(
              p.fichas[jogador] > 0
                  ? 'Você ganhou a partida!'
                  : 'O rival ganhou a partida.',
              style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 18,
                  fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => _novaPartida(forte: p.rivalForte),
              child: const Text('Jogar de novo'),
            ),
          ] else
            FilledButton(
              onPressed: _proximaRodada,
              child: const Text('Próxima rodada'),
            ),
        ];
    }
  }

  Widget _titulo(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.dim, fontSize: 13)),
      );

  List<Widget> _escolhaDoVezes() => [
        _titulo('Saiu um × para você. Ele entra no lugar de um operador '
            '(o ÷ não sai). Depois vem mais um número.'),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final op in p.maos[jogador].descartesDeVezes)
              OutlinedButton(
                onPressed: () => _agir(() => p.escolherDescarte(op)),
                child: Text(
                    op == null ? 'Recusar o ×' : 'Trocar o ${op.simbolo}'),
              ),
          ],
        ),
      ];

  List<Widget> _apostas() {
    if (p.vez != jogador) return [_titulo('O rival está pensando…')];
    final pagar = p.paraPagar;
    final maximo = p.maxAumento;
    final valores = {
      for (final v in [1, 3, 5])
        if (v < maximo) v,
      if (maximo > 0) maximo,
    };
    return [
      _titulo(pagar > 0
          ? 'O rival apostou. Para continuar, pague $pagar.'
          : 'Sua vez de apostar.'),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        alignment: WrapAlignment.center,
        children: [
          FilledButton(
            onPressed: () => _agir(p.pagar),
            child: Text(pagar > 0 ? 'Pagar $pagar' : 'Passar'),
          ),
          if (pagar > 0)
            OutlinedButton(
              onPressed: () => _agir(p.desistir),
              child: const Text('Desistir'),
            ),
          for (final v in valores)
            OutlinedButton(
              onPressed: () => _agir(() => p.aumentar(v)),
              child: Text(v == maximo ? 'Tudo (+$v)' : '+$v'),
            ),
        ],
      ),
    ];
  }

  List<Widget> _contas() {
    final segunda = _lado == _Lado.osDois && _contaBaixa != null;
    final alvo = _lado == _Lado.alto || segunda ? Alvo.alto : Alvo.baixo;
    return [
      SegmentedButton<_Lado>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: _Lado.baixo, label: Text('Baixo (1)')),
          ButtonSegment(value: _Lado.alto, label: Text('Alto (20)')),
          ButtonSegment(value: _Lado.osDois, label: Text('Os dois')),
        ],
        selected: {_lado},
        onSelectionChanged: (s) => setState(() {
          _lado = s.first;
          _contaBaixa = null;
        }),
      ),
      const SizedBox(height: 8),
      if (_lado == _Lado.osDois)
        _titulo(segunda
            ? 'Agora a conta mais perto de 20. Precisa ganhar os dois lados!'
            : 'Primeiro a conta mais perto de 1. Precisa ganhar os dois lados!'),
      MontadorConta(
        key: ValueKey('${p.rodada}-$segunda'),
        mao: p.maos[jogador],
        alvoDica: alvo,
        onMudou: (c) => setState(() => _conta = c),
      ),
      FilledButton(
        onPressed: _conta?.resultado == null ? null : _confirmarConta,
        child: Text(_lado == _Lado.osDois && !segunda
            ? 'Guardar a conta do 1'
            : 'Mostrar as cartas'),
      ),
    ];
  }
}
