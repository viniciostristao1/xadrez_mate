import 'dart:async';

import 'package:flutter/material.dart';

import '../engine/trilha.dart';
import '../engine/trilha_dica.dart';
import '../engine/trilha_ia.dart';
import '../engine/trilha_partida.dart';
import '../services/feedback_service.dart';
import '../services/trilha_partida_service.dart';
import '../theme/app_colors.dart';
import '../widgets/botao_redondo.dart';
import '../widgets/celebracao.dart';
import '../widgets/trilha_faixa.dart';
import '../widgets/trilha_tabuleiro.dart';

const niveisTrilha = ['Iniciante', 'Intermediário', 'Avançado'];

/// Tempo de cada jogada, como na série.
const segundosPorJogada = 90;

/// O que a segunda linha do aviso está contando, do mais ao menos urgente.
enum _Tipo { erro, dica, tempo, regra, evento }

/// Uma partida de Trilha: contra o rival ou com alguém do lado.
///
/// O aviso do alto diz sempre o que fazer agora; a linha de baixo dele explica
/// o último toque, a dica ou o que o rival fez.
class TrilhaJogoScreen extends StatefulWidget {
  final AjustesTrilha ajustes;

  /// Partida a continuar; nula = começa uma nova.
  final PartidaTrilha? retomar;

  /// Semente do rival (só para teste).
  final int? semente;

  const TrilhaJogoScreen({
    super.key,
    required this.ajustes,
    this.retomar,
    this.semente,
  });

  @override
  State<TrilhaJogoScreen> createState() => TrilhaJogoScreenState();
}

