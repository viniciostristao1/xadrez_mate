import 'dart:async';

import 'package:flutter/material.dart';

import '../engine/go.dart';
import '../engine/go_ia.dart';
import '../services/go_partida_service.dart';
import '../theme/app_colors.dart';
import '../widgets/go_tabuleiro.dart';

/// Partida livre de Go: dois jogadores no mesmo aparelho, ou contra o rival.
///
/// Sem ajuda obrigatória: os pontinhos de jogadas permitidas podem ser
/// desligados (ícone de lâmpada). Ao terminar (dois passes seguidos), mostra
/// a contagem por área com o território marcado.
class GoJogoScreen extends StatefulWidget {
  final int tamanho;

  /// true = contra o rival; false = dois jogadores.
  final bool contraRival;

  /// Cor do jogador humano no modo contra o rival (o rival joga a outra).
  final CorGo corHumana;

  /// Semente do rival (só para teste; null = aleatório).
  final int? sementeRival;

  /// Nível do rival: 1 Iniciante, 2 Intermediário, 3 Avançado.
  final int nivelRival;

  /// Partida salva (de [GoPartidaService]) para continuar de onde parou.
  final Map<String, dynamic>? retomar;

  const GoJogoScreen({
    super.key,
    required this.tamanho,
    this.contraRival = false,
    this.corHumana = CorGo.preto,
    this.sementeRival,
    this.nivelRival = 1,
    this.retomar,
  });

  @override
  State<GoJogoScreen> createState() => _GoJogoScreenState();
}

class _GoJogoScreenState extends State<GoJogoScreen> {
  late GoPartida _partida = GoPartida(tamanho: widget.tamanho);
  late final GoIA _ia = GoIA(semente: widget.sementeRival, nivel: widget.nivelRival);

  bool _mostrarPermitidos = true;
  bool _pensando = false;
  Timer? _timer;

  String? _aviso;
  bool _avisoErro = false;
  PontoGo? _proibido;
  int _tentativas = 0;

  bool get _vezDoRival => widget.contraRival && _partida.vez != widget.corHumana;

