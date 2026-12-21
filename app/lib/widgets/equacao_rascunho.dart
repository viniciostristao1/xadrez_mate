import 'package:flutter/material.dart';

import '../engine/equacao.dart';
import '../engine/equacao_rascunho.dart';
import '../theme/app_colors.dart';
import 'equacao_cartas.dart';

/// Abre a folha de rascunho (divisão e raiz) com os números da [mao].
Future<void> abrirRascunho(BuildContext context, Mao mao) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.9,
        child: _FolhaDeRascunho(mao: mao),
      ),
    );

class _FolhaDeRascunho extends StatefulWidget {
  final Mao mao;
  const _FolhaDeRascunho({required this.mao});

  @override
  State<_FolhaDeRascunho> createState() => _FolhaDeRascunhoState();
}

class _FolhaDeRascunhoState extends State<_FolhaDeRascunho> {
  bool _raiz = false;
  final _escolhidos = <int>[]; // índices na mão, na ordem do toque

  void _tocar(int i) => setState(() {
        if (_escolhidos.contains(i)) {
          _escolhidos.remove(i);
        } else {
          if (_escolhidos.length >= (_raiz ? 1 : 2)) _escolhidos.removeAt(0);
          _escolhidos.add(i);
        }
      });

  Rascunho? get _folha {
    final v = [for (final i in _escolhidos) widget.mao.numeros[i].valor];
    if (_raiz) return v.length == 1 ? rascunhoRaiz(v[0]) : null;
    return v.length == 2 ? rascunhoDivisao(v[0], v[1]) : null;
  }

  @override
  Widget build(BuildContext context) {
    final folha = _folha;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: AppColors.border, width: 2)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        children: [
          Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(3))),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text('Rascunho',
                      style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('÷ Divisão')),
              ButtonSegment(value: true, label: Text('√ Raiz')),
            ],
            selected: {_raiz},
            onSelectionChanged: (s) => setState(() {
              _raiz = s.first;
              _escolhidos.clear();
            }),
          ),
          const SizedBox(height: 10),
          Text(
              _raiz
                  ? 'Toque num número da sua mão'
                  : 'Toque em dois números da sua mão: o 1º é dividido pelo 2º',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.dim, fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < widget.mao.numeros.length; i++)
                _cartaEscolhivel(i),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: folha == null ? _folhaVazia() : _folhaPronta(folha),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartaEscolhivel(int i) {
    final pos = _escolhidos.indexOf(i);
    final sel = pos >= 0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: sel
                ? [BoxShadow(color: AppColors.accent, spreadRadius: 3)]
                : null,
          ),
          child: CartaEq.numero(widget.mao.numeros[i],
              key: ValueKey('rasc$i'),
              largura: 56,
              onTap: () => _tocar(i)),
        ),
        if (sel && !_raiz)
          Positioned(
            right: -6,
            top: -8,
            child: CircleAvatar(
              radius: 10,
              backgroundColor: AppColors.accent,
              child: Text('${pos + 1}º',
                  style: const TextStyle(
                      color: Colors.black,
                      fontSize: 10,
                      fontWeight: FontWeight.w900)),
            ),
          ),
      ],
    );
  }

  Widget _folhaVazia() => _Papel(
        linhas: [
          _raiz
              ? 'Toque num número para ver a raiz.'
              : 'Toque em dois números para ver a divisão.',
        ],
      );

  Widget _folhaPronta(Rascunho f) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Papel(titulo: f.titulo, linhas: f.linhas, resultado: f.resultado),
          if (f.dica != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: 'Dica: ',
                    style: TextStyle(
                        color: AppColors.accent, fontWeight: FontWeight.w800)),
                TextSpan(text: f.dica!),
              ]), style: TextStyle(color: AppColors.text, fontSize: 14)),
            ),
          const SizedBox(height: 8),
          _raiz ? _tabelaRaizes() : _tabelaFracoes(),
        ],
      );

  Widget _tabela(List<String> itens) => Wrap(
        spacing: 6,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children: [
          for (final t in itens)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(t,
                  style: TextStyle(color: AppColors.dim, fontSize: 13)),
            ),
        ],
      );

  Widget _tabelaFracoes() => _tabela(const [
        '½ = 0,5',
        '¼ = 0,25',
        '¾ = 0,75',
        '⅛ = 0,125',
        '⅕ = 0,2',
        '⅓ ≈ 0,33',
      ]);

  Widget _tabelaRaizes() => _tabela(const [
        '√2 ≈ 1,41',
        '√3 ≈ 1,73',
        '√5 ≈ 2,24',
        '√6 ≈ 2,45',
        '√7 ≈ 2,65',
        '√8 ≈ 2,83',
        '√10 ≈ 3,16',
      ]);
}

/// Folha pautada, com margem vermelha, onde as linhas são escritas.
class _Papel extends StatelessWidget {
  final String? titulo;
  final List<String> linhas;
  final String? resultado;
  const _Papel({this.titulo, required this.linhas, this.resultado});

  static const _altura = 26.0;
  static const _tinta = Color(0xFF2A2F45);

  Widget _linha(String t, {bool forte = false}) {
    final estilo = TextStyle(
        color: _tinta,
        fontFamily: 'monospace',
        fontSize: forte ? 16 : 14,
        fontWeight: forte ? FontWeight.w800 : FontWeight.w500,
        height: 1);
    final partes = <InlineSpan>[];
    var ultimo = 0;
    for (final m in RegExp(r'\([^)]*\)|sobra [^\n]*').allMatches(t)) {
      if (m.start > ultimo) {
        partes.add(TextSpan(text: t.substring(ultimo, m.start)));
      }
      partes.add(TextSpan(
          text: m.group(0),
          style: const TextStyle(color: Color(0xFFB3202E))));
      ultimo = m.end;
    }
    if (ultimo < t.length) partes.add(TextSpan(text: t.substring(ultimo)));
    return SizedBox(
      height: _altura,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text.rich(TextSpan(children: partes), style: estilo),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final itens = <Widget>[
      if (titulo != null) _linha(titulo!, forte: true),
      for (final l in linhas) _linha(l),
      if (resultado != null) _linha(resultado!, forte: true),
    ];
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF3),
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
              color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: CustomPaint(
        painter: _Pauta(itens.length),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 6, 10, 6),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: itens),
        ),
      ),
    );
  }
}

class _Pauta extends CustomPainter {
  final int n;
  _Pauta(this.n);

  @override
  void paint(Canvas c, Size t) {
    final azul = Paint()
      ..color = const Color(0xFFBCD3EF)
      ..strokeWidth = 1;
    for (var i = 0; i < n; i++) {
      final y = 6 + (i + 1) * _Papel._altura;
      c.drawLine(Offset(0, y), Offset(t.width, y), azul);
    }
    c.drawLine(
        const Offset(30, 0),
        Offset(30, t.height),
        Paint()
          ..color = const Color(0xFFE9A3A3)
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_Pauta o) => o.n != n;
}
