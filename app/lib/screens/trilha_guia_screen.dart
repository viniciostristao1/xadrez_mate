import 'package:flutter/material.dart';

import '../data/trilha_passos.dart';
import '../engine/trilha.dart';
import '../services/feedback_service.dart';
import '../theme/app_colors.dart';
import '../widgets/perguntas_animadas.dart';
import '../widgets/trilha_faixa.dart';
import '../widgets/trilha_tabuleiro.dart';
import '../widgets/tutorial_holofote.dart';

/// Conduz uma lista de passos no tabuleiro: o Tutorial e cada lição.
///
/// O balão diz o que é ou o que fazer; quando o passo pede uma jogada, o
/// "Próximo" só acende depois dela. No Tutorial o alvo já vem aceso; na lição o
/// aluno procura, e a Dica acende.
class TrilhaGuiaScreen extends StatefulWidget {
  final String titulo;
  final List<PassoTrilha> passos;

  /// Nomes das etapas da barra (Tutorial). Nulo = lição, com bolinhas.
  final List<String>? etapas;

  /// Chamado uma vez, quando o último passo é cumprido.
  final VoidCallback? onConcluida;

  /// O botão do último passo.
  final String rotuloFim;
  final VoidCallback? onFim;

  const TrilhaGuiaScreen({
    super.key,
    required this.titulo,
    required this.passos,
    this.etapas,
    this.onConcluida,
    this.rotuloFim = 'Concluir',
    this.onFim,
  });

  @override
  State<TrilhaGuiaScreen> createState() => _TrilhaGuiaScreenState();
}

class _TrilhaGuiaScreenState extends State<TrilhaGuiaScreen> {
  int _i = 0;

  /// Posição com que cada passo já visitado começou, para o "voltar".
  final _inicios = <int, PosicaoTrilha>{};

  late PosicaoTrilha _pos;
  bool _feito = false, _avisouFim = false;
  int? _escolhida;
  (int?, int)? _fechou;

  String? _retorno;
  bool _certo = false;

  bool _dica = false;
  int _pedidos = 0;
  int? _proibido;
  int _tentativas = 0;

  JogadaTrilha? _ultima;
  AnimaTrilha? _anima;
  int _numero = 0;

  bool get _tutorial => widget.etapas != null;
  PassoTrilha get _passo => widget.passos[_i];
  PedidoTrilha? get _pede => _passo.pede;
  bool get _pronto => _pede == null || _feito;
  bool get _ultimo => _i == widget.passos.length - 1;

  @override
  void initState() {
    super.initState();
    _abrir(0, PosicaoTrilha());
  }

  void _abrir(int i, PosicaoTrilha de) {
    _i = i;
    _pos = _inicios[i] = _passo.pos ?? de;
    _mostrar(null, null);
    for (final j in _passo.rival) {
      if (!_pos.permitida(j)) continue;
      _pos = _pos.aplicar(j);
      _mostrar(j, AnimaTrilha.jogada);
      break;
    }
    _feito = false;
    _escolhida = null;
    _fechou = null;
    _retorno = null;
    _dica = false;
    _proibido = null;
    _verFim();
  }

  void _mostrar(JogadaTrilha? j, AnimaTrilha? anima) {
    _ultima = j;
    _anima = anima;
    _numero++;
  }

