import 'package:flutter/material.dart';

import '../../app/tema.dart';
import '../../modelos/consulta.dart';
import '../../servicos/consulta_service.dart';
import '../../utils/mensagens.dart';
import '../../utils/formatadores.dart';
import '../../widgets/consulta_widgets.dart';
import '../../widgets/estrutura_funcionario.dart';
import '../../widgets/visual_app.dart';

/// Painel do funcionário: todas as consultas marcadas na unidade, com busca,
/// filtro por status e ações para confirmar, finalizar ou cancelar.
class ConsultasMarcadasTela extends StatefulWidget {
  final ConsultaService? service;
  const ConsultasMarcadasTela({super.key, this.service});

  /// Filtros da lista; o primeiro mostra o que precisa de ação.
  static const filtros = [
    FiltroConsulta('A confirmar', GaspoCores.statusAgendada, {StatusConsulta.agendada}),
    FiltroConsulta('Confirmadas', GaspoCores.azulCabecalho, {StatusConsulta.confirmada}),
    FiltroConsulta('Realizadas', GaspoCores.statusRealizada, {StatusConsulta.finalizada}),
    FiltroConsulta('Canceladas', GaspoCores.statusCancelada, {StatusConsulta.cancelada}),
    FiltroConsulta.todas,
  ];

  @override
  State<ConsultasMarcadasTela> createState() => _ConsultasMarcadasTelaState();
}

class _ConsultasMarcadasTelaState extends State<ConsultasMarcadasTela> {
  late final ConsultaService _service = widget.service ?? ConsultaService.instancia;
  final _busca = TextEditingController();
  FiltroConsulta _filtro = ConsultasMarcadasTela.filtros.first;
  List<Consulta>? _consultas;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final consultas = await _service.listarTodas();
      if (!mounted) return;
      setState(() {
        _consultas = consultas;
        _erro = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Não foi possível carregar as consultas.');
    }
  }

  bool _correspondeBusca(Consulta c) {
    final termo = _busca.text.trim().toLowerCase();
    if (termo.isEmpty) return true;
    return c.nomeProfissional.toLowerCase().contains(termo) ||
        (c.nomePaciente?.toLowerCase().contains(termo) ?? false) ||
        (c.especialidadeProfissional?.toLowerCase().contains(termo) ?? false);
  }

