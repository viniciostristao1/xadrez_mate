import 'dart:async';

import 'package:flutter/material.dart';

import '../engine/equacao.dart';
import '../engine/equacao_partida.dart';
import '../theme/app_colors.dart';
import '../widgets/equacao_cartas.dart';
import '../widgets/perguntas_animadas.dart';

/// Mesa do Equation HL: você contra o rival.
class EquacaoJogoScreen extends StatefulWidget {
  /// Partida pronta (testes); null = começa uma nova.
  final Partida? partida;

  const EquacaoJogoScreen({super.key, this.partida});

  @override
  State<EquacaoJogoScreen> createState() => _EquacaoJogoScreenState();
}

/// Tempo para escrever as contas, como no programa.
const segundosDaConta = 90;

class _EquacaoJogoScreenState extends State<EquacaoJogoScreen> {
  late Partida p;
  Timer? _espera;
  Alvo _alvo = Alvo.baixo;
  final _rascunho = <Alvo, Conta?>{};
  Timer? _relogio;
  int _restam = segundosDaConta;
  int _aposta = 1;

  @override
  void initState() {
    super.initState();
    p = widget.partida ?? (Partida()..novaRodada());
    _agendarRival();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _relogio?.cancel();
    super.dispose();
  }

  void _agir(VoidCallback f) {
    setState(f);
    _agendarRival();
  }