  @override
  void initState() {
    super.initState();
    _restaurar();
    // Se o humano joga de brancas, o rival (pretas) abre a partida.
    if (_vezDoRival) _agendarRival();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Refaz os lances da partida salva (inválidos são ignorados).
  void _restaurar() {
    final l = widget.retomar?['lances'];
    if (l is! List) return;
    try {
      for (final e in l) {
        if (_partida.encerrada) break;
        if (e == null) {
          _partida.passar();
        } else {
          _partida.jogar((e as List)[0] as int, e[1] as int);
        }
      }
    } catch (_) {
      // salva corrompida: segue com o que deu para refazer
    }
  }

  /// Guarda a partida (só os lances). Partida vazia ou encerrada não fica salva.
  void _persistir() {
    if (_partida.encerrada || _partida.lances.isEmpty) {
      GoPartidaService.apagar();
      return;
    }
    GoPartidaService.salvar({
      'v': 1,
      'rival': widget.contraRival,
      'tamanho': widget.tamanho,
      'nivel': widget.nivelRival,
      'cor': widget.corHumana.name,
      'lances': [
        for (final l in _partida.lances)
          l.ponto == null ? null : [l.ponto!.x, l.ponto!.y],
      ],
    });
  }

  /// Agenda o lance do rival (sem setState: quem chama já está num setState
  /// ou no initState).
  void _agendarRival() {
    _timer?.cancel();
    if (_partida.encerrada) return;
    _pensando = true;
    _timer = Timer(const Duration(milliseconds: 520), _jogarRival);
  }

  void _jogarRival() {
    if (!mounted) return;
    final ponto = _ia.escolher(_partida);
    setState(() {
      _pensando = false;
      if (ponto == null) {
        _partida.passar();
        _aviso = 'O rival passou.';
      } else {
        final lance = _partida.jogar(ponto.x, ponto.y);
        final n = lance.capturadas.length;
        _aviso = n == 0 ? 'O rival jogou.' : 'O rival capturou ${_pedras(n)}.';
      }
      _avisoErro = false;
      _proibido = null;
    });
    _persistir();
  }

  void _tocar(PontoGo p) {
    if (_partida.encerrada || _vezDoRival || _pensando) return;
    final motivo = _partida.motivoIlegal(p.x, p.y);
    if (motivo != null) {
      setState(() {
        _proibido = p;
        _tentativas++;
        _aviso = motivoGoTexto(motivo);
        _avisoErro = true;
      });
      return;
    }
    setState(() {
      final lance = _partida.jogar(p.x, p.y);
      final n = lance.capturadas.length;
      _proibido = null;
      _avisoErro = false;
      _aviso = n == 0
          ? null
          : n == 1
              ? 'Você capturou 1 pedra.'
              : 'Você capturou $n pedras.';
      if (widget.contraRival) _agendarRival();
    });
    _persistir();
  }

  void _passar() {
    if (_partida.encerrada || _vezDoRival || _pensando) return;
    setState(() {
      _partida.passar();
      _proibido = null;
      _avisoErro = false;
      _aviso = _partida.encerrada ? null : 'Você passou.';
      if (widget.contraRival) _agendarRival();
    });
    _persistir();
  }

  /// Há um lance do humano para desfazer? (contra o rival, o rival não "desfaz
  /// a própria abertura" sozinho.)
  bool get _podeDesfazer {
    if (_pensando || _partida.lances.isEmpty) return false;
    if (!widget.contraRival) return true;
    return _partida.lances.any((l) => l.cor == widget.corHumana);
  }

  /// Dois jogadores: desfaz um lance. Contra o rival: desfaz as respostas do
  /// rival e o último lance seu, de modo que volta a ser a sua vez.
  void _desfazer() {
    if (!_podeDesfazer) return;
    setState(() {
      if (widget.contraRival) {
        while (_partida.lances.isNotEmpty) {
          final cor = _partida.lances.last.cor;
          _partida.desfazer();
          if (cor == widget.corHumana) break;
        }
      } else {
        _partida.desfazer();
      }
      _aviso = null;
      _proibido = null;
    });
    _persistir();
  }

  void _novaPartida() {
    _timer?.cancel();
    setState(() {
      _partida = GoPartida(tamanho: widget.tamanho);
      _pensando = false;
      _aviso = null;
      _proibido = null;
      if (_vezDoRival) _agendarRival();
    });
    GoPartidaService.apagar();
  }

  String get _titulo => 'Go ${widget.tamanho}×${widget.tamanho}';

  String _nomeCor(CorGo c) => c == CorGo.preto ? 'pretas' : 'brancas';

  @override
  Widget build(BuildContext context) {
    final encerrada = _partida.encerrada;
    // o placar fica sempre visível: é a contagem atual (e o resultado no fim)
    final placar = _partida.pontuacao();
    return Scaffold(
      appBar: AppBar(
        title: Text(_titulo),
        actions: [
          IconButton(
            tooltip: _mostrarPermitidos
                ? 'Esconder jogadas permitidas'
                : 'Mostrar jogadas permitidas',
            icon: Icon(
              _mostrarPermitidos ? Icons.lightbulb : Icons.lightbulb_outline,
            ),
            onPressed: () =>
                setState(() => _mostrarPermitidos = !_mostrarPermitidos),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _barraDeStatus(),
              const SizedBox(height: 12),
              GoTabuleiro(
                partida: _partida,
                onTocar: _tocar,
                mostrarPermitidos: _mostrarPermitidos && !encerrada,
                proibido: _proibido,
                tentativasProibidas: _tentativas,
                territorio: placar.territorio,
              ),
              const SizedBox(height: 12),
              if (_aviso != null) _avisoCard(),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  // só ícones (o nome aparece ao segurar e vale para leitor de tela)
                  Tooltip(
                    message: 'Passar',
                    child: OutlinedButton(
                      onPressed: encerrada ? null : _passar,
                      child: const Icon(Icons.skip_next),
                    ),
                  ),
                  Tooltip(
                    message: 'Desfazer',
                    child: OutlinedButton(
                      onPressed: _podeDesfazer ? _desfazer : null,
                      child: const Icon(Icons.undo),
                    ),
                  ),
                  Tooltip(
                    message: 'Nova partida',
                    child: FilledButton(
                      onPressed: _novaPartida,
                      child: const Icon(Icons.refresh),
                    ),
                  ),
                ],
              ),
              // o painel vem por último: os botões ficam logo abaixo do tabuleiro
              _painelPontos(placar, finalizada: encerrada),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barraDeStatus() {
    final String vez;
    if (_partida.encerrada) {
      vez = 'Partida encerrada';
    } else if (widget.contraRival) {
      vez = _vezDoRival
          ? 'Rival pensando…'
          : 'Sua vez (${_nomeCor(widget.corHumana)})';
    } else {
      vez = 'Vez das ${_nomeCor(_partida.vez)}';
    }
    final capPretas = _partida.capturadasPor(CorGo.preto);
    final capBrancas = _partida.capturadasPor(CorGo.branco);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _partida.vez == CorGo.preto
                  ? AppColors.goPedraPreta
                  : AppColors.goPedraBranca,
              // sem o contorno, a preta some nos temas escuros
              border: Border.all(color: AppColors.dim),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              vez,
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
          Text(
            'Capturas: $capPretas · $capBrancas',
            style: TextStyle(color: AppColors.dim, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _avisoCard() {
    final cor = _avisoErro ? AppColors.danger : AppColors.ok;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _avisoErro ? Icons.error_outline : Icons.info_outline,
            color: cor,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _aviso!,
              style: TextStyle(color: AppColors.text, fontSize: 14, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  /// Painel de pontuação. Durante a partida mostra a contagem atual (quem está
  /// na frente e por quanto); ao encerrar, mostra o resultado. Em cada cor, a
  /// conta: pedras + território (+ compensação para as brancas).
  Widget _painelPontos(PlacarGo placar, {required bool finalizada}) {
    final vencedora = placar.vencedora;
    final String cabeca;
    if (!finalizada) {
      cabeca = 'Na frente: as ${_nomeCor(vencedora)}';
    } else if (widget.contraRival) {
      cabeca = vencedora == widget.corHumana
          ? 'Você venceu!'
          : 'O rival venceu desta vez.';
    } else {
      cabeca = 'Vencem as ${_nomeCor(vencedora)}';
    }
    final rodape = finalizada
        ? 'Vence quem tiver mais pontos. A conta é por área: pedras + território.'
        : 'Território é a casa vazia cercada só por uma cor. Ele aparece '
            'marcado no tabuleiro. Vence quem tiver mais pontos no fim.';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: finalizada ? AppColors.accent : AppColors.border,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            cabeca,
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _colunaPlacar(
                  cor: CorGo.preto,
                  pontos: '${placar.pretas}',
                  detalhe: '${_pedras(placar.pedrasPretas)} + '
                      '${placar.territorioPretas} território',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _colunaPlacar(
                  cor: CorGo.branco,
                  pontos: _fmt(placar.brancas),
                  detalhe: '${_pedras(placar.pedrasBrancas)} + '
                      '${placar.territorioBrancas} território + '
                      '${_fmt(placar.komi)} de compensação',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            finalizada
                ? 'Vitória por ${_fmt(placar.diferenca)} pontos.'
                : 'Vantagem de ${_fmt(placar.diferenca)} pontos.',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            rodape,
            style: TextStyle(color: AppColors.dim, fontSize: 12, height: 1.3),
          ),
        ],
      ),
    );
  }

  /// Uma coluna do painel: a cor, os pontos e de onde vêm.
  Widget _colunaPlacar({
    required CorGo cor,
    required String pontos,
    required String detalhe,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cor == CorGo.preto
                    ? AppColors.goPedraPreta
                    : AppColors.goPedraBranca,
                border: Border.all(color: AppColors.dim, width: 0.5),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              cor == CorGo.preto ? 'Pretas' : 'Brancas',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '$pontos ${pontos == '1' ? 'ponto' : 'pontos'}',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          detalhe,
          style: TextStyle(color: AppColors.dim, fontSize: 12, height: 1.3),
        ),
      ],
    );
  }

  String _pedras(int n) => '$n ${n == 1 ? 'pedra' : 'pedras'}';

  /// Número em pt-BR: 16,5 em vez de 16.5; inteiros sem casa decimal.
  String _fmt(double v) {
    if (v == v.roundToDouble()) return v.round().toString();
    return v.toStringAsFixed(1).replaceAll('.', ',');
  }
}
