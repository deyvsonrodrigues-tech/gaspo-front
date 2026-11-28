import 'package:flutter/material.dart';

import '../../app/tema.dart';
import '../../modelos/agenda.dart';
import '../../modelos/profissional.dart';
import '../../servicos/agenda_service.dart';
import '../../servicos/profissional_service.dart';
import '../../utils/formatadores.dart';
import '../../utils/mensagens.dart';
import '../../widgets/estrutura_funcionario.dart';
import '../../widgets/visual_app.dart';

/// Cadastro de Horários (Painel Admin): gera a grade de atendimento de um
/// profissional para um dia e gerencia os horários já cadastrados.
class CadastroHorariosTela extends StatefulWidget {
  /// Permite injetar outra implementação (ex.: nos testes).
  final AgendaService? service;

  const CadastroHorariosTela({super.key, this.service});

  @override
  State<CadastroHorariosTela> createState() => _CadastroHorariosTelaState();
}

class _CadastroHorariosTelaState extends State<CadastroHorariosTela> {
  late final AgendaService _service = widget.service ?? AgendaService.instancia;

  Profissional? _profissional;
  DateTime _data = DateUtils.dateOnly(DateTime.now());
  final List<TimeOfDay> _horariosNovos = [];

  /// Horários prontos para marcar com um toque (de hora em hora).
  static const List<TimeOfDay> _sugeridos = [
    TimeOfDay(hour: 8, minute: 0),
    TimeOfDay(hour: 9, minute: 0),
    TimeOfDay(hour: 10, minute: 0),
    TimeOfDay(hour: 11, minute: 0),
    TimeOfDay(hour: 13, minute: 0),
    TimeOfDay(hour: 14, minute: 0),
    TimeOfDay(hour: 15, minute: 0),
    TimeOfDay(hour: 16, minute: 0),
  ];

  /// Dia mostrado na lista de horários cadastrados.
  DateTime _diaLista = DateUtils.dateOnly(DateTime.now());