class TrilhaJogoScreenState extends State<TrilhaJogoScreen>
    with WidgetsBindingObserver {
  /// Começa como na entrada; no fim da partida dá para trocar o nível aqui.
  late AjustesTrilha _a = widget.ajustes;
  late PartidaTrilha _partida = widget.retomar ?? _nova();
  late TrilhaIA _ia = _rival();

  Timer? _espera, _relogio;
  final _restam = ValueNotifier(segundosPorJogada);
  bool _pausado = false;

  /// Aplicativo em segundo plano ou uma janela aberta: o relógio espera.
  bool _longe = false, _janela = false;

  int? _escolhida;

  /// Jogada que fechou uma trilha e espera a peça a tirar: (de, para).
  (int?, int)? _fechou;

  DicaTrilha? _dica;
  int _pedidos = 0;
  ({_Tipo tipo, String texto})? _aviso;
  int? _proibido;
  int _tentativas = 0;

  late JogadaTrilha? _ultima = _partida.jogadas.lastOrNull;
  AnimaTrilha? _anima;
  int _numero = 0;

  /// O aviso já disse, nesta rodada, por que o rival pode voar.
  bool _vooExplicado = false;

  PosicaoTrilha get _pos => _partida.pos;
  bool get _vezDoRival =>
      _a.contraRival && _partida.fim == null && _pos.vez != _a.cor;
  bool get _minhaVez => _partida.fim == null && !_vezDoRival;

  @visibleForTesting
  PartidaTrilha get partida => _partida;

  PartidaTrilha _nova() => PartidaTrilha(meta: _a.meta);
  TrilhaIA _rival() => TrilhaIA(nivel: _a.nivel, semente: widget.semente);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_a.relogio) {
      _relogio = Timer.periodic(const Duration(seconds: 1), (_) => _tique());
    }
    _agendarRival();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _espera?.cancel();
    _relogio?.cancel();
    _restam.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _longe = state != AppLifecycleState.resumed;

  // ---- jogar ----

  void _tocar(int p) {
    if (_partida.fim != null) return;
    if (_pausado) return _explicar('Está em pausa. Toque em ▶ para continuar.');
    if (_vezDoRival) return _explicar('Espere: agora é o rival.');

    if (_fechou != null) {
      final (de, para) = _fechou!;
      final motivo = _pos.semTirar(de, para).motivoTirar(p);
      return motivo != null
          ? _recusar(p, motivo)
          : _concluir((de: de, para: para, tira: p), AnimaTrilha.tirada);
    }
    if (_pos.mao(_pos.vez) > 0) {
      final motivo = _pos.motivoColocar(p);
      return motivo != null ? _recusar(p, motivo) : _levar(null, p);
    }
    if (_pos.corEm(p) == _pos.vez) {
      final motivo = _pos.motivoEscolher(p);
      if (motivo != null) return _recusar(p, motivo);
      setState(() {
        _escolhida = p == _escolhida ? null : p;
        if (_aviso?.tipo == _Tipo.erro) _aviso = null;
      });
      return;
    }
    final de = _escolhida;
    if (de == null) {
      return _pos.corEm(p) == null
          ? _explicar('Primeiro toque na peça sua que vai andar.')
          : _recusar(p, MotivoTrilha.doRival);
    }
    final motivo = _pos.motivoMover(de, p);
    motivo != null ? _recusar(p, motivo) : _levar(de, p);
  }

  /// Põe ou move a peça. Se fechar uma trilha, falta escolher qual tirar.
  void _levar(int? de, int para) {
    final jogada = (de: de, para: para, tira: null);
    if (!_pos.fecha(de, para)) return _concluir(jogada, AnimaTrilha.jogada);
    FeedbackService.instance.evento(EventoLance.acerto);
    setState(() {
      _fechou = (de, para);
      _mostrar(jogada, AnimaTrilha.jogada);
      _escolhida = null;
      _aviso = null;
      // seguiu a dica: ela continua, agora dizendo qual tirar
      final d = _dica?.jogada;
      _dica = null;
      if (d != null && d.de == de && d.para == para) {
        _dica = (jogada: d, motivo: motivoDaTirada(_pos, d));
        _aviso = (tipo: _Tipo.dica, texto: _dica!.motivo);
        _pedidos++;
      }
    });
  }

  void _mostrar(JogadaTrilha? j, AnimaTrilha? anima) {
    _ultima = j;
    _anima = anima;
    _numero++;
  }

  void _concluir(JogadaTrilha j, AnimaTrilha anima, {String? texto}) {
    FeedbackService.instance.evento(
      j.tira == null ? EventoLance.lance : EventoLance.captura,
    );
    setState(() {
      _partida.jogar(j);
      _mostrar(j, anima);
      _limparToque();
      _aviso = texto == null ? null : (tipo: _Tipo.tempo, texto: texto);
    });
    _depois();
  }

  void _limparToque() {
    _fechou = null;
    _escolhida = null;
    _dica = null;
    _proibido = null;
  }

  /// Depois de cada jogada: guarda, vê se a rodada acabou e passa a vez.
  void _depois() {
    _restam.value = segundosPorJogada;
    TrilhaPartidaService.salvar(_a, _partida);
    if (_partida.fim != null) {
      FeedbackService.instance.evento(EventoLance.mate);
      TrilhaPartidaService.marcarConhece();
    } else {
      _agendarRival();
    }
  }

  void _agendarRival() {
    _espera?.cancel();
    if (!_vezDoRival || _pausado) return;
    // espera a peça de quem jogou chegar (e a outra sair) antes de responder
    final ms = _ultima?.tira == null ? 750 : 1000;
    _espera = Timer(Duration(milliseconds: ms), _jogarRival);
  }

  void _jogarRival() {
    if (!mounted || !_vezDoRival) return;
    final j = _ia.escolher(_pos);
    final tempo = _aviso?.tipo == _Tipo.tempo;
    FeedbackService.instance.evento(
      j.tira == null ? EventoLance.lance : EventoLance.captura,
    );
    setState(() {
      _partida.jogar(j);
      _mostrar(j, AnimaTrilha.jogada);
      _aviso = tempo
          ? (tipo: _Tipo.tempo, texto: '${_aviso!.texto} E o rival respondeu.')
          : _oQueORivalFez(j);
    });
    _depois();
  }

  /// Voar surpreende quem não decorou a regra: o aviso diz por que pode, na
  /// primeira vez de cada rodada. Depois disso, importa mais a contagem.
  ({_Tipo tipo, String texto}) _oQueORivalFez(JogadaTrilha j) {
    final voou = voouTrilha(j);
    if (j.tira != null) {
      if (_pos.podeVoar(_a.cor)) {
        return (
          tipo: _Tipo.regra,
          texto:
              'O rival tirou uma peça sua. Com 3, agora você voa: vá a '
              'qualquer ponto vazio.',
        );
      }
      return voou
          ? (
              tipo: _Tipo.regra,
              texto:
                  'Com só 3 peças, o rival voou, fechou uma trilha e tirou uma '
                  'sua.',
            )
          : (
              tipo: _Tipo.evento,
              texto: 'O rival fechou uma trilha e tirou uma peça sua.',
            );
    }
    if (voou && !_vooExplicado) {
      _vooExplicado = true;
      return (
        tipo: _Tipo.regra,
        texto: 'O rival voou: quem tem só 3 peças vai a qualquer ponto vazio.',
      );
    }
    return (
      tipo: _Tipo.evento,
      texto: _contagem != null
          ? _regraDaContagem
          : j.de == null
          ? 'O rival pôs uma peça.'
          : 'O rival moveu uma peça.',
    );
  }

  void _explicar(String texto) =>
      setState(() => _aviso = (tipo: _Tipo.erro, texto: texto));

  void _recusar(int p, MotivoTrilha motivo) {
    FeedbackService.instance.evento(EventoLance.erro);
    setState(() {
      _proibido = p;
      _tentativas++;
      _aviso = (
        tipo: _Tipo.erro,
        // viu o rival voar e tentou o mesmo
        texto: motivo == MotivoTrilha.longe && _pos.podeVoar(_pos.vez.oposta)
            ? 'Só voa quem tem 3 peças. Você tem ${_pos.noTabuleiro(_pos.vez)}: '
                  'ande para um ponto vizinho.'
            : motivoTrilhaTexto(motivo),
      );
    });
  }

  // ---- relógio ----

  void _tique() {
    if (_pausado || _longe || _janela || !_minhaVez) return;
    if (--_restam.value <= 0) _tempoEsgotado();
  }

  /// A série não diz o que acontece; aqui o app joga por quem se atrasou, sem
  /// caprichar.
  void _tempoEsgotado() {
    final f = _fechou;
    const texto = 'O tempo acabou: o app jogou por você.';
    if (f == null) {
      return _concluir(
        TrilhaIA(nivel: 1, semente: widget.semente).escolher(_pos),
        AnimaTrilha.jogada,
        texto: texto,
      );
    }
    final tira = pontosDe(_pos.tiraveis(_pos.vez.oposta)).first;
    _concluir(
      (de: f.$1, para: f.$2, tira: tira),
      AnimaTrilha.tirada,
      texto: texto,
    );
  }

  // ---- botões ----

  /// Contra o rival, só conta a jogada de quem está jogando.
  bool get _podeDesfazer =>
      _fechou != null ||
      _partida.jogadas.length >
          (_a.contraRival && _partida.comeca != _a.cor ? 1 : 0);

  void _desfazer() {
    if (!_podeDesfazer) {
      return _explicar('Ainda não há jogada sua para desfazer.');
    }
    _espera?.cancel();
    setState(() {
      if (_fechou == null) {
        do {
          _partida.desfazer();
        } while (_a.contraRival && _pos.vez != _a.cor);
      }
      _depoisDeVoltar();
    });
  }

  void _refazer() {
    if (!_partida.podeRefazer) {
      return _explicar('Só dá para refazer depois de desfazer.');
    }
    setState(() {
      do {
        _partida.refazer();
      } while (_partida.podeRefazer && _vezDoRival);
      _depoisDeVoltar();
    });
    _agendarRival();
  }

  void _depoisDeVoltar() {
    _limparToque();
    _aviso = null;
    _mostrar(_partida.jogadas.lastOrNull, null);
    _restam.value = segundosPorJogada;
    TrilhaPartidaService.salvar(_a, _partida);
  }

  void _pedirDica() {
    if (!_a.contraRival) return _explicar('A dica só existe contra o rival.');
    if (_pausado) return _explicar('Está em pausa. Toque em ▶ para continuar.');
    if (_vezDoRival) return _explicar('Espere: agora é o rival.');
    final d = dicaTrilha(_pos, fechou: _fechou);
    setState(() {
      _dica = d;
      _pedidos++;
      _escolhida = null;
      _aviso = (tipo: _Tipo.dica, texto: d.motivo);
    });
  }

  void _pausar() {
    if (!_a.relogio) return _explicar('Sem relógio não há o que pausar.');
    setState(() {
      _pausado = !_pausado;
      _aviso = null;
    });
    _pausado ? _espera?.cancel() : _agendarRival();
  }

  Future<void> _novaPartida() async {
    final emJogo =
        _partida.ganhador == null &&
        (_partida.jogadas.isNotEmpty || _partida.resultados.isNotEmpty);
    if (emJogo) {
      _janela = true;
      _espera?.cancel();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'Começar outra partida?',
            style: TextStyle(color: AppColors.text, fontSize: 18),
          ),
          content: Text(
            'A que está em andamento será apagada.',
            style: TextStyle(color: AppColors.dim),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Nova partida'),
            ),
          ],
        ),
      );
      _janela = false;
      if (!mounted) return;
      if (ok != true) return _agendarRival();
    }
    setState(() {
      _vooExplicado = false;
      _partida = _nova();
      _pausado = false;
      _depoisDeVoltar();
    });
    _agendarRival();
  }

  /// Ganhou a partida: dá para subir um nível. Perdeu: dá para descer.
  int? get _outroNivel {
    if (!_a.contraRival || _partida.ganhador == null) return null;
    final n = _a.nivel + (_partida.ganhador == _a.cor ? 1 : -1);
    return n >= 1 && n <= niveisTrilha.length ? n : null;
  }

  void _mudarNivel(int nivel) {
    _a = _a.com(nivel: nivel);
    _ia = _rival();
    TrilhaPartidaService.salvarAjustes(_a);
    _novaPartida();
  }

  void _proximaRodada(CorTrilha comeca) {
    setState(() {
      _vooExplicado = false;
      _partida.proximaRodada(comeca);
      _depoisDeVoltar();
    });
    _agendarRival();
  }

  // ---- textos ----

  String _nome(CorTrilha c) => _a.contraRival
      ? (c == _a.cor ? 'Você' : 'Rival')
      : (c == CorTrilha.preto ? 'Pretas' : 'Brancas');

  String _porQueAcabou(FimTrilha f) {
    final perdeu = f.vencedora?.oposta;
    final quem = !_a.contraRival
        ? (perdeu == CorTrilha.preto
              ? 'As pretas ficaram'
              : 'As brancas ficaram')
        : perdeu == _a.cor
        ? 'Você ficou'
        : 'O rival ficou';
    final n = _pos.emImpasse ? limiteImpasse : limiteParado;
    return switch (f.motivo) {
      MotivoFimTrilha.duasPecas => '$quem com só duas peças.',
      MotivoFimTrilha.semSaida => '$quem sem ter para onde andar.',
      MotivoFimTrilha.impasse =>
        perdeu == null
            ? '$n jogadas sem tirar peça, e os dois com o mesmo número.'
            : '$n jogadas sem tirar peça: perde quem tem menos.',
    };
  }

  String _quemGanhou() {
    final f = _partida.fim!, v = f.vencedora;
    final partida = _partida.ganhador != null;
    final oQue = partida ? 'a partida' : 'a rodada ${_partida.rodada}';
    if (v == null) return 'Rodada ${_partida.rodada} empatada';
    if (!_a.contraRival) {
      return '${v == CorTrilha.preto ? 'As pretas' : 'As brancas'} '
          'venceram $oQue!';
    }
    return v == _a.cor ? 'Você venceu $oQue!' : 'O rival venceu $oQue';
  }

  /// A primeira linha do aviso: o que fazer agora.
  (IconData, Color, String) _agora() {
    final f = _partida.fim;
    if (f != null) {
      final bom = !_a.contraRival || f.vencedora == _a.cor;
      return f.vencedora == null
          ? (Icons.balance, AppColors.accent, _quemGanhou())
          : bom
          ? (Icons.emoji_events, AppColors.ok, _quemGanhou())
          : (Icons.sentiment_dissatisfied, AppColors.danger, _quemGanhou());
    }
    if (_pausado) return (Icons.pause, AppColors.dim, 'Em pausa');
    if (_vezDoRival) {
      return (Icons.hourglass_top, AppColors.dim, 'Rival pensando…');
    }
    String diz(String s) => _a.contraRival
        ? s
        : '${_nome(_pos.vez)}: ${s[0].toLowerCase()}${s.substring(1)}';
    if (_fechou != null) {
      return (
        Icons.back_hand_outlined,
        AppColors.ok,
        diz(
          'Trilha! Tire uma peça ${_a.contraRival
              ? 'do rival'
              : _pos.vez == CorTrilha.preto
              ? 'branca'
              : 'preta'}',
        ),
      );
    }
    return (
      Icons.touch_app_outlined,
      AppColors.accent,
      diz(
        _pos.mao(_pos.vez) > 0
            ? 'Ponha uma peça'
            : _escolhida != null
            ? 'Agora toque no destino'
            : _pos.podeVoar(_pos.vez)
            ? 'Toque na peça que vai voar'
            : 'Toque na peça que vai andar',
      ),
    );
  }

  /// A segunda linha: a explicação mais urgente.
  (IconData, Color, String) _porque() {
    final f = _partida.fim, a = _aviso;
    if (a != null && a.tipo == _Tipo.erro) {
      return (Icons.error_outline, AppColors.danger, a.texto);
    }
    if (f != null) {
      return (Icons.info_outline, AppColors.dim, _porQueAcabou(f));
    }
    if (a != null && a.tipo != _Tipo.evento) {
      return switch (a.tipo) {
        _Tipo.dica => (Icons.lightbulb, AppColors.accent, a.texto),
        _Tipo.regra => (Icons.flight, AppColors.accent, a.texto),
        _ => (Icons.timer_off_outlined, AppColors.danger, a.texto),
      };
    }
    return (Icons.info_outline, AppColors.dim, a?.texto ?? _ajuda());
  }

  String _ajuda() {
    if (_pausado) return 'Toque em ▶ para continuar.';
    if (_vezDoRival) {
      return _pos.podeVoar(_pos.vez)
          ? 'Com só 3 peças, ele pode voar.'
          : 'Ele joga em um instante.';
    }
    if (_fechou != null) {
      final dele = _pos.vez.oposta;
      return _pos.tiraveis(dele) == _pos.bits(dele)
          ? 'Toque numa com anel vermelho.'
          : 'Anel vermelho pode sair. Cadeado, não.';
    }
    if (_contagem != null) return _regraDaContagem;
    final mao = _pos.mao(_pos.vez);
    if (mao > 0) {
      return 'Vale qualquer ponto vazio. '
          '${mao == 1 ? 'É a sua última.' : 'Você ainda tem $mao.'}';
    }
    if (_escolhida != null) return 'Os pontos dourados são os permitidos.';
    return _pos.podeVoar(_pos.vez)
        ? 'Com três peças, ela vai a qualquer ponto vazio.'
        : 'Ela vai para um ponto vizinho vazio.';
  }

  /// Jogadas que faltam para a rodada acabar sem captura; nula = não é hora de
  /// contar.
  int? get _contagem =>
      _partida.fim == null &&
          !_pos.colocando &&
          _pos.faltamParaImpasse <= limiteImpasse
      ? _pos.faltamParaImpasse
      : null;

  String get _regraDaContagem =>
      'Se ninguém tirar peça em $_contagem '
      '${_contagem == 1 ? 'jogada' : 'jogadas'}, perde quem tem menos.';

  // ---- tela ----

  @override
  Widget build(BuildContext context) {
    final f = _partida.fim;
    final embaixo = _a.contraRival ? _a.cor : CorTrilha.preto;
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _a.contraRival
                ? 'Trilha · ${niveisTrilha[_a.nivel - 1]}'
                : 'Trilha · Dois jogadores',
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.home_outlined),
            tooltip: 'Início',
            visualDensity: VisualDensity.compact,
            onPressed: () =>
                Navigator.of(context).popUntil((rota) => rota.isFirst),
          ),
          if (_a.relogio) _fichaDoRelogio() else const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AvisoDaVez(agora: _agora(), porque: _porque()),
              const SizedBox(height: 6),
              Expanded(
                child: MesaTrilha(
                  cima: _faixa(embaixo.oposta),
                  tabuleiro: _tabuleiro(),
                  baixo: _faixa(embaixo),
                ),
              ),
              const SizedBox(height: 8),
              // no fim, o cartão entra no lugar dos botões: com os dois, sobrava
              // pouco tabuleiro numa tela pequena
              if (f == null)
                _botoes()
              else
                EntradaElastica(child: _cartaoFim(f)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _faixa(CorTrilha c) => FaixaTrilha(
    nome: _nome(c),
    cor: c,
    pos: _mostrada,
    vez: _partida.fim == null && _pos.vez == c,
    vitorias: _partida.vitorias(c),
    meta: _a.meta,
  );

  PosicaoTrilha get _mostrada =>
      _fechou == null ? _pos : _pos.semTirar(_fechou!.$1, _fechou!.$2);

  Widget _tabuleiro() {
    final d = _dica?.jogada;
    final livre = _minhaVez && !_pausado && _fechou == null;
    final tabuleiro = TrilhaTabuleiro(
      pos: _mostrada,
      onTocar: _tocar,
      ultima: _ultima,
      numero: _numero,
      anima: _anima,
      escolhida: _escolhida,
      destinos: _escolhida == null ? 0 : _pos.destinos(_escolhida!),
      moviveis: livre && _escolhida == null && d == null ? _pos.moviveis : 0,
      tiraveis: _fechou == null ? 0 : _pos.tiraveis(_pos.vez.oposta),
      dica: d == null
          ? 0
          : _fechou != null
          ? 1 << d.tira!
          : (d.de == null ? 0 : 1 << d.de!) | 1 << d.para,
      pedidos: _pedidos,
      proibido: _proibido,
      tentativas: _tentativas,
      centro: _contagem == null
          ? null
          : CentroTrilha(
              _contagem!,
              rotulo: _contagem == 1 ? 'jogada' : 'jogadas',
            ),
    );
    final v = _partida.ganhador;
    final festa = v != null && (!_a.contraRival || v == _a.cor);
    // o Stack não muda de forma na hora da festa: o tabuleiro segue o mesmo
    return Stack(
      children: [
        tabuleiro,
        if (festa) const Positioned.fill(child: Confete()),
      ],
    );
  }

  Widget _botoes() {
    TomBotao se(bool vale, [TomBotao tom = TomBotao.normal]) =>
        vale ? tom : TomBotao.apagado;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        BotaoRedondo(
          icone: Icons.undo,
          nome: 'Desfazer a jogada',
          legenda: 'Desfazer',
          tom: se(_podeDesfazer),
          onTap: _desfazer,
        ),
        BotaoRedondo(
          icone: Icons.redo,
          nome: 'Refazer a jogada',
          legenda: 'Refazer',
          tom: se(_partida.podeRefazer),
          onTap: _refazer,
        ),
        BotaoRedondo(
          icone: Icons.lightbulb_outline,
          nome: 'Mostrar uma boa jogada',
          legenda: 'Dica',
          tom: se(_a.contraRival && _minhaVez && !_pausado, TomBotao.destaque),
          onTap: _pedirDica,
        ),
        BotaoRedondo(
          icone: _pausado ? Icons.play_arrow : Icons.pause,
          nome: _pausado ? 'Continuar' : 'Pausar',
          legenda: _pausado ? 'Continuar' : 'Pausar',
          tom: se(_a.relogio),
          onTap: _pausar,
        ),
        BotaoRedondo(
          icone: Icons.refresh,
          nome: 'Nova partida',
          legenda: 'Nova',
          onTap: _novaPartida,
        ),
      ],
    );
  }

  Widget _fichaDoRelogio() => ValueListenableBuilder(
    valueListenable: _restam,
    builder: (context, s, _) {
      final corre = _minhaVez && !_pausado;
      final cor = !corre
          ? AppColors.dim
          : s <= 10
          ? AppColors.danger
          : AppColors.text;
      return Container(
        margin: const EdgeInsets.only(left: 2, right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: corre && s <= 10 ? AppColors.danger : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              _pausado ? Icons.pause : Icons.timer_outlined,
              size: 16,
              color: corre ? AppColors.accent : AppColors.dim,
            ),
            const SizedBox(width: 4),
            Text(
              '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}',
              style: TextStyle(
                color: cor,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _cartaoFim(FimTrilha f) {
    final eu = _a.contraRival ? _a.cor : CorTrilha.preto;
    final acabou = _partida.ganhador != null;
    // contra o rival, quando ele vence é ele quem escolhe, e escolhe começar
    final escolho =
        !acabou &&
        f.vencedora != null &&
        (!_a.contraRival || f.vencedora == _a.cor);
    final proxima = _partida.comecoSugerido;
    String comeca(CorTrilha c) => _a.contraRival
        ? (c == _a.cor ? 'Eu começo' : 'O rival começa')
        : '${_nome(c)} começam';

    Widget botao(String texto, VoidCallback f, {bool forte = true}) {
      final filho = FittedBox(fit: BoxFit.scaleDown, child: Text(texto));
      return forte
          ? FilledButton(onPressed: f, child: filho)
          : OutlinedButton(onPressed: f, child: filho);
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.undo),
                  tooltip: 'Desfazer a jogada',
                  onPressed: _desfazer,
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _a.meta > 1
                          ? '${_nome(eu)} ${_partida.vitorias(eu)} × '
                                '${_partida.vitorias(eu.oposta)} '
                                '${_nome(eu.oposta)}'
                          : acabou
                          ? 'Fim da partida'
                          : 'Empate',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Nova partida',
                  onPressed: _novaPartida,
                ),
              ],
            ),
            if (!acabou)
              Text(
                escolho
                    ? _a.contraRival
                          ? 'Você venceu: escolha quem começa.'
                          : 'Quem venceu escolhe quem começa.'
                    : f.vencedora == null
                    ? 'Empate não conta. ${proxima == eu && _a.contraRival
                          ? 'Agora você começa.'
                          : _a.contraRival
                          ? 'Agora o rival começa.'
                          : 'Agora as ${_nome(proxima).toLowerCase()} começam.'}'
                    : 'O rival venceu e escolheu começar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.dim, fontSize: 14),
              ),
            const SizedBox(height: 8),
            if (acabou && _outroNivel != null)
              Row(
                children: [
                  Expanded(
                    child: botao(
                      'Tentar o ${niveisTrilha[_outroNivel! - 1]}',
                      () => _mudarNivel(_outroNivel!),
                      forte: false,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: botao('Jogar de novo', _novaPartida)),
                ],
              )
            else if (acabou)
              botao('Jogar de novo', _novaPartida)
            else if (!escolho)
              botao('Próxima rodada', () => _proximaRodada(proxima))
            else
              Row(
                children: [
                  Expanded(
                    child: botao(
                      comeca(eu.oposta),
                      () => _proximaRodada(eu.oposta),
                      forte: false,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: botao(comeca(eu), () => _proximaRodada(eu))),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// O aviso do alto: uma linha forte com o que fazer e outra com a explicação.
/// A altura é fixa, para o tabuleiro não mudar de tamanho a cada frase.
class _AvisoDaVez extends StatelessWidget {
  final (IconData, Color, String) agora, porque;
  const _AvisoDaVez({required this.agora, required this.porque});

  @override
  Widget build(BuildContext context) {
    final (icone, cor, texto) = agora;
    final (icone2, cor2, texto2) = porque;
    return Semantics(
      liveRegion: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: MediaQuery.textScalerOf(context).scale(74).clamp(74, 104),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: cor.withValues(alpha: .13),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cor, width: 1.4),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  Icon(icone, size: 20, color: cor),
                  const SizedBox(width: 7),
                  Text(
                    texto,
                    style: TextStyle(
                      color: cor == AppColors.dim ? AppColors.text : cor,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width - 60,
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 5),
                            child: Icon(icone2, size: 16, color: cor2),
                          ),
                        ),
                        TextSpan(text: texto2),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: cor2 == AppColors.dim
                          ? AppColors.dim
                          : AppColors.text,
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