  void _verFim() {
    if (!_ultimo || !_pronto || _avisouFim) return;
    _avisouFim = true;
    // fora do build: quem ouve costuma chamar setState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onConcluida?.call();
    });
  }

  void _avancar() {
    if (!_pronto) {
      _dizer(
        _fechou != null
            ? 'Falta tirar uma peça branca.'
            : 'Primeiro faça a jogada deste passo.',
      );
      return;
    }
    if (_ultimo) {
      (widget.onFim ?? () => Navigator.of(context).pop())();
      return;
    }
    setState(() => _abrir(_i + 1, _pos));
  }

  void _voltar() {
    if (_i == 0) return;
    setState(() => _abrir(_i - 1, _inicios[_i - 1]!));
  }

  void _dizer(String texto, {bool certo = false}) => setState(() {
    _retorno = texto;
    _certo = certo;
  });

  void _recusar(int p, MotivoTrilha motivo) {
    FeedbackService.instance.evento(EventoLance.erro);
    setState(() {
      _proibido = p;
      _tentativas++;
    });
    _dizer(motivoTrilhaTexto(motivo));
  }

  // ---- toques ----

  void _tocar(int p) {
    final pede = _pede;
    if (pede == null || _feito) {
      return _dizer(
        'Toque em "$_rotuloProximo" para continuar.',
        certo: _feito,
      );
    }
    if (_fechou != null) return _tirar(p, pede);

    if (_pos.mao(_pos.vez) > 0) {
      final motivo = _pos.motivoColocar(p);
      return motivo != null ? _recusar(p, motivo) : _levar(null, p, pede);
    }
    if (_pos.corEm(p) == _pos.vez) {
      final motivo = _pos.motivoEscolher(p);
      if (motivo != null) return _recusar(p, motivo);
      if (!pede.jogadas(_pos).any((j) => j.de == p)) {
        return _dizer('Essa pode andar, mas a deste passo é outra.');
      }
      return setState(() {
        _escolhida = p == _escolhida ? null : p;
        _retorno = null;
      });
    }
    final de = _escolhida;
    if (de == null) {
      return _pos.corEm(p) == null
          ? _dizer('Primeiro toque na peça preta que vai andar.')
          : _recusar(p, MotivoTrilha.doRival);
    }
    final motivo = _pos.motivoMover(de, p);
    motivo != null ? _recusar(p, motivo) : _levar(de, p, pede);
  }

  void _levar(int? de, int para, PedidoTrilha pede) {
    if (!pede.serve(_pos, de, para)) {
      return _dizer(
        _tutorial
            ? 'Aí também pode, mas toque no ponto aceso.'
            : 'Aí também pode, mas não é a deste passo. Tente outro.',
      );
    }
    final jogada = (de: de, para: para, tira: null);
    if (_pos.fecha(de, para)) {
      FeedbackService.instance.evento(EventoLance.acerto);
      setState(() {
        _fechou = (de, para);
        _escolhida = null;
        _dica = false;
        _retorno = null;
        _mostrar(jogada, AnimaTrilha.jogada);
      });
    } else {
      _concluir(jogada, AnimaTrilha.jogada);
    }
  }

  void _tirar(int p, PedidoTrilha pede) {
    final motivo = _posMostrada.motivoTirar(p);
    if (motivo != null) return _recusar(p, motivo);
    if (pede.tirar.isNotEmpty && !pede.tirar.contains(p)) {
      return _dizer(pede.outraPeca!);
    }
    final (de, para) = _fechou!;
    _concluir((de: de, para: para, tira: p), AnimaTrilha.tirada);
  }

  void _concluir(JogadaTrilha j, AnimaTrilha anima) {
    FeedbackService.instance.evento(
      j.tira == null ? EventoLance.lance : EventoLance.captura,
    );
    setState(() {
      _pos = _pos.aplicar(j);
      _mostrar(j, anima);
      _feito = true;
      _fechou = null;
      _escolhida = null;
      _dica = false;
      _retorno = _pos.fim != null ? 'Você venceu a rodada!' : 'Muito bem!';
      _certo = true;
      _verFim();
    });
  }

  void _pedirDica() {
    if (_pede == null) return _dizer('Este passo é só de ler.');
    if (_feito) return _dizer('Este já está feito.', certo: true);
    setState(() {
      _dica = true;
      _pedidos++;
    });
  }

  // ---- tela ----

  PosicaoTrilha get _posMostrada =>
      _fechou == null ? _pos : _pos.semTirar(_fechou!.$1, _fechou!.$2);

  /// Os pontos que resolvem o passo agora: de onde sair, aonde ir ou qual tirar.
  int get _alvos {
    final pede = _pede;
    if (pede == null || _feito || pede.servem.isEmpty && !pede.fechar) return 0;
    if (_fechou != null) {
      return pede.tirar.isEmpty
          ? _pos.tiraveis(_pos.vez.oposta)
          : bitsDe(pede.tirar);
    }
    final js = pede.jogadas(_pos);
    if (_pos.mao(_pos.vez) > 0) return bitsDe(js.map((j) => j.para));
    return _escolhida == null
        ? bitsDe(js.map((j) => j.de!))
        : bitsDe(js.where((j) => j.de == _escolhida).map((j) => j.para));
  }

  /// O holofote: o assunto do passo ou, no Tutorial, o que falta tocar (com a
  /// peça já escolhida). Na hora de tirar, só quando uma peça certa é pedida:
  /// os anéis e os cadeados precisam aparecer.
  int _foco(int alvos) {
    final pede = _pede;
    if (pede == null) return bitsDe(_passo.foco);
    if (!_tutorial || alvos == 0) return 0;
    if (_fechou != null && pede.tirar.isEmpty) return 0;
    return alvos | (_escolhida == null ? 0 : 1 << _escolhida!);
  }

  String get _rotuloProximo => _ultimo ? widget.rotuloFim : 'Próximo';

  @override
  Widget build(BuildContext context) {
    final s = _passo;
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo), toolbarHeight: 48),
      body: SafeArea(
        child: Column(
          children: [
            _tutorial
                ? _barra()
                : Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                    child: ProgressoPerguntas(
                      passo: _i,
                      total: widget.passos.length,
                    ),
                  ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: MesaTrilha(
                  cima: _faixa('Rival', CorTrilha.branco),
                  tabuleiro: _tabuleiro(),
                  baixo: _faixa('Você', CorTrilha.preto),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
              child: BalaoTutorial(
                titulo: s.titulo,
                texto: _fechou == null ? s.texto : s.textoTirar,
                alturaMinima: MediaQuery.textScalerOf(context).scale(110) + 22,
                retorno: _retorno == null ? null : _linhaRetorno(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: _botoes(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barra() {
    final daEtapa = [
      for (final (i, s) in widget.passos.indexed)
        if (s.etapa == _passo.etapa) i,
    ];
    return BarraEtapas(
      nomes: widget.etapas!,
      etapa: _passo.etapa,
      parte: (daEtapa.indexOf(_i) + 1) / daEtapa.length,
    );
  }

  Widget _faixa(String nome, CorTrilha c) => FaixaTrilha(
    nome: nome,
    cor: c,
    pos: _posMostrada,
    vez: _pede != null && !_feito && c == CorTrilha.preto,
  );

  Widget _tabuleiro() {
    final s = _passo, alvos = _alvos;
    final centro = s.centro;
    return TrilhaTabuleiro(
      pos: _posMostrada,
      onTocar: _tocar,
      ultima: _ultima,
      numero: _numero,
      anima: _anima,
      escolhida: _escolhida,
      destinos: _escolhida == null
          ? 0
          : _tutorial
          ? alvos
          : _pos.destinos(_escolhida!),
      moviveis: !_tutorial && !_pronto && _fechou == null && _escolhida == null
          ? _pos.moviveis
          : 0,
      tiraveis: _fechou == null ? 0 : _pos.tiraveis(_pos.vez.oposta),
      dica: _dica ? alvos : 0,
      pedidos: _pedidos,
      proibido: _proibido,
      tentativas: _tentativas,
      foco: _foco(alvos),
      risco: s.risco,
      centro: centro == null ? null : CentroTrilha(centro),
    );
  }

  Widget _linhaRetorno() => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          _certo ? Icons.check_circle : Icons.info_outline,
          size: 20,
          color: _certo ? const Color(0xFF287042) : const Color(0xFFB3352B),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            _retorno!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _certo ? const Color(0xFF287042) : const Color(0xFFB3352B),
              fontSize: 16,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _botoes() {
    final semDica = _pede == null || _feito;
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(52, 50),
            ),
            onPressed: _i == 0 ? null : _voltar,
            child: const Icon(Icons.arrow_back, semanticLabel: 'Anterior'),
          ),
        ),
        const SizedBox(width: 10),
        // no Tutorial o alvo já está aceso; na lição a Dica acende
        if (!_tutorial) ...[
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 50),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: semDica ? AppColors.faint : AppColors.text,
              iconColor: semDica ? AppColors.faint : AppColors.accent,
            ),
            onPressed: _pedirDica,
            icon: const Icon(Icons.lightbulb_outline),
            label: const Text('Dica'),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: FilledButton(
            // apagado enquanto falta a jogada, mas o toque explica
            style: _pronto
                ? null
                : FilledButton.styleFrom(
                    backgroundColor: AppColors.border,
                    foregroundColor: AppColors.dim,
                  ),
            onPressed: _avancar,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_rotuloProximo),
            ),
          ),
        ),
      ],
    );
  }
}
