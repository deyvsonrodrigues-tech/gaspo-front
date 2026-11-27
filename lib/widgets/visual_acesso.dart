import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../app/tema.dart';
import 'fundo_login.dart';

// Peças visuais das telas de acesso (Entrada, Login e Cadastro): fundo
// ilustrado, cartão de vidro fosco, campos e a apresentação do app.

/// A partir desta largura a apresentação do app aparece ao lado do cartão.
const double larguraAcessoDividida = 960;

/// Faz [child] surgir subindo e aparecendo, na vez de número [ordem].
class Surgir extends StatefulWidget {
  final int ordem;
  final Widget child;

  const Surgir({super.key, this.ordem = 0, required this.child});

  @override
  State<Surgir> createState() => _SurgirState();
}

class _SurgirState extends State<Surgir> with SingleTickerProviderStateMixin {
  static const _duracao = 550;

  // O atraso faz parte da animação (um Interval), sem timers soltos.
  late final int _atraso = 90 * widget.ordem;
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _atraso + _duracao),
  )..forward();
  late final Animation<double> _curva = CurvedAnimation(
    parent: _controle,
    curve: Interval(_atraso / (_atraso + _duracao), 1, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curva,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(_curva),
        child: widget.child,
      ),
    );
  }
}

/// Botão redondo de voltar, translúcido sobre o fundo.
class BotaoVoltarVidro extends StatelessWidget {
  final VoidCallback? onPressed;

  const BotaoVoltarVidro({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Voltar',
      child: Material(
        color: Colors.white.withValues(alpha: 0.12),
        shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.25))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed ?? () => Navigator.maybePop(context),
          child: const Padding(
            padding: EdgeInsets.all(10),
            child: Icon(Icons.keyboard_double_arrow_left, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }
}

/// Cartão de vidro fosco (desfoque + transparência) que segura o conteúdo.
class CartaoVidro extends StatelessWidget {
  final Widget child;
  final double larguraMaxima;

  const CartaoVidro({super.key, required this.child, this.larguraMaxima = 440});

  @override
  Widget build(BuildContext context) {
    final escuro = context.temaEscuro;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: larguraMaxima),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF000820).withValues(alpha: 0.35),
              blurRadius: 60,
              offset: const Offset(0, 30),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              padding: const EdgeInsets.fromLTRB(28, 30, 28, 22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: escuro
                      ? [
                          const Color(0xFF10193A).withValues(alpha: 0.82),
                          const Color(0xFF0B1230).withValues(alpha: 0.74),
                        ]
                      : [Colors.white.withValues(alpha: 0.94), const Color(0xFFF5F7FF).withValues(alpha: 0.86)],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: escuro ? 0.12 : 0.6)),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Decoração dos campos dentro do [CartaoVidro].
InputDecoration decoracaoCampoAcesso(
  BuildContext context,
  String label,
  IconData icone, {
  String? dica,
  Widget? sufixo,
}) {
  final escuro = context.temaEscuro;
  OutlineInputBorder borda(Color cor, [double largura = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: cor, width: largura),
  );
  return InputDecoration(
    labelText: label,
    hintText: dica,
    labelStyle: TextStyle(color: context.cores.textoSecundario, fontWeight: FontWeight.w500),
    floatingLabelStyle: TextStyle(color: context.cores.destaque, fontWeight: FontWeight.w600),
    prefixIcon: Padding(
      padding: const EdgeInsets.only(left: 14, right: 10),
      child: Icon(icone, color: context.cores.titulo),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 48),
    suffixIcon: sufixo,
    filled: true,
    fillColor: escuro ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF3F5FC),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    border: borda(Colors.transparent),
    enabledBorder: borda(escuro ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE3E7F3)),
    focusedBorder: borda(context.cores.destaque, 2),
    errorBorder: borda(Colors.red.shade400),
    focusedErrorBorder: borda(Colors.red.shade400, 2),
  );
}

/// Selo que diz por qual perfil a pessoa está entrando.
class SeloAcesso extends StatelessWidget {
  final IconData icone;
  final String texto;

