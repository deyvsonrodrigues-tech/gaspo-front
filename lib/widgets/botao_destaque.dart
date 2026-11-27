import 'package:flutter/material.dart';

/// Botão de ação principal com gradiente: sobe um pouco ao passar o mouse,
/// afunda ao clicar e mostra um indicador enquanto [carregando].
class BotaoDestaque extends StatefulWidget {
  final String texto;
  final VoidCallback? onPressed;
  final bool carregando;

  const BotaoDestaque({
    super.key,
    required this.texto,
    required this.onPressed,
    this.carregando = false,
  });

  @override
  State<BotaoDestaque> createState() => _BotaoDestaqueState();
}

class _BotaoDestaqueState extends State<BotaoDestaque> {
  bool _sobre = false;
  bool _pressionado = false;

  bool get _ativo => widget.onPressed != null && !widget.carregando;

  @override
  Widget build(BuildContext context) {
    final escala = !_ativo
        ? 1.0
        : _pressionado
            ? 0.97
            : _sobre
                ? 1.015
                : 1.0;
    return MouseRegion(
      onEnter: (_) => setState(() => _sobre = true),
      onExit: (_) => setState(() {
        _sobre = false;
        _pressionado = false;
      }),
      child: Listener(
        onPointerDown: (_) => setState(() => _pressionado = true),
        onPointerUp: (_) => setState(() => _pressionado = false),
        onPointerCancel: (_) => setState(() => _pressionado = false),
        child: AnimatedScale(
          scale: escala,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF3B6BFF), Color(0xFF002BFF), Color(0xFF2A1FD0)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF002BFF).withValues(alpha: _sobre && _ativo ? 0.45 : 0.28),
                  blurRadius: _sobre && _ativo ? 28 : 16,
                  offset: Offset(0, _sobre && _ativo ? 12 : 6),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: widget.carregando ? null : widget.onPressed,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white70,
                overlayColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: widget.carregando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.texto,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                        ),
                        AnimatedPadding(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOut,
                          padding: EdgeInsets.only(left: _sobre ? 14 : 8),
                          child: const Icon(Icons.arrow_forward_rounded, size: 20),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
