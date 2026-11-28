import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../dados/dados_exemplo.dart';
import '../../utils/mensagens.dart';
import '../../widgets/visual_app.dart';

/// Minha unidade: mapa ilustrado, endereço, telefone, horário e atalho para a Ajuda.
class LocalizacaoTela extends StatelessWidget {
  const LocalizacaoTela({super.key});

  static const double _alturaMapa = 300;

  Future<void> _copiar(BuildContext context, String rotulo, String valor) async {
    await Clipboard.setData(ClipboardData(text: valor));
    if (context.mounted) mostrarMensagem(context, '$rotulo copiado.');
  }

  Widget _linha(
    BuildContext context, {
    required IconData icone,
    required Color cor,
    required Color fundo,
    required String rotulo,
    required String valor,
    bool copiar = false,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
      child: Row(
        children: [
          TileIcone(icone: icone, cor: cor, fundo: fundo),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rotulo, style: TextStyle(fontSize: 12, color: context.cores.textoSecundario)),
                Text(valor, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto)),
              ],
            ),
          ),
          if (copiar)
            IconButton(
              tooltip: 'Copiar $rotulo',
              onPressed: () => _copiar(context, rotulo, valor),
              icon: Icon(Icons.copy_rounded, size: 20, color: context.cores.textoSecundario),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unidade = unidadeSaude;
    final linhas = [
      _linha(
        context,
        icone: Icons.place_outlined,
        cor: CoresApp.azulTexto,
        fundo: CoresApp.azulClaro,
        rotulo: 'Endereço',
        valor: unidade.endereco,
        copiar: true,
      ),
      if (unidade.telefone != null)
        _linha(
          context,
          icone: Icons.phone_outlined,
          cor: CoresApp.verde,
          fundo: CoresApp.verdeClaro,
          rotulo: 'Telefone',
          valor: unidade.telefone!,
          copiar: true,
        ),
      if (unidade.horarioFuncionamento != null)
        _linha(
          context,
          icone: Icons.schedule_rounded,
          cor: CoresApp.ciano,
          fundo: CoresApp.cianoClaro,
          rotulo: 'Funcionamento',
          valor: unidade.horarioFuncionamento!,
        ),
    ];

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // MAPA ILUSTRADO COM O PINO DA UNIDADE
            SizedBox(
              height: _alturaMapa,
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _PintorMapa(escuro: context.temaEscuro))),
                  const Align(alignment: Alignment(0, -0.25), child: _Pino()),
                  if (Navigator.canPop(context))
                    Positioned(
                      left: 16,
                      top: MediaQuery.paddingOf(context).top + 12,
                      child: BotaoCircular(
                        icone: Icons.chevron_left_rounded,
                        dica: 'Voltar',
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    ),
                ],
              ),
            ),
            // FOLHA COM OS DADOS, SOBREPOSTA AO MAPA
            Transform.translate(
              offset: const Offset(0, -28),
              child: Container(
                decoration: BoxDecoration(
                  color: context.cores.fundo,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Sua Unidade de Saúde', style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
                        Text(
                          unidade.nome ?? 'Unidade de Saúde',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: context.cores.tituloForte,
                          ),
                        ),
                        const SizedBox(height: 16),
                        CartaoApp(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (final (i, linha) in linhas.indexed) ...[
                                if (i > 0) Divider(height: 1, color: context.cores.borda),
                                linha,
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        CartaoApp(
                          onTap: () => Navigator.pushNamed(context, Rotas.ajuda),
                          child: Row(
                            children: [
                              const TileIcone(
                                icone: Icons.help_outline_rounded,
                                cor: CoresApp.cinza,
                                fundo: Color(0xFFF1F3F8),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Dúvidas frequentes',
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto),
                                    ),
                                    Text(
                                      'Como agendar, cancelar e avaliar',
                                      style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: context.cores.textoFraco),
                            ],
                          ),
                        ),
                      ],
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

/// Pino azul com a cruz do GASPO e um halo.
class _Pino extends StatelessWidget {
  const _Pino();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Local da unidade no mapa',
      child: SizedBox(
        width: 80,
        height: 90,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 22,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(shape: BoxShape.circle, color: CoresApp.azul.withValues(alpha: 0.14)),
              ),
            ),
            Transform.rotate(
              angle: -0.785398, // 45°: a ponta da gota fica para baixo
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: CoresApp.azul,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                  boxShadow: [BoxShadow(color: CoresApp.azul.withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 8))],
                ),
                child: Transform.rotate(
                  angle: 0.785398,
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mapa ilustrativo (ruas e quadras), sem dados de mapa reais.
class _PintorMapa extends CustomPainter {
  final bool escuro;

  const _PintorMapa({required this.escuro});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = escuro ? const Color(0xFF1A2236) : const Color(0xFFE9EDF5));

    final quadra = Paint()..color = escuro ? const Color(0xFF203A2E) : const Color(0xFFD8F0E3);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.36, h * 0.53, w * 0.15, h * 0.15), const Radius.circular(6)), quadra);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.72, h * 0.27, w * 0.18, h * 0.13), const Radius.circular(6)),
      Paint()..color = escuro ? const Color(0xFF26324D) : const Color(0xFFDCE4FF),
    );

    final rua = Paint()
      ..color = escuro ? const Color(0xFF2A3350) : Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    rua.strokeWidth = 16;
    canvas.drawLine(Offset(-10, h * 0.30), Offset(w + 10, h * 0.20), rua);
    canvas.drawLine(Offset(-10, h * 0.67), Offset(w + 10, h * 0.77), rua);
    canvas.drawLine(Offset(w * 0.20, -10), Offset(w * 0.31, h + 10), rua);
    canvas.drawLine(Offset(w * 0.67, -10), Offset(w * 0.59, h + 10), rua);
    canvas.drawLine(Offset(-10, h * 0.50), Offset(w + 10, h * 0.47), rua);
    rua.strokeWidth = 10;
    canvas.drawLine(Offset(-10, h * 0.83), Offset(w * 0.46, h * 0.40), rua);
    canvas.drawLine(Offset(w * 0.46, h * 0.40), Offset(w + 10, h * 0.07), rua);
  }

  @override
  bool shouldRepaint(_PintorMapa oldDelegate) => oldDelegate.escuro != escuro;
}
