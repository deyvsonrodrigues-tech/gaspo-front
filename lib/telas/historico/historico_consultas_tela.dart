import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/consulta.dart';
import '../../servicos/consulta_service.dart';
import '../../utils/formatadores.dart';
import '../../utils/mensagens.dart';
import '../../widgets/consulta_widgets.dart';
import '../../widgets/gaspo_bottom_nav.dart';
import '../../widgets/visual_app.dart';

/// Consultas do paciente: as próximas (agendadas e confirmadas) e o histórico
/// (realizadas e canceladas), em duas abas.
class HistoricoConsultasTela extends StatefulWidget {
  final ConsultaService? service;
  const HistoricoConsultasTela({super.key, this.service});

  @override
  State<HistoricoConsultasTela> createState() => _HistoricoConsultasTelaState();
}

class _HistoricoConsultasTelaState extends State<HistoricoConsultasTela> {
  static const List<String> _diasDaSemana = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];
  static const List<String> _meses = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  late final ConsultaService _service = widget.service ?? ConsultaService.instancia;
  bool _mostrarHistorico = false;
  List<Consulta>? _ativas;
  List<Consulta>? _historico;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final ativas = await _service.listarAtivas();
      final historico = await _service.listarHistorico();
      if (!mounted) return;
      setState(() {
        _ativas = ativas;
        _historico = historico;
        _erro = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Não foi possível carregar suas consultas.');
    }
  }

  bool _podeCancelar(Consulta c) => c.status == StatusConsulta.agendada && c.dataHora.isAfter(DateTime.now());

  Future<void> _cancelar(Consulta consulta) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar consulta?'),
        content: Text(
          'A consulta com ${consulta.nomeProfissional} será cancelada e o horário '
          'ficará livre para outros pacientes.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: GaspoCores.statusCancelada),
            child: const Text('Cancelar consulta'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;

    try {
      await _service.cancelar(consulta.id);
      if (!mounted) return;
      mostrarMensagem(context, 'Consulta cancelada');
      await _carregar();
    } on AgendamentoException catch (e) {
      if (mounted) mostrarMensagem(context, e.mensagem);
    }
  }

  void _abrirDetalhes(Consulta consulta) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.cores.superficie,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Detalhes da consulta',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.cores.tituloForte),
              ),
              const SizedBox(height: 12),
              ...detalhesConsulta(consulta),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Agrupamento ----------

  /// Próximas: "Esta semana" e depois por mês; histórico: por mês.
  String _grupo(Consulta c, {required bool proximas}) {
    final hoje = DateUtils.dateOnly(DateTime.now());
    final dia = DateUtils.dateOnly(c.dataHora);
    if (proximas && dia.difference(hoje).inDays < 7) return 'Esta semana';
    final mes = _meses[dia.month - 1];
    return dia.year == hoje.year ? mes : '$mes de ${dia.year}';
  }

  String _resumo(Consulta c) {
    final partes = [
      ?c.especialidadeProfissional,
      _diasDaSemana[c.dataHora.weekday - 1],
      formatarHora(TimeOfDay.fromDateTime(c.dataHora)),
    ];
    return partes.join(' · ');
  }

  // ---------- Partes da tela ----------

  Widget _topo() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Consultas',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: context.cores.tituloForte,
              ),
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () => Navigator.pushNamed(context, Rotas.agendamento),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Agendar'),
            style: FilledButton.styleFrom(
              backgroundColor: CoresApp.fundoSuave(context, CoresApp.azulClaro, CoresApp.azul),
              foregroundColor: CoresApp.textoCor(context, CoresApp.azulTexto),
              textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  /// Duas abas lado a lado, com a escolhida em destaque.
  Widget _segmento() {
    Widget opcao(String rotulo, bool historico) {
      final selecionado = _mostrarHistorico == historico;
      return Expanded(
        child: Semantics(
          selected: selecionado,
          button: true,
          child: GestureDetector(
            onTap: () => setState(() => _mostrarHistorico = historico),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selecionado ? context.cores.superficie : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                boxShadow: [
                  if (selecionado)
                    BoxShadow(
                      color: const Color(0xFF0F1730).withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                ],
              ),
              child: Text(
                rotulo,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selecionado ? context.cores.texto : context.cores.textoSecundario,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.cores.superficieAlternativa,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.cores.borda),
      ),
      child: Row(children: [opcao('Próximas', false), opcao('Histórico', true)]),
    );
  }

  Widget _cartao(Consulta consulta, {required bool proxima}) {
    final podeCancelar = proxima && _podeCancelar(consulta);
    final podeAvaliar = consulta.status == StatusConsulta.finalizada;
    final endereco = consulta.enderecoUnidade;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CartaoApp(
        onTap: () => _abrirDetalhes(consulta),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                BlocoData(data: consulta.dataHora, apagado: !proxima),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        consulta.nomeProfissional,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto),
                      ),
                      Text(_resumo(consulta), style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SeloConsulta(status: consulta.status),
              ],
            ),
            if (proxima && endereco != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: context.cores.superficieAlternativa,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.place_outlined, size: 16, color: context.cores.textoSecundario),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(endereco, style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
                    ),
                  ],
                ),
              ),
            ],
            if (proxima || podeAvaliar) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (podeCancelar) ...[
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _cancelar(consulta),
                        style: FilledButton.styleFrom(
                          backgroundColor: CoresApp.fundoSuave(
                            context,
                            const Color(0xFFFDECEA),
                            const Color(0xFFC4321F),
                          ),
                          foregroundColor: CoresApp.textoCor(context, const Color(0xFFC4321F)),
                          minimumSize: const Size.fromHeight(42),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, podeAvaliar ? Rotas.avaliacaoConsulta : Rotas.localizacao),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.cores.texto,
                        side: BorderSide(color: context.cores.borda),
                        minimumSize: const Size.fromHeight(42),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text(podeAvaliar ? 'Avaliar' : 'Ver unidade'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _vazio(String mensagem, {bool comAgendar = false}) {
    return SizedBox(
      width: double.infinity,
      child: CartaoApp(
        child: Column(
          children: [
            const TileIcone(
              icone: Icons.event_available_rounded,
              cor: CoresApp.azulTexto,
              fundo: CoresApp.azulClaro,
              tamanho: 48,
            ),
            const SizedBox(height: 10),
            Text(
              mensagem,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: context.cores.textoSecundario),
            ),
            if (comAgendar)
              TextButton(
                onPressed: () => Navigator.pushNamed(context, Rotas.agendamento),
                child: const Text('Agendar consulta'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _conteudo() {
    if (_erro != null) {
      return Column(
        children: [
          _vazio(_erro!),
          TextButton(onPressed: _carregar, child: const Text('Tentar novamente')),
        ],
      );
    }
    final lista = _mostrarHistorico ? _historico : _ativas;
    if (lista == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (lista.isEmpty) {
      return _mostrarHistorico
          ? _vazio('Suas consultas realizadas e canceladas aparecem aqui.')
          : _vazio('Nenhuma consulta marcada.', comAgendar: true);
    }

    final proximas = !_mostrarHistorico;
    final grupos = <String, List<Consulta>>{};
    for (final c in lista) {
      grupos.putIfAbsent(_grupo(c, proximas: proximas), () => []).add(c);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final MapEntry(key: titulo, value: consultas) in grupos.entries) ...[
          Padding(padding: const EdgeInsets.only(top: 4, bottom: 10), child: TituloSecao(titulo)),
          for (final c in consultas) _cartao(c, proxima: proximas),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _topo(),
                Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 12), child: _segmento()),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _carregar,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      child: _conteudo(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const GaspoBottomNav(currentIndex: GaspoBottomNav.historico),
    );
  }
}