  Future<void> _alterarStatus(Consulta consulta, StatusConsulta novo) async {
    if (novo == StatusConsulta.cancelada) {
      final confirmado = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cancelar consulta?'),
          content: Text(
            'A consulta com ${consulta.nomeProfissional} será cancelada e o horário '
            'voltará para a agenda.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Voltar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: GaspoCores.statusCancelada),
              child: const Text('Cancelar consulta'),
            ),
          ],
        ),
      );
      if (confirmado != true) return;
    }

    try {
      await _service.alterarStatus(consulta.id, novo);
      if (!mounted) return;
      mostrarMensagem(context, 'Consulta ${novo.rotuloTela.toLowerCase()}');
      await _carregar();
    } on AgendamentoException catch (e) {
      if (mounted) mostrarMensagem(context, e.mensagem);
    }
  }

  void _abrirDetalhes(Consulta consulta) {
    final emAberto = consulta.status == StatusConsulta.agendada ||
        consulta.status == StatusConsulta.confirmada;

    void acao(BuildContext sheetContext, StatusConsulta novo) {
      Navigator.pop(sheetContext);
      _alterarStatus(consulta, novo);
    }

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
                'Consulta marcada',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.cores.titulo,
                ),
              ),
              const SizedBox(height: 12),
              ...detalhesConsulta(consulta),
              if (emAberto) ...[
                const SizedBox(height: 16),
                Text(
                  'Alterar status',
                  style: TextStyle(fontWeight: FontWeight.w600, color: context.cores.titulo),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (consulta.status == StatusConsulta.agendada)
                      _botaoStatus(
                        rotulo: 'Confirmar',
                        icone: Icons.check_circle_outline,
                        cor: GaspoCores.azul,
                        onPressed: () => acao(sheetContext, StatusConsulta.confirmada),
                      ),
                    _botaoStatus(
                      rotulo: 'Marcar como realizada',
                      icone: Icons.task_alt,
                      cor: GaspoCores.statusRealizada,
                      onPressed: () => acao(sheetContext, StatusConsulta.finalizada),
                    ),
                    _botaoStatus(
                      rotulo: 'Cancelar',
                      icone: Icons.event_busy_outlined,
                      cor: GaspoCores.statusCancelada,
                      onPressed: () => acao(sheetContext, StatusConsulta.cancelada),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _botaoStatus({
    required String rotulo,
    required IconData icone,
    required Color cor,
    required VoidCallback onPressed,
  }) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icone, size: 18),
      label: Text(rotulo),
      style: FilledButton.styleFrom(backgroundColor: cor, foregroundColor: Colors.white),
    );
  }

  static const List<String> _diasDaSemana = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];
  static const List<String> _meses = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];

  String _grupo(DateTime data) {
    final hoje = DateUtils.dateOnly(DateTime.now());
    final dia = DateUtils.dateOnly(data);
    final semana = _diasDaSemana[dia.weekday - 1];
    if (dia == hoje) return 'Hoje · $semana, ${dia.day}';
    if (dia == DateUtils.addDaysToDate(hoje, 1)) return 'Amanhã · $semana, ${dia.day}';
    final ano = dia.year == hoje.year ? '' : ' de ${dia.year}';
    return '$semana, ${dia.day} de ${_meses[dia.month - 1]}$ano';
  }

  Widget _campoBusca() {
    return TextField(
      controller: _busca,
      onChanged: (_) => setState(() {}),
      textInputAction: TextInputAction.search,
      style: TextStyle(fontSize: 15, color: context.cores.texto),
      decoration: InputDecoration(
        hintText: 'Paciente ou profissional',
        hintStyle: TextStyle(color: context.cores.textoFraco),
        prefixIcon: Icon(Icons.search_rounded, color: context.cores.textoSecundario),
        suffixIcon: _busca.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpar busca',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(_busca.clear),
              ),
        filled: true,
        fillColor: context.cores.superficie,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: context.cores.borda)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.cores.borda),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CoresApp.azul, width: 2),
        ),
      ),
    );
  }

  Widget _filtros() {
    final consultas = _consultas ?? const <Consulta>[];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filtro in ConsultasMarcadasTela.filtros)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChipFiltro(
                // O primeiro filtro mostra quantas esperam confirmação.
                rotulo: filtro == ConsultasMarcadasTela.filtros.first
                    ? '${filtro.rotulo} · ${consultas.where(filtro.aceita).length}'
                    : filtro.rotulo,
                selecionado: _filtro == filtro,
                onTap: () => setState(() => _filtro = filtro),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cartao(Consulta consulta) {
    final emAberto = consulta.status == StatusConsulta.agendada || consulta.status == StatusConsulta.confirmada;
    final especialidade = consulta.especialidadeProfissional;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CartaoApp(
        onTap: () => _abrirDetalhes(consulta),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        consulta.nomePaciente ?? 'Paciente',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto),
                      ),
                      Text(
                        [consulta.nomeProfissional, ?especialidade].join(' · '),
                        style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatarHora(TimeOfDay.fromDateTime(consulta.dataHora)),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.cores.tituloForte),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: SeloConsulta(status: consulta.status)),
            if (emAberto) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (consulta.status == StatusConsulta.agendada) ...[
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _alterarStatus(consulta, StatusConsulta.confirmada),
                        style: FilledButton.styleFrom(
                          backgroundColor: CoresApp.azul,
                          minimumSize: const Size.fromHeight(42),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Confirmar'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _alterarStatus(consulta, StatusConsulta.finalizada),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.cores.texto,
                        side: BorderSide(color: context.cores.borda),
                        minimumSize: const Size.fromHeight(42),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Finalizar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Cancelar fica no menu e sempre pede confirmação.
                  PopupMenuButton<String>(
                    tooltip: 'Mais ações',
                    icon: Icon(Icons.more_vert_rounded, color: context.cores.textoSecundario),
                    onSelected: (acao) => acao == 'cancelar'
                        ? _alterarStatus(consulta, StatusConsulta.cancelada)
                        : _abrirDetalhes(consulta),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'detalhes', child: Text('Ver detalhes')),
                      PopupMenuItem(value: 'cancelar', child: Text('Cancelar consulta')),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _vazio(String mensagem) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(mensagem, textAlign: TextAlign.center, style: TextStyle(color: context.cores.textoSecundario)),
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
    final consultas = _consultas;
    if (consultas == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final visiveis = consultas.where((c) => _filtro.aceita(c) && _correspondeBusca(c)).toList();
    if (visiveis.isEmpty) return _vazio('Nenhuma consulta encontrada.');

    // Encerradas: da mais recente; em aberto: da mais próxima.
    final encerradas = _filtro.status.isNotEmpty &&
        _filtro.status.every((s) => s == StatusConsulta.finalizada || s == StatusConsulta.cancelada);
    visiveis.sort((a, b) => encerradas ? b.dataHora.compareTo(a.dataHora) : a.dataHora.compareTo(b.dataHora));

    final grupos = <String, List<Consulta>>{};
    for (final c in visiveis) {
      grupos.putIfAbsent(_grupo(c.dataHora), () => []).add(c);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: titulo, value: itens) in grupos.entries) ...[
          Padding(padding: const EdgeInsets.only(top: 6, bottom: 10), child: TituloSecao(titulo)),
          for (final c in itens) _cartao(c),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return EstruturaFuncionario(
      atual: SecaoFuncionario.consultas,
      corpo: RefreshIndicator(
        onRefresh: _carregar,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CabecalhoFuncionario(titulo: 'Consultas'),
                  const SizedBox(height: 14),
                  _campoBusca(),
                  const SizedBox(height: 12),
                  _filtros(),
                  const SizedBox(height: 16),
                  _conteudo(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
