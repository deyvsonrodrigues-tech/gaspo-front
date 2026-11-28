import 'package:flutter/material.dart';

import '../app/rotas.dart';
import '../app/tema.dart';
import '../servicos/notificacao_service.dart';
import '../servicos/preferencias.dart';

/// Sino do cabeçalho do Início, com o número de notificações não lidas.
/// No Modo Silencioso o contador some.
class SinoNotificacoes extends StatefulWidget {
  /// Sobre fundo claro (cartão branco) em vez do cabeçalho azul.
  final bool fundoClaro;

  const SinoNotificacoes({super.key, this.fundoClaro = false});

  @override
  State<SinoNotificacoes> createState() => _SinoNotificacoesState();
}

class _SinoNotificacoesState extends State<SinoNotificacoes> {
  int _naoLidas = 0;

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  Future<void> _atualizar() async {
    try {
      final quantidade = await NotificacaoService.instancia.contarNaoLidas();
      if (mounted) setState(() => _naoLidas = quantidade);
    } catch (_) {}
  }

  Future<void> _abrir() async {
    await Navigator.pushNamed(context, Rotas.notificacoes);
    _atualizar();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Preferencias.instancia,
      builder: (context, _) {
        final silencioso = Preferencias.instancia.modoSilencioso;
        final mostrarContador = !silencioso && _naoLidas > 0;
        return Semantics(
          button: true,
          label: mostrarContador ? 'Notificações, $_naoLidas não lidas' : 'Notificações',
          excludeSemantics: true,
          child: Material(
            color: widget.fundoClaro ? context.cores.superficie : Colors.white.withValues(alpha: 0.14),
            shape: CircleBorder(
              side: BorderSide(color: widget.fundoClaro ? context.cores.borda : Colors.white.withValues(alpha: 0.25)),
            ),
            child: InkWell(
              onTap: _abrir,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      silencioso ? Icons.notifications_off_outlined : Icons.notifications_none,
                      color: widget.fundoClaro ? context.cores.texto : Colors.white,
                      size: 22,
                    ),
                    if (mostrarContador)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD92D20),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: widget.fundoClaro ? context.cores.superficie : const Color(0xFF203A86),
                              width: 2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _naoLidas > 9 ? '9+' : '$_naoLidas',
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