  const SeloAcesso({super.key, required this.icone, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: GaspoCores.azul.withValues(alpha: context.temaEscuro ? 0.25 : 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 18, color: context.cores.destaque),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              texto,
              style: TextStyle(fontSize: 13, color: context.cores.destaque, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Título e subtítulo no topo do cartão.
class CabecalhoCartao extends StatelessWidget {
  final String titulo;
  final String subtitulo;

  const CabecalhoCartao({super.key, required this.titulo, required this.subtitulo});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: context.cores.tituloForte,
          ),
        ),
        const SizedBox(height: 6),
        Text(subtitulo, style: TextStyle(fontSize: 15, color: context.cores.textoSecundario, height: 1.45)),
      ],
    );
  }
}

/// Apresentação do app (lado esquerdo, em telas largas).
class ApresentacaoGaspo extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final List<(IconData, String, String)> recursos;

  const ApresentacaoGaspo({
    super.key,
    this.titulo = 'Sua saúde pública,\nconectada.',
    this.subtitulo = 'Consultas, avisos e o atendimento da sua Unidade de Saúde\nreunidos num só lugar.',
    this.recursos = const [
      (Icons.event_available_rounded, 'Agende sem filas', 'Escolha o profissional, o dia e o horário.'),
      (Icons.notifications_active_outlined, 'Fique por dentro', 'Receba avisos quando sua consulta mudar.'),
      (Icons.badge_outlined, 'Acesso pelo CPF', 'Sem e-mail para lembrar: CPF e senha bastam.'),
    ],
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Surgir(child: Image.asset('assets/logo_gaspo_horizontal_escuro.png', height: 64)),
        const SizedBox(height: 40),
        Surgir(
          ordem: 1,
          child: Text(
            titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 52,
              height: 1.08,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.5,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Surgir(
          ordem: 2,
          child: Text(
            subtitulo,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 18, height: 1.5),
          ),
        ),
        const SizedBox(height: 44),
        for (final (i, (icone, rotulo, texto)) in recursos.indexed)
          Surgir(ordem: 3 + i, child: _recurso(icone, rotulo, texto)),
      ],
    );
  }

  Widget _recurso(IconData icone, String rotulo, String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Icon(icone, color: const Color(0xFFA5F3FC), size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rotulo,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(texto, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Estrutura das telas de acesso: fundo ilustrado, apresentação à esquerda
/// em telas largas (no celular, logo e frase no topo) e o [cartao].
class LayoutAcesso extends StatelessWidget {
  final Widget cartao;
  final Widget apresentacao;
  final bool mostrarVoltar;

  const LayoutAcesso({
    super.key,
    required this.cartao,
    this.apresentacao = const ApresentacaoGaspo(),
    this.mostrarVoltar = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF00113F),
      resizeToAvoidBottomInset: true,
      body: FundoLogin(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final largo = constraints.maxWidth >= larguraAcessoDividida;
              final margem = largo ? 64.0 : 20.0;
              final topo = largo ? 32.0 : (mostrarVoltar ? 72.0 : 32.0);
              return Stack(
                children: [
                  SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(margem, topo, margem, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight - topo - 24),
                      child: Center(
                        child: largo
                            ? ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 1180),
                                child: Row(
                                  children: [
                                    Expanded(child: apresentacao),
                                    const SizedBox(width: 64),
                                    Surgir(ordem: 1, child: cartao),
                                  ],
                                ),
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Surgir(child: Image.asset('assets/logo_gaspo_horizontal_escuro.png', height: 52)),
                                  const SizedBox(height: 8),
                                  Surgir(
                                    child: Text(
                                      'Sua saúde pública, conectada.',
                                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 15),
                                    ),
                                  ),
                                  const SizedBox(height: 28),
                                  Surgir(ordem: 1, child: cartao),
                                ],
                              ),
                      ),
                    ),
                  ),
                  if (mostrarVoltar) Positioned(top: 16, left: largo ? 24 : 16, child: const BotaoVoltarVidro()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