  void _acertarRelogio() {
    final corre = p.fase == Fase.contas && !p.vezesPendente;
    if (!corre) {
      _relogio?.cancel();
      _relogio = null;
    } else if (_relogio == null) {
      _restam = segundosDaConta;
      _relogio = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _restam--);
        if (_restam <= 0) _guardar();
      });
    }
  }

  void _limparContas() {
    _relogio?.cancel();
    _relogio = null;
    _rascunho.clear();
    _alvo = Alvo.baixo;
    _aposta = 1;
  }

  /// Só valem contas completas e sem divisão por zero.
  Conta? _valida(Alvo a) =>
      _rascunho[a]?.resultado == null ? null : _rascunho[a];

  void _guardar() => _agir(() => p.guardarContas(
      Declaracao(baixo: _valida(Alvo.baixo), alto: _valida(Alvo.alto))));

  void _agendarRival() {
    _acertarRelogio();
    _espera?.cancel();
    if (!p.apostando || p.vez != rival) return;
    _espera = Timer(const Duration(milliseconds: 800), () {
      if (mounted) _agir(p.jogarRival);
    });
  }

  void _proximaRodada() => _agir(() {
        _limparContas();
        p.novaRodada();
      });

  void _novaPartida({required bool forte}) => _agir(() {
        _limparContas();
        p = Partida(rivalForte: forte)..novaRodada();
      });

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
              _etapas(),
              const SizedBox(height: 8),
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

  static const _nomesEtapas = [
    'Cartas',
    'Primeira aposta',
    'Quarto número e contas',
    'Aposta final',
    'Escolha do lado',
    'Revelação',
  ];

  Widget _etapas() {
    final i = p.vezesPendente
        ? (p.fase == Fase.contas ? 2 : 0)
        : const [1, 2, 3, 4, 5][p.fase.index];
    return Column(
      children: [
        ProgressoPerguntas(passo: i, total: _nomesEtapas.length),
        const SizedBox(height: 4),
        Text('Etapa ${i + 1} de 6 · ${_nomesEtapas[i]}',
            style: TextStyle(
                color: AppColors.dim,
                fontSize: 12,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  /// Na revelação, a distância de cada um em cada lado disputado.
  List<String> _explicacao() {
    final eu = p.minhaDeclaracao, dele = p.declaracaoRival;
    if (p.fase != Fase.fim || eu == null || dele == null) return const [];
    String d(Declaracao x, Alvo a) =>
        x.joga(a) ? 'a ${formatar(distancia(x.conta(a), a))}' : 'não foi';
    return [
      for (final a in Alvo.values)
        if (eu.joga(a) || dele.joga(a))
          '${a.nome} (${formatar(a.valor)}): você ${d(eu, a)} · rival ${d(dele, a)}',
    ];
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
        if (quem == jogador &&
            (p.fase == Fase.aposta2 || p.fase == Fase.escolha))
          for (final a in Alvo.values)
            if (p.minhasContas!.joga(a))
              _linhaConta('Conta do ${a == Alvo.baixo ? 1 : 20}',
                  p.minhasContas!.conta(a)!),
        if (decl != null)
          for (final a in Alvo.values)
            if (decl.joga(a)) _linhaConta(a.nome, decl.conta(a)!),
      ],
    );
  }

  Widget _linhaConta(String rotulo, Conta c) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          '$rotulo: $c = ${formatar(c.resultado)}',
          style: TextStyle(color: AppColors.dim, fontSize: 13),
        ),
      );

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
          if (p.fase == Fase.aposta1)
            Text(
                '${p.rodada == 1 ? 'Sorteio: você ${p.ordem[jogador].valor} ${p.ordem[jogador].cor.nome}'
                    ' × rival ${p.ordem[rival].valor} ${p.ordem[rival].cor.nome}. ' : ''}'
                '${p.quemComeca == jogador ? 'Você começa.' : 'O rival começa.'}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          for (final l in _explicacao())
            Text(l,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 12.5)),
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
      case Fase.escolha:
        return _escolha();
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
        _titulo('Saiu um × para você. Ele é obrigatório: escolha o que sai '
            '(o ÷ não sai). Depois vem mais um número.'),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final op in p.maos[jogador].descartesDeVezes)
              OutlinedButton(
                onPressed: () => _agir(() => p.escolherDescarte(op)),
                child: Text(op == null
                    ? 'Trocar o × antigo'
                    : 'Trocar o ${op.simbolo}'),
              ),
          ],
        ),
      ];

  List<Widget> _apostas() {
    if (p.vez != jogador) return [_titulo('O rival está pensando…')];
    final pagar = p.paraPagar;
    final maximo = p.maxAumento;
    final valor = maximo > 0 ? _aposta.clamp(1, maximo) : 0;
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
        ],
      ),
      if (maximo > 0) ...[
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Menos',
              onPressed: valor > 1
                  ? () => setState(() => _aposta = valor - 1)
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            OutlinedButton(
              onPressed: () => _agir(() => p.aumentar(valor)),
              child: Text(pagar > 0 ? 'Aumentar $valor' : 'Apostar $valor'),
            ),
            IconButton(
              tooltip: 'Mais',
              onPressed: valor < maximo
                  ? () => setState(() => _aposta = valor + 1)
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
            TextButton(
              onPressed: () => setState(() => _aposta = maximo),
              child: const Text('Máx.'),
            ),
          ],
        )),
      ],
    ];
  }

  List<Widget> _contas() {
    final pronta = _valida(Alvo.baixo) != null || _valida(Alvo.alto) != null;
    String aba(Alvo a) =>
        'Conta do ${a == Alvo.baixo ? 1 : 20}${_valida(a) != null ? ' ✓' : ''}';
    return [
      _titulo('Escreva a conta do 1, a do 20 ou as duas. Depois vem a aposta '
          'final e só então você escolhe o lado.'),
      if (_relogio != null)
        Text('⏱ $_restam s',
            style: TextStyle(
                color: _restam <= 15 ? AppColors.danger : AppColors.accent,
                fontWeight: FontWeight.w900,
                fontSize: 16)),
      const SizedBox(height: 4),
      SegmentedButton<Alvo>(
        showSelectedIcon: false,
        segments: [
          for (final a in Alvo.values)
            ButtonSegment(value: a, label: Text(aba(a))),
        ],
        selected: {_alvo},
        onSelectionChanged: (s) => setState(() => _alvo = s.first),
      ),
      const SizedBox(height: 8),
      IndexedStack(
        index: _alvo.index,
        children: [
          for (final a in Alvo.values)
            MontadorConta(
              key: ValueKey('${p.rodada}-${a.name}'),
              mao: p.maos[jogador],
              alvoDica: a,
              onMudou: (c) => setState(() => _rascunho[a] = c),
            ),
        ],
      ),
      FilledButton(
        onPressed: pronta ? _guardar : null,
        child: const Text('Ir para a aposta final'),
      ),
    ];
  }

  List<Widget> _escolha() {
    final c = p.minhasContas!;
    Widget botao(String rotulo, Declaracao d) => FilledButton(
          onPressed: () => _agir(() => p.revelar(d)),
          child: Text(rotulo),
        );
    return [
      _titulo('Apostas encerradas. Escolha o lado; as cartas aparecem juntas.'),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children: [
          if (c.baixo != null) botao('Baixo (1)', Declaracao(baixo: c.baixo)),
          if (c.alto != null) botao('Alto (20)', Declaracao(alto: c.alto)),
          if (c.osDois) botao('Os dois', c),
        ],
      ),
    ];
  }
}
