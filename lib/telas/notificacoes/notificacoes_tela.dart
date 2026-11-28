import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/notificacao.dart';
import '../../servicos/notificacao_service.dart';
import '../../servicos/preferencias.dart';
import '../../utils/formatadores.dart';
import '../../utils/mensagens.dart';
import '../../widgets/visual_app.dart';

/// Central de Notificações do paciente (criadas quando as consultas mudam).
class NotificacoesTela extends StatefulWidget {
  /// Permite injetar outra implementação (ex.: nos testes).
  final NotificacaoService? service;

  const NotificacoesTela({super.key, this.service});

  @override
  State<NotificacoesTela> createState() => _NotificacoesTelaState();
}

class _NotificacoesTelaState extends State<NotificacoesTela> {
  late final NotificacaoService _service = widget.service ?? NotificacaoService.instancia;

  List<Notificacao> _notificacoes = [];
  bool _carregando = true;
  bool _erro = false;

  int get _naoLidas => _notificacoes.where((n) => !n.lida).length;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = false;
    });
    try {
      final lista = await _service.listar();
      if (mounted) setState(() => _notificacoes = lista);
    } catch (_) {
      if (mounted) setState(() => _erro = true);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _abrir(Notificacao notificacao) async {
    if (!notificacao.lida) {
      try {
        await _service.marcarComoLida(notificacao.id);
        if (!mounted) return;
        setState(() {
          final i = _notificacoes.indexWhere((n) => n.id == notificacao.id);
          if (i != -1) _notificacoes[i] = notificacao.copyWith(lida: true);
        });
      } catch (_) {
        if (mounted) mostrarMensagem(context, 'Não foi possível atualizar a notificação.');
      }
    }
    if (notificacao.pedeAvaliacao && mounted) {
      Navigator.pushNamed(context, Rotas.avaliacaoConsulta);
    }
  }

  Future<void> _marcarTodas() async {
    try {
      await _service.marcarTodasComoLidas();
      if (!mounted) return;
      setState(() => _notificacoes = [for (final n in _notificacoes) n.copyWith(lida: true)]);
    } catch (_) {
      if (mounted) mostrarMensagem(context, 'Não foi possível atualizar as notificações.');
    }
  }

  /// Ícone e cores conforme o tipo de notificação.
  (IconData, Color, Color) _estilo(Notificacao n) => switch (n.titulo) {
        'Consulta agendada' => (Icons.calendar_today_outlined, CoresApp.azulTexto, CoresApp.azulClaro),
        'Consulta confirmada' => (Icons.check_rounded, CoresApp.ciano, CoresApp.cianoClaro),
        'Consulta cancelada' => (Icons.event_busy_outlined, const Color(0xFFC4321F), const Color(0xFFFDECEA)),
        'Avalie seu atendimento' => (Icons.star_outline_rounded, CoresApp.verde, CoresApp.verdeClaro),
        _ => (Icons.notifications_none_rounded, CoresApp.cinza, const Color(0xFFF1F3F8)),
      };

  String _quando(DateTime data) {
    final hoje = DateUtils.dateOnly(DateTime.now());
    final dia = DateUtils.dateOnly(data);
    if (dia == hoje) return formatarHora(TimeOfDay.fromDateTime(data));
    if (dia == DateUtils.addDaysToDate(hoje, -1)) return 'Ontem';
    final mes = mesAbreviado(data).toLowerCase();
    return data.year == hoje.year ? '${data.day} $mes' : '${data.day} $mes ${data.year}';
  }

  String _grupo(DateTime data) {
    final hoje = DateUtils.dateOnly(DateTime.now());
    final dias = hoje.difference(DateUtils.dateOnly(data)).inDays;
    if (dias <= 0) return 'Hoje';
    if (dias < 7) return 'Esta semana';
    if (data.year == hoje.year && data.month == hoje.month) return 'Este mês';
    return 'Anteriores';
  }

  Widget _item(Notificacao n, {required bool silencioso}) {
    // No Modo Silencioso os destaques de "não lida" somem (a notificação continua na lista).
    final destacar = !n.lida && !silencioso;
    final (icone, cor, fundo) = _estilo(n);
    return Material(
      color: destacar ? CoresApp.fundoSuave(context, const Color(0xFFF5F7FF), CoresApp.azul) : Colors.transparent,
      child: InkWell(
        onTap: () => _abrir(n),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TileIcone(icone: icone, cor: cor, fundo: fundo),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            n.titulo,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: destacar ? FontWeight.w700 : FontWeight.w600,
                              color: context.cores.texto,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(_quando(n.dataEnvio), style: TextStyle(fontSize: 12, color: context.cores.textoSecundario)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      n.mensagem,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, height: 1.4, color: context.cores.textoSecundario),
                    ),
                    if (n.pedeAvaliacao) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Avaliar agora',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CoresApp.textoCor(context, CoresApp.azulTexto),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (destacar)
                Semantics(
                  key: const ValueKey('nao-lida'),
                  label: 'Não lida',
                  child: Container(
                    margin: const EdgeInsets.only(top: 6),
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: CoresApp.azul, shape: BoxShape.circle),
                  ),
                )
              else
                const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avisoSilencioso() {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.only(left: 14, right: 4, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: context.cores.superficieAlternativa,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_off_outlined, size: 20, color: context.cores.textoSecundario),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Modo silencioso ligado: alertas ocultos.',
              style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
            ),
          ),
          TextButton(
            onPressed: () => Preferencias.instancia.definirModoSilencioso(false),
            child: const Text('Desligar'),
          ),
        ],
      ),
    );
  }

  Widget _lista(bool silencioso) {
    if (_carregando) return const Center(child: CircularProgressIndicator());
    if (_erro) {
      return Center(
        child: TextButton.icon(
          onPressed: _carregar,
          icon: const Icon(Icons.refresh),
          label: const Text('Não foi possível carregar. Tentar de novo'),
        ),
      );
    }
    if (_notificacoes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Você não tem notificações. Elas aparecem aqui quando suas consultas mudam.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.cores.textoSecundario),
          ),
        ),
      );
    }
    final grupos = <String, List<Notificacao>>{};
    for (final n in _notificacoes) {
      grupos.putIfAbsent(_grupo(n.dataEnvio), () => []).add(n);
    }
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          if (silencioso) _avisoSilencioso(),
          for (final MapEntry(key: titulo, value: itens) in grupos.entries) ...[
            Padding(padding: const EdgeInsets.only(top: 14, bottom: 8), child: TituloSecao(titulo)),
            CartaoApp(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, n) in itens.indexed) ...[
                    if (i > 0) Divider(height: 1, color: context.cores.borda),
                    _item(n, silencioso: silencioso),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Preferencias.instancia,
      builder: (context, _) {
        final silencioso = Preferencias.instancia.modoSilencioso;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 44,
                            child: Navigator.canPop(context)
                                ? BotaoCircular(
                                    icone: Icons.chevron_left_rounded,
                                    dica: 'Voltar',
                                    onPressed: () => Navigator.maybePop(context),
                                  )
                                : null,
                          ),
                          Expanded(
                            child: Text(
                              'Notificações',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: context.cores.texto),
                            ),
                          ),
                          SizedBox(
                            width: 44,
                            child: _naoLidas > 0
                                ? IconButton(
                                    tooltip: 'Marcar todas como lidas',
                                    onPressed: _marcarTodas,
                                    icon: Icon(Icons.done_all_rounded, color: CoresApp.textoCor(context, CoresApp.azulTexto)),
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                    Expanded(child: _lista(silencioso)),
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
