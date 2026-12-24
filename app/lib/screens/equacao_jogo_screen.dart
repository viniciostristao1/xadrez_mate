import 'dart:async';

import 'package:flutter/material.dart';

import '../engine/equacao.dart';
import '../engine/equacao_partida.dart';
import '../theme/app_colors.dart';
import '../widgets/equacao_cartas.dart';
import '../widgets/equacao_mesa.dart';
import '../widgets/equacao_rascunho.dart';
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

  /// Contas deixadas pela metade quando o tempo acabou.
  final _montagens = <Alvo, Montagem>{};
  Timer? _relogio;
  bool _pausado = false; // rascunho aberto: o relógio espera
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
        if (!mounted || _pausado) return;
        setState(() => _restam--);
        if (_restam <= 0) _guardar();
      });
    }
  }

  void _limparContas() {
    _relogio?.cancel();
    _relogio = null;
    _rascunho.clear();
    _montagens.clear();
    _alvo = Alvo.baixo;
    _aposta = 1;
  }

  /// Só valem contas completas e sem divisão por zero.
  Conta? _valida(Alvo a) =>
      _rascunho[a]?.resultado == null ? null : _rascunho[a];

  void _guardar() => _agir(() {
        // o montador sai da tela durante a aposta: guarda o que já foi montado
        for (final a in Alvo.values) {
          final m = _chavesMontador[a]?.currentState;
          if (m != null && !m.vazio) _montagens[a] = m.montagem;
        }
        p.guardarContas(Declaracao(
            baixo: _valida(Alvo.baixo), alto: _valida(Alvo.alto)));
      });

  /// Lados escolhidos que ainda estão sem conta.
  List<Alvo> get _faltam =>
      [
        for (final a in Alvo.values)
          if (p.meusLados.contains(a) && _valida(a) == null) a
      ];

  void _escolherLado(Set<Alvo> lados) => _agir(() {
        p.escolherLado(lados);
        if (_faltam.isEmpty) {
          _revelar();
        } else {
          _abrirMontador(_faltam.first);
        }
      });

  void _revelar() => p.revelar(Declaracao(
        baixo: p.meusLados.contains(Alvo.baixo) ? _valida(Alvo.baixo) : null,
        alto: p.meusLados.contains(Alvo.alto) ? _valida(Alvo.alto) : null,
      ));

  /// Lado cuja conta está sendo terminada na revelação.
  Alvo _ladoAberto = Alvo.baixo;

  /// Abre o montador do lado [a] com o que já havia nele ou, se estava vazio,
  /// com as cartas do outro (como ao trocar de aba).
  void _abrirMontador(Alvo a) {
    _ladoAberto = a;
    _chaveCompletar = GlobalKey<MontadorContaState>();
    _montagens[a] ??= _montagens[a == Alvo.baixo ? Alvo.alto : Alvo.baixo] ??
        (termos: [], ops: [], raizesArmadas: 0);
    _rascunho[a] = contaDe(_montagens[a]!, p.maos[jogador]);
  }

  /// Terminou a conta de [_ladoAberto]: vai para a outra que falta ou revela.
  void _mostrarConta() => _agir(() {
        final m = _chaveCompletar.currentState;
        if (m != null) _montagens[_ladoAberto] = m.montagem;
        if (_faltam.isEmpty) {
          _revelar();
        } else {
          _abrirMontador(_faltam.first);
        }
      });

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
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                child: Column(
                  children: [
                    _etapas(),
                    _historico(),
                    const SizedBox(height: 8),
                    if (p.fase == Fase.fim) _veredito(),
                    MesaDeFeltro(children: [
                      _lugar('Rival · ${p.rivalForte ? 'Difícil' : 'Fácil'}',
                          rival),
                      _mesa(),
                      _lugar('Você', jogador),
                    ]),
                    // o montador de contas é alto: rola junto com a mesa
                    if (_montando) ...[const SizedBox(height: 10), ..._acoes()],
                  ],
                ),
              ),
            ),
            // apostas e escolha ficam sempre à vista
            if (!_montando)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                child: Column(children: _acoes()),
              ),
          ],
        ),
      ),
    );
  }

  bool get _montando =>
      p.fase == Fase.completar || p.fase == Fase.contas && !p.vezesPendente;

  static const _nomesEtapas = [
    'Cartas',
    'Primeira aposta',
    'Quarto número e contas',
    'Aposta final',
    'Escolha do lado',
    'Revelação',
  ];

  Widget _etapas() {
    // quem desiste encerra a mão ali: a barra para na etapa em que foi
    final fase = p.desistenciaEm ?? p.fase;
    final i = p.vezesPendente
        ? (p.fase == Fase.contas ? 2 : 0)
        : const [1, 2, 3, 4, 5, 5][fase.index];
    return Column(
      children: [
        ProgressoPerguntas(passo: i, total: _nomesEtapas.length),
        const SizedBox(height: 4),
        Text(
            p.desistenciaEm != null
                ? 'Rodada ${p.rodada} · Acabou na etapa ${i + 1} de 6 · Desistência'
                : 'Rodada ${p.rodada} · Etapa ${i + 1} de 6 · ${_nomesEtapas[i]}',
            style: TextStyle(
                color: AppColors.dim,
                fontSize: 12,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  /// Na revelação, a distância de cada um em cada lado, com ✓ em quem venceu.
  List<String> _explicacao() {
    final eu = p.minhaDeclaracao, dele = p.declaracaoRival;
    if (p.fase != Fase.fim || eu == null || dele == null) return const [];
    String d(Declaracao x, Alvo a, int quem) => x.joga(a)
        ? 'a ${formatar(distancia(x.conta(a), a))}'
            '${p.vencedorDoLado[a] == quem ? ' ✓' : ''}'
        : 'não foi';
    return [
      for (final a in Alvo.values)
        if (eu.joga(a) || dele.joga(a))
          '${a.nome} (${formatar(a.valor)}): você ${d(eu, a, jogador)}'
              ' · rival ${d(dele, a, rival)}',
    ];
  }

  /// Aviso grande de quem ganhou a rodada e quanto.
  Widget _veredito() {
    final s = p.saldoDaRodada;
    final cor = s > 0
        ? const Color(0xFF2E9E5B)
        : s < 0
            ? const Color(0xFFC94452)
            : const Color(0xFFC9971B);
    // lados diferentes: cada um venceu o seu e o pote é dividido
    final v = p.vencedorDoLado;
    final cadaUmSeu = s == 0 && v.length == 2 && v.values.toSet().length == 2;
    final titulo = s > 0
        ? 'Você ganhou a rodada ${p.rodada}!'
        : s < 0
            ? 'O rival ganhou a rodada ${p.rodada}'
            : cadaUmSeu
                ? 'Cada um ganhou o seu lado'
                : 'Rodada ${p.rodada} empatada';
    final saldo = s > 0
        ? '+${fichasTxt(s)} para você'
        : s < 0
            ? '−${fichasTxt(-s)} para você'
            : 'você não ganha nem perde fichas';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cor, width: 2),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                    s > 0
                        ? Icons.emoji_events
                        : s < 0
                            ? Icons.close_rounded
                            : Icons.balance,
                    color: cor,
                    size: 28),
                const SizedBox(width: 8),
                Text(titulo,
                    style: TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(saldo,
              style: TextStyle(
                  color: cor, fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          if (cadaUmSeu)
            Text(
                'Você venceu o ${v.entries.firstWhere((e) => e.value == jogador).key.nome} '
                'e o rival venceu o ${v.entries.firstWhere((e) => e.value == rival).key.nome}. '
                'Lados diferentes não competem entre si, então o pote é dividido.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.dim, fontSize: 13)),
          Text(p.resultado,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.dim, fontSize: 13)),
        ],
      ),
    );
  }

  /// Fichas ganhas (+) ou perdidas (−) em cada rodada já jogada.
  Widget _historico() {
    final h = p.historico;
    if (h.isEmpty) return const SizedBox.shrink();
    final ultimas = h.length > 8 ? h.sublist(h.length - 8) : h;
    final primeira = h.length - ultimas.length + 1;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Rodadas  ',
                style: TextStyle(color: AppColors.dim, fontSize: 12.5)),
            for (var i = 0; i < ultimas.length; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: (ultimas[i] > 0
                          ? const Color(0xFF2E9E5B)
                          : ultimas[i] < 0
                              ? const Color(0xFFC94452)
                              : const Color(0xFF8A8F9C))
                      .withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                    '${primeira + i}: ${ultimas[i] > 0 ? '+' : ultimas[i] < 0 ? '−' : ''}${ultimas[i].abs()}',
                    style: TextStyle(
                        color: AppColors.text,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800)),
              ),
          ],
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
        PlacaJogador(nome: nome, fichas: p.fichas[quem], rival: quem == rival),
        // suas cartas aparecem no montador na hora da conta
        if (!(quem == jogador &&
            (p.fase == Fase.contas || p.fase == Fase.completar))) ...[
          const SizedBox(height: 8),
          CartasNaMesa(
            numeros: [
              for (var i = 0; i < m.numeros.length; i++)
                i == 0 && esconde
                    ? const CartaEq.verso(largura: larguraNumero)
                    : CartaEq.numero(m.numeros[i], largura: larguraNumero),
            ],
            operadores: [
              for (final op in m.ops)
                CartaEq.operador(op.simbolo, largura: larguraOperador),
              for (var i = 0; i < m.raizes; i++)
                const CartaEq.operador('√', largura: larguraOperador),
            ],
          ),
          if (quem == jogador && p.fase != Fase.fim)
            Text('a 1ª carta é fechada: o rival não vê',
                style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ],
        if (quem == jogador &&
            (p.fase == Fase.aposta2 || p.fase == Fase.escolha))
          for (final a in Alvo.values)
            if (p.minhasContas!.joga(a))
              _linhaConta('Conta do ${a == Alvo.baixo ? 1 : 20}',
                  p.minhasContas!.conta(a)!)
            else if (a == Alvo.baixo && !p.minhasContas!.joga(Alvo.alto))
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Sem conta ainda: termine na revelação.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 14)),
              ),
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
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
      );

  Widget _mesa() {
    final aviso = p.fase == Fase.fim ? '' : p.avisoRival;
    // na hora das contas, o aviso ainda é o da primeira aposta
    final texto = aviso.isNotEmpty && p.fase == Fase.contas
        ? 'Primeira aposta: ${aviso.replaceFirst('Rival', 'o rival')}'
        : aviso;
    return PoteMesa(
      pote: p.pote,
      avisos: [
        if (p.fase == Fase.aposta1)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                  '${p.rodada == 1 ? 'Sorteio: você ${p.ordem[jogador].valor} ${p.ordem[jogador].cor.nome}'
                      ' × rival ${p.ordem[rival].valor} ${p.ordem[rival].cor.nome} · ' : ''}'
                  '${p.quemComeca == jogador ? 'Você começa.' : 'O rival começa.'}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ),
          ),
          for (final l in _explicacao())
            Text(l,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 12.5)),
          if (texto.isNotEmpty)
            Text(texto,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
      ],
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
      case Fase.completar:
        return _completar();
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

  Widget _passoRedondo(IconData icone, String dica, VoidCallback? onTap) =>
      Material(
        color: Colors.transparent,
        shape: CircleBorder(
            side: BorderSide(
                color: onTap == null ? AppColors.border : AppColors.dim,
                width: 2)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Tooltip(
            message: dica,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icone,
                  size: 26,
                  color: onTap == null ? AppColors.border : AppColors.text),
            ),
          ),
        ),
      );

  List<Widget> _apostas() {
    if (p.vez != jogador) return [_titulo('O rival está pensando…')];
    final pagar = p.paraPagar;
    final maximo = p.maxAumento;
    final valor = maximo > 0 ? _aposta.clamp(1, maximo) : 0;
    final perde = -p.saldoDaRodada;
    final raise = pagar > 0;
    return [
      _titulo(raise
          ? 'O rival apostou. Para continuar, pague $pagar.'
          : 'Sua vez de apostar.'),
      if (maximo > 0)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _passoRedondo(Icons.remove, 'Menos',
                valor > 1 ? () => setState(() => _aposta = valor - 1) : null),
            SizedBox(
              width: 110,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(raise ? '+$valor' : '$valor',
                      style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          height: 1.1)),
                  Text(
                      raise
                          ? 'para aumentar'
                          : (valor == 1 ? 'ficha' : 'fichas'),
                      style: TextStyle(color: AppColors.dim, fontSize: 12)),
                ],
              ),
            ),
            _passoRedondo(Icons.add, 'Mais',
                valor < maximo ? () => setState(() => _aposta = valor + 1) : null),
            const SizedBox(width: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(0, 32),
                  side: BorderSide(color: AppColors.accent)),
              onPressed: () => setState(() => _aposta = maximo),
              child: Text('Máx',
                  style: TextStyle(
                      color: AppColors.accent, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            flex: 10,
            child: raise
                ? FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        backgroundColor: const Color(0xFF2FBF71),
                        foregroundColor: const Color(0xFF04210F),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    onPressed: () => _agir(p.pagar),
                    child: Text('Pagar $pagar'),
                  )
                : OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        foregroundColor: AppColors.text,
                        side: BorderSide(color: AppColors.dim, width: 2),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    onPressed: () => _agir(p.pagar),
                    child: const Text('Passar'),
                  ),
          ),
          if (maximo > 0) ...[
            const SizedBox(width: 10),
            Expanded(
              flex: 10,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    backgroundColor: const Color(0xFFFFD54F),
                    foregroundColor: Colors.black,
                    textStyle: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                onPressed: () => _agir(() => p.aumentar(valor)),
                child: Text(raise ? 'Aumentar' : 'Apostar'),
              ),
            ),
          ],
        ],
      ),
      if (raise)
        TextButton(
          onPressed: () => _agir(p.desistir),
          child: Text(
              perde > 0
                  ? 'Desistir · perde ${fichasTxt(perde)}'
                  : 'Desistir',
              style: TextStyle(
                  color: AppColors.danger, fontWeight: FontWeight.w700)),
        ),
    ];
  }

  /// Chaves fixas por alvo; renovadas a cada rodada para zerar o montador.
  int _rodadaDasChaves = -1;
  Map<Alvo, GlobalKey<MontadorContaState>> _chavesMontador = {};

  Future<void> _abrirRascunho() async {
    _pausado = true;
    try {
      await abrirRascunho(context, p.maos[jogador]);
    } finally {
      _pausado = false;
    }
  }

  void _trocarAba(Alvo novo) {
    final de = _chavesMontador[_alvo]?.currentState;
    final para = _chavesMontador[novo]?.currentState;
    // as cartas já escolhidas acompanham; a aba de destino só é
    // sobrescrita se ainda estiver vazia
    if (de != null && para != null && para.vazio && !de.vazio) {
      para.copiarDe(de);
    }
    setState(() => _alvo = novo);
  }

  List<Widget> _contas() {
    if (_rodadaDasChaves != p.rodada) {
      _rodadaDasChaves = p.rodada;
      _chavesMontador = {
        for (final a in Alvo.values) a: GlobalKey<MontadorContaState>(),
      };
    }
    final pronta = _valida(Alvo.baixo) != null || _valida(Alvo.alto) != null;
    String aba(Alvo a) =>
        'Conta do ${a == Alvo.baixo ? 1 : 20}${_valida(a) != null ? ' ✓' : ''}';
    return [
      _titulo(p.semApostas
          ? '${p.fichas[rival] > 0 ? 'Você ficou' : p.fichas[jogador] > 0 ? 'O rival ficou' : 'Os dois ficaram'}'
              ' com 0 fichas: não há mais apostas nesta mão. Escreva a conta do 1, a do 20 ou '
              'as duas e depois escolha o lado.'
          : 'Escreva a conta do 1, a do 20 ou as duas. Depois vem a aposta '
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
        onSelectionChanged: (s) => _trocarAba(s.first),
      ),
      const SizedBox(height: 8),
      IndexedStack(
        index: _alvo.index,
        children: [
          for (final a in Alvo.values)
            MontadorConta(
              key: _chavesMontador[a]!,
              mao: p.maos[jogador],
              alvoDica: a,
              onRascunho: _abrirRascunho,
              onMudou: (c) => setState(() => _rascunho[a] = c),
            ),
        ],
      ),
      FilledButton(
        onPressed: pronta ? _guardar : null,
        child: Text(p.semApostas
            ? 'Ir para a escolha do lado'
            : 'Ir para a aposta final'),
      ),
    ];
  }

  List<Widget> _escolha() {
    Widget botao(String rotulo, Set<Alvo> lados) => Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 6)),
            onPressed: () => _escolherLado(lados),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(rotulo)),
          ),
        );
    return [
      _titulo('Apostas encerradas. Escolha o lado em segredo. '
          'Depois de tocar, não dá para trocar.'),
      Row(
        children: [
          botao('Baixo (1)', {Alvo.baixo}),
          const SizedBox(width: 8),
          botao('Alto (20)', {Alvo.alto}),
          const SizedBox(width: 8),
          botao('Os dois', {...Alvo.values}),
        ],
      ),
    ];
  }

  GlobalKey<MontadorContaState> _chaveCompletar = GlobalKey();

  /// Revelação com conta por terminar: o lado está travado e não há relógio.
  List<Widget> _completar() {
    final a = _ladoAberto;
    final lado = p.meusLados.length == 2 ? 'Os dois' : a.nome;
    return [
      _titulo('Você escolheu $lado. Termine a conta do '
          '${a == Alvo.baixo ? 1 : 20} para mostrar.'),
      MontadorConta(
        key: _chaveCompletar,
        mao: p.maos[jogador],
        alvoDica: a,
        inicial: _montagens[a],
        onRascunho: _abrirRascunho,
        onMudou: (c) => setState(() => _rascunho[a] = c),
      ),
      FilledButton(
        onPressed: _valida(a) != null ? _mostrarConta : null,
        child: const Text('Mostrar a conta'),
      ),
      TextButton(
        onPressed: () => _agir(p.entregar),
        child: Text('Entregar a mão · perde ${fichasTxt(-p.saldoDaRodada)}',
            style: TextStyle(
                color: AppColors.danger, fontWeight: FontWeight.w700)),
      ),
    ];
  }
}