  List<Profissional> _profissionais = [];
  List<HorarioAgenda> _cadastrados = [];
  bool _carregando = true;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final resultados = await Future.wait([
        _service.listar(),
        ProfissionalService.instancia.listar(),
      ]);
      if (!mounted) return;
      setState(() {
        _cadastrados = resultados[0] as List<HorarioAgenda>;
        _profissionais = resultados[1] as List<Profissional>;
        if (_profissional != null && !_profissionais.contains(_profissional)) _profissional = null;
      });
    } catch (_) {
      if (mounted) mostrarMensagem(context, 'Não foi possível carregar os horários.');
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _adicionarHorario() async {
    // Sugere 30 min após o último horário escolhido, para agilizar a grade.
    final sugestao = _horariosNovos.isEmpty
        ? const TimeOfDay(hour: 8, minute: 0)
        : _somarMinutos(_horariosNovos.last, 30);

    final hora = await showTimePicker(context: context, initialTime: sugestao);
    if (hora == null || !mounted) return;

    if (_horariosNovos.contains(hora)) {
      mostrarMensagem(context, 'O horário ${formatarHora(hora)} já foi adicionado.');
      return;
    }
    setState(() => _horariosNovos
      ..add(hora)
      ..sort(compararHorarios));
  }

  TimeOfDay _somarMinutos(TimeOfDay hora, int minutos) {
    final total = (hora.hour * 60 + hora.minute + minutos) % (24 * 60);
    return TimeOfDay(hour: total ~/ 60, minute: total % 60);
  }

  Future<void> _gerarGrade() async {
    final profissional = _profissional;
    if (profissional == null) {
      mostrarMensagem(context, 'Selecione o profissional.');
      return;
    }
    if (_horariosNovos.isEmpty) {
      mostrarMensagem(context, 'Adicione pelo menos um horário.');
      return;
    }

    // A API não impede horários repetidos; evita duplicar a agenda do dia.
    final existentes = _cadastrados
        .where((h) => h.profissionalId == profissional.id && DateUtils.isSameDay(h.data, _data))
        .map((h) => h.horario)
        .toSet();
    final novos = _horariosNovos.where((h) => !existentes.contains(h)).toList();
    final ignorados = _horariosNovos.length - novos.length;

    if (novos.isEmpty) {
      mostrarMensagem(context, 'Todos os horários escolhidos já estão cadastrados para esse dia.');
      return;
    }

    setState(() => _salvando = true);
    try {
      await _service.gerarGrade(profissionalId: profissional.id, data: _data, horarios: novos);
      if (!mounted) return;
      setState(() {
        _horariosNovos.clear();
        _diaLista = _data;
      });
      mostrarMensagem(
        context,
        ignorados == 0
            ? 'Grade horária gerada com sucesso!'
            : 'Grade horária gerada. $ignorados horário(s) já existiam e foram ignorados.',
      );
      await _carregar();
    } catch (_) {
      if (mounted) mostrarMensagem(context, 'Não foi possível gerar a grade. Tente novamente.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _alterarDisponibilidade(HorarioAgenda horario, Disponibilidade nova) async {
    if (horario.disponibilidade == nova) return;
    try {
      final atualizado = await _service.atualizar(horario.copyWith(disponibilidade: nova));
      if (!mounted) return;
      setState(() {
        final indice = _cadastrados.indexWhere((h) => h.id == horario.id);
        if (indice != -1) _cadastrados[indice] = atualizado;
      });
    } catch (_) {
      if (mounted) mostrarMensagem(context, 'Não foi possível alterar a disponibilidade.');
    }
  }

  Future<void> _remover(HorarioAgenda horario) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover horário'),
        content: Text(
          'Remover o horário das ${formatarHora(horario.horario)} do dia '
          '${formatarData(horario.data)} (${horario.nomeProfissional})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;

    try {
      await _service.remover(horario.id!);
      if (!mounted) return;
      setState(() => _cadastrados.removeWhere((h) => h.id == horario.id));
      mostrarMensagem(context, 'Horário removido.');
    } catch (_) {
      if (mounted) mostrarMensagem(context, 'Não foi possível remover o horário.');
    }
  }

  static const List<String> _diasDaSemana = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
  static const List<String> _diasExtenso = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];
  static const List<String> _meses = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];

  Future<void> _escolherData() async {
    final hoje = DateUtils.dateOnly(DateTime.now());
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data.isBefore(hoje) ? hoje : _data,
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 365)),
    );
    if (escolhida != null && mounted) setState(() => _data = DateUtils.dateOnly(escolhida));
  }

  void _alternar(TimeOfDay hora) {
    setState(() {
      if (_horariosNovos.contains(hora)) {
        _horariosNovos.remove(hora);
      } else {
        _horariosNovos
          ..add(hora)
          ..sort(compararHorarios);
      }
    });
  }

  // ---------- Gerar horários ----------

  Widget _chipHorario(TimeOfDay hora) {
    final selecionado = _horariosNovos.contains(hora);
    return Semantics(
      selected: selecionado,
      button: true,
      child: Material(
        color: selecionado ? CoresApp.fundoSuave(context, CoresApp.azulClaro, CoresApp.azul) : context.cores.superficie,
        shape: StadiumBorder(
          side: BorderSide(color: selecionado ? CoresApp.azul : context.cores.borda, width: selecionado ? 1.6 : 1),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _alternar(hora),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              formatarHora(hora),
              style: TextStyle(
                fontSize: 14,
                fontWeight: selecionado ? FontWeight.w700 : FontWeight.w500,
                color: selecionado ? CoresApp.textoCor(context, CoresApp.azulEscuro) : context.cores.texto,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormulario() {
    final horarios = {..._sugeridos, ..._horariosNovos}.toList()..sort(compararHorarios);
    final quantidade = _horariosNovos.length;
    return CartaoApp(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Gerar horários', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: context.cores.texto)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<Profissional>(
                  isExpanded: true,
                  initialValue: _profissional,
                  decoration: InputDecoration(
                    labelText: 'Profissional',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: context.cores.borda),
                    ),
                  ),
                  items: [
                    for (final p in _profissionais)
                      DropdownMenuItem(
                        value: p,
                        child: Text('${p.nome} — ${p.especialidade}', overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (p) => setState(() => _profissional = p),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: _escolherData,
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text('${_diasDaSemana[_data.weekday - 1]}, ${formatarData(_data).substring(0, 5)}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.cores.texto,
                    side: BorderSide(color: context.cores.borda),
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 8,
            children: [
              for (final hora in horarios) _chipHorario(hora),
              Tooltip(
                message: 'Adicionar horário',
                child: Material(
                  color: context.cores.superficie,
                  shape: StadiumBorder(side: BorderSide(color: CoresApp.azul.withValues(alpha: 0.5))),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: _adicionarHorario,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Icon(Icons.add_rounded, size: 18, color: CoresApp.textoCor(context, CoresApp.azulTexto)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          BotaoPrimarioApp(
            texto: quantidade == 0
                ? 'Gerar horários'
                : 'Gerar $quantidade ${quantidade == 1 ? 'horário' : 'horários'}',
            carregando: _salvando,
            onPressed: _gerarGrade,
          ),
        ],
      ),
    );
  }

  // ---------- Horários do dia ----------

  (String, Color, Color) _estilo(Disponibilidade d) => switch (d) {
        Disponibilidade.disponivel => ('', CoresApp.verde, CoresApp.verdeClaro),
        Disponibilidade.ocupado => (' · ocupado', CoresApp.azulTexto, CoresApp.azulClaro),
        Disponibilidade.bloqueado => (' · bloqueado', CoresApp.cinza, const Color(0xFFF1F3F8)),
        Disponibilidade.ausente => (' · ausente', CoresApp.laranja, CoresApp.laranjaClaro),
      };

  /// Horário cadastrado: tocar abre as opções de disponibilidade e remoção.
  Widget _vaga(HorarioAgenda horario) {
    final (sufixo, cor, fundo) = _estilo(horario.disponibilidade);
    return PopupMenuButton<Object>(
      tooltip: 'Alterar ${formatarHora(horario.horario)}',
      onSelected: (opcao) {
        if (opcao is Disponibilidade) {
          _alterarDisponibilidade(horario, opcao);
        } else {
          _remover(horario);
        }
      },
      itemBuilder: (_) => [
        for (final d in Disponibilidade.values)
          PopupMenuItem<Object>(
            value: d,
            child: Row(
              children: [
                Icon(Icons.circle, size: 10, color: _estilo(d).$2),
                const SizedBox(width: 8),
                Text(d.rotulo),
              ],
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem<Object>(value: 'remover', child: Text('Remover horário')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: CoresApp.fundoSuave(context, fundo, cor),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '${formatarHora(horario.horario)}$sufixo',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CoresApp.textoCor(context, cor)),
        ),
      ),
    );
  }

  Widget _buildLista() {
    final doDia = _cadastrados.where((h) => DateUtils.isSameDay(h.data, _diaLista)).toList();
    final porProfissional = <int, List<HorarioAgenda>>{};
    for (final h in doDia) {
      porProfissional.putIfAbsent(h.profissionalId, () => []).add(h);
    }
    final titulo = '${_diasExtenso[_diaLista.weekday - 1]}, ${_diaLista.day} de ${_meses[_diaLista.month - 1]}';

    Widget grupo(int profissionalId, List<HorarioAgenda> horarios) {
      final profissional = _profissionais.where((p) => p.id == profissionalId).firstOrNull;
      final nome = profissional?.nome ?? horarios.first.nomeProfissional;
      final livres = horarios.where((h) => h.disponibilidade == Disponibilidade.disponivel).length;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarIniciais(nome: nome, status: profissional?.status, tamanho: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(nome, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto)),
                ),
                if (profissional?.status == StatusProfissional.ausente)
                  const Selo(texto: 'Ausente', cor: CoresApp.laranja, fundo: CoresApp.laranjaClaro)
                else
                  Text(
                    '$livres de ${horarios.length} ${horarios.length == 1 ? 'livre' : 'livres'}',
                    style: TextStyle(fontSize: 12, color: context.cores.textoSecundario),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final h in horarios) _vaga(h)]),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: TituloSecao(titulo)),
            IconButton(
              tooltip: 'Dia anterior',
              onPressed: () => setState(() => _diaLista = DateUtils.addDaysToDate(_diaLista, -1)),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            IconButton(
              tooltip: 'Próximo dia',
              onPressed: () => setState(() => _diaLista = DateUtils.addDaysToDate(_diaLista, 1)),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (_carregando)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else if (porProfissional.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text('Nenhum horário cadastrado.', style: TextStyle(color: context.cores.textoSecundario)),
            ),
          )
        else
          CartaoApp(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, entrada) in porProfissional.entries.indexed) ...[
                  if (i > 0) Divider(height: 1, color: context.cores.borda),
                  grupo(entrada.key, entrada.value),
                ],
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text(
          'Toque num horário para mudar a disponibilidade ou remover.',
          style: TextStyle(fontSize: 12, color: context.cores.textoSecundario),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return EstruturaFuncionario(
      atual: SecaoFuncionario.agenda,
      corpo: LayoutBuilder(
        builder: (context, constraints) {
          final largo = constraints.maxWidth >= 860;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(largo ? 32 : 20, 20, largo ? 32 : 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CabecalhoFuncionario(titulo: 'Agenda'),
                const SizedBox(height: 14),
                if (largo)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 420, child: _buildFormulario()),
                      const SizedBox(width: 24),
                      Expanded(child: _buildLista()),
                    ],
                  )
                else ...[
                  _buildFormulario(),
                  const SizedBox(height: 20),
                  _buildLista(),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
