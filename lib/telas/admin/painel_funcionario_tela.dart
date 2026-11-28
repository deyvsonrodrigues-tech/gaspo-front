import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/agenda.dart';
import '../../modelos/aviso.dart';
import '../../modelos/consulta.dart';
import '../../modelos/profissional.dart';
import '../../servicos/agenda_service.dart';
import '../../servicos/aviso_service.dart';
import '../../servicos/consulta_service.dart';
import '../../servicos/profissional_service.dart';
import '../../utils/formatadores.dart';
import '../../utils/mensagens.dart';
import '../../utils/sessao.dart';
import '../../widgets/consulta_widgets.dart';
import '../../widgets/estrutura_funcionario.dart';
import '../../widgets/visual_app.dart';

/// Painel do funcionário: resumo do dia, próximas consultas (com ação rápida)
/// e a situação de cada profissional.
class PainelFuncionarioTela extends StatefulWidget {
  const PainelFuncionarioTela({super.key});

  /// Quantas consultas aparecem em "Próximas consultas".
  static const int maximoProximas = 5;

  @override
  State<PainelFuncionarioTela> createState() => _PainelFuncionarioTelaState();
}

class _PainelFuncionarioTelaState extends State<PainelFuncionarioTela> {
  static const List<String> _diasDaSemana = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];
  static const List<String> _meses = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];

  bool _carregando = true;
  List<Consulta> _consultas = [];
  List<HorarioAgenda> _horarios = [];
  List<Profissional> _profissionais = [];
  List<Aviso> _avisos = [];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  /// Cada parte é independente: se uma falhar, as outras aparecem.
  Future<void> _carregar() async {
    Future<List<T>> seguro<T>(Future<List<T>> Function() busca) async {
      try {
        return await busca();
      } catch (_) {
        return [];
      }
    }

    final resultados = await Future.wait([
      seguro(ConsultaService.instancia.listarTodas),
      seguro(AgendaService.instancia.listar),
      seguro(ProfissionalService.instancia.listar),
      seguro(AvisoService.instancia.listar),
    ]);
    if (!mounted) return;
    setState(() {
      _consultas = resultados[0] as List<Consulta>;
      _horarios = resultados[1] as List<HorarioAgenda>;
      _profissionais = resultados[2] as List<Profissional>;
      _avisos = resultados[3] as List<Aviso>;
      _carregando = false;
    });
  }

  Future<void> _abrir(String rota, {Object? argumentos}) async {
    await Navigator.pushNamed(context, rota, arguments: argumentos);
    if (mounted) _carregar();
  }

  Future<void> _alterarStatus(Consulta consulta, StatusConsulta novo) async {
    try {
      await ConsultaService.instancia.alterarStatus(consulta.id, novo);
      if (!mounted) return;
      mostrarMensagem(context, 'Consulta ${novo.rotuloTela.toLowerCase()}');
      _carregar();
    } on AgendamentoException catch (e) {
      if (mounted) mostrarMensagem(context, e.mensagem);
    }
  }

  // ---------- Números do dia ----------

  DateTime get _hoje => DateUtils.dateOnly(DateTime.now());

  bool _emAberto(Consulta c) => c.status == StatusConsulta.agendada || c.status == StatusConsulta.confirmada;

  List<Consulta> get _consultasHoje =>
      _consultas.where((c) => DateUtils.isSameDay(c.dataHora, _hoje) && c.status != StatusConsulta.cancelada).toList();

  List<HorarioAgenda> get _vagasHoje {
    final agora = DateTime.now();
    return _horarios.where((h) {
      if (!DateUtils.isSameDay(h.data, _hoje) || h.disponibilidade != Disponibilidade.disponivel) return false;
      return DateTime(h.data.year, h.data.month, h.data.day, h.horario.hour, h.horario.minute).isAfter(agora);
    }).toList();
  }

  List<Consulta> get _proximas {
    final agora = DateTime.now();
    return (_consultas.where((c) => _emAberto(c) && c.dataHora.isAfter(agora)).toList()
          ..sort((a, b) => a.dataHora.compareTo(b.dataHora)))
        .take(PainelFuncionarioTela.maximoProximas)
        .toList();
  }

  String _plural(int n, String singular, String plural) => '$n ${n == 1 ? singular : plural}';

  // ---------- Partes da tela ----------

  Widget _cabecalho() {
    final hoje = _hoje;
    final data = '${_diasDaSemana[hoje.weekday - 1]}, ${hoje.day} de ${_meses[hoje.month - 1]}';
    final celular = !EstruturaFuncionario.menuLateral(context);
    return CabecalhoFuncionario(
      sobretitulo: data,
      titulo: 'Painel',
      acoes: [
        OutlinedButton.icon(
          onPressed: () => _abrir(Rotas.formularioAviso),
          icon: const Icon(Icons.campaign_outlined, size: 18),
          label: const Text('Novo aviso'),
          style: OutlinedButton.styleFrom(
            foregroundColor: context.cores.texto,
            side: BorderSide(color: context.cores.borda),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        FilledButton.icon(
          onPressed: () => EstruturaFuncionario.irPara(context, SecaoFuncionario.agenda),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Gerar horários'),
          style: FilledButton.styleFrom(
            backgroundColor: CoresApp.azul,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        if (celular)
          IconButton(
            tooltip: 'Sair da conta',
            onPressed: () => sairDaConta(context),
            icon: Icon(Icons.logout_rounded, color: context.cores.textoSecundario),
          ),
      ],
    );
  }

  Widget _indicador(String rotulo, String valor, String detalhe, {VoidCallback? onTap}) {
    return CartaoApp(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo, style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
          const SizedBox(height: 4),
          Text(
            valor,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: context.cores.tituloForte),
          ),
          Text(detalhe, style: TextStyle(fontSize: 12, color: context.cores.textoSecundario)),
        ],
      ),
    );
  }

  Widget _indicadores(bool largo) {
    final hoje = _consultasHoje;
    final aConfirmar = hoje.where((c) => c.status == StatusConsulta.agendada).length;
    final vagas = _vagasHoje;
    final presentes = _profissionais.where((p) => p.status == StatusProfissional.presente).length;
    final ocupados = _profissionais.where((p) => p.status == StatusProfissional.ocupado).length;
    final ausentes = _profissionais.where((p) => p.status == StatusProfissional.ausente).length;
    final ativos = _avisos.where((a) => a.visivelParaPacientes).toList();
    final avisosHoje = ativos.where((a) => a.publicadoHoje).length;

    final cartoes = [
      _indicador('Consultas hoje', '${hoje.length}', '$aConfirmar a confirmar',
          onTap: () => EstruturaFuncionario.irPara(context, SecaoFuncionario.consultas)),
      _indicador(
        'Vagas livres hoje',
        '${vagas.length}',
        'em ${_plural(vagas.map((h) => h.profissionalId).toSet().length, 'profissional', 'profissionais')}',
        onTap: () => EstruturaFuncionario.irPara(context, SecaoFuncionario.agenda),
      ),
      _indicador(
        'Profissionais presentes',
        '$presentes de ${_profissionais.length}',
        '$ocupados ${ocupados == 1 ? 'ocupado' : 'ocupados'} · $ausentes ${ausentes == 1 ? 'ausente' : 'ausentes'}',
        onTap: () => EstruturaFuncionario.irPara(context, SecaoFuncionario.medicos),
      ),
      _indicador(
        'Avisos ativos',
        '${ativos.length}',
        '${_plural(avisosHoje, 'publicado', 'publicados')} hoje',
        onTap: () => _abrir(Rotas.avisosPublicados),
      ),
    ];
    final porLinha = largo ? 4 : 2;
    return Column(
      children: [
        for (var i = 0; i < cartoes.length; i += porLinha) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + porLinha; j++) ...[
                  if (j > i) const SizedBox(width: 12),
                  Expanded(child: cartoes[j]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Ação principal da consulta: confirmar a agendada, finalizar a confirmada.
  Widget _acaoConsulta(Consulta c) {
    final confirmar = c.status == StatusConsulta.agendada;
    final estilo = confirmar
        ? FilledButton.styleFrom(
            backgroundColor: CoresApp.fundoSuave(context, CoresApp.azulClaro, CoresApp.azul),
            foregroundColor: CoresApp.textoCor(context, CoresApp.azulTexto),
            visualDensity: VisualDensity.compact,
          )
        : FilledButton.styleFrom(
            backgroundColor: context.cores.superficie,
            foregroundColor: context.cores.texto,
            side: BorderSide(color: context.cores.borda),
            visualDensity: VisualDensity.compact,
          );
    return FilledButton(
      onPressed: () => _alterarStatus(c, confirmar ? StatusConsulta.confirmada : StatusConsulta.finalizada),
      style: estilo,
      child: Text(confirmar ? 'Confirmar' : 'Finalizar'),
    );
  }

  String _quando(Consulta c) {
    final hora = formatarHora(TimeOfDay.fromDateTime(c.dataHora));
    if (DateUtils.isSameDay(c.dataHora, _hoje)) return hora;
    return '${formatarData(c.dataHora).substring(0, 5)} · $hora';
  }

  Widget _tituloCartao(String titulo, {String? acao, VoidCallback? onAcao}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(titulo, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: context.cores.texto)),
          ),
          if (acao != null) TextButton(onPressed: onAcao, child: Text(acao)),
        ],
      ),
    );
  }

  Widget _proximasConsultas(bool largo) {
    final proximas = _proximas;
    final Widget conteudo;
    if (proximas.isEmpty) {
      conteudo = Padding(
        padding: const EdgeInsets.all(18),
        child: Text('Nenhuma consulta a acontecer.', style: TextStyle(color: context.cores.textoSecundario)),
      );
    } else if (largo) {
      TextStyle cabecalho() => TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.cores.textoSecundario);
      conteudo = Table(
        columnWidths: const {
          0: FlexColumnWidth(1.6),
          1: FlexColumnWidth(1.5),
          2: FlexColumnWidth(0.9),
          3: FlexColumnWidth(1.2),
          4: FlexColumnWidth(1.2),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: BoxDecoration(color: context.cores.superficieAlternativa),
            children: [
              for (final t in ['Paciente', 'Profissional', 'Hora', 'Status', ''])
                Padding(padding: const EdgeInsets.fromLTRB(18, 10, 8, 10), child: Text(t, style: cabecalho())),
            ],
          ),
          for (final c in proximas)
            TableRow(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: context.cores.borda))),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 8, 12),
                  child: Text(
                    c.nomePaciente ?? 'Paciente',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.cores.texto),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(c.nomeProfissional, style: TextStyle(fontSize: 14, color: context.cores.texto)),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(_quando(c), style: TextStyle(fontSize: 14, color: context.cores.texto)),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Align(alignment: Alignment.centerLeft, child: SeloConsulta(status: c.status)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 18, 6),
                  child: Align(alignment: Alignment.centerRight, child: _acaoConsulta(c)),
                ),
              ],
            ),
        ],
      );
    } else {
      conteudo = Column(
        children: [
          for (final c in proximas)
            Container(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: context.cores.borda))),
              padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.nomePaciente ?? 'Paciente',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto),
                        ),
                        Text(
                          '${c.nomeProfissional} · ${_quando(c)}',
                          style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
                        ),
                        const SizedBox(height: 4),
                        SeloConsulta(status: c.status),
                      ],
                    ),
                  ),
                  _acaoConsulta(c),
                ],
              ),
            ),
        ],
      );
    }
    return CartaoApp(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _tituloCartao(
            'Próximas consultas',
            acao: 'Ver todas',
            onAcao: () => EstruturaFuncionario.irPara(context, SecaoFuncionario.consultas),
          ),
          conteudo,
        ],
      ),
    );
  }

  Widget _profissionaisHoje() {
    final vagas = _vagasHoje;
    return CartaoApp(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _tituloCartao('Profissionais hoje'),
          if (_profissionais.isEmpty)
            Padding(
              padding: const EdgeInsets.all(18),
              child: Text('Nenhum profissional cadastrado.', style: TextStyle(color: context.cores.textoSecundario)),
            ),
          for (final p in _profissionais)
            Container(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: context.cores.borda))),
              padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
              child: Row(
                children: [
                  AvatarIniciais(nome: p.nome, status: p.status, tamanho: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.nome, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto)),
                        Text(
                          () {
                            final livres = vagas.where((h) => h.profissionalId == p.id).length;
                            return livres == 0 ? 'Sem vagas livres hoje' : _plural(livres, 'vaga livre', 'vagas livres');
                          }(),
                          style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
                        ),
                      ],
                    ),
                  ),
                  switch (p.status) {
                    StatusProfissional.presente => const Selo(texto: 'Presente', cor: CoresApp.verde, fundo: CoresApp.verdeClaro),
                    StatusProfissional.ocupado => const Selo(texto: 'Ocupado', cor: CoresApp.laranja, fundo: CoresApp.laranjaClaro),
                    StatusProfissional.ausente => const Selo(texto: 'Ausente', cor: CoresApp.cinza, fundo: Color(0xFFF1F3F8)),
                  },
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return EstruturaFuncionario(
      atual: SecaoFuncionario.painel,
      corpo: LayoutBuilder(
        builder: (context, constraints) {
          final largo = constraints.maxWidth >= 860;
          return RefreshIndicator(
            onRefresh: _carregar,
            child: ListView(
              padding: EdgeInsets.fromLTRB(largo ? 32 : 20, 20, largo ? 32 : 20, 24),
              children: [
                _cabecalho(),
                const SizedBox(height: 20),
                if (_carregando)
                  const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
                else ...[
                  _indicadores(largo),
                  const SizedBox(height: 16),
                  if (largo)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 17, child: _proximasConsultas(true)),
                        const SizedBox(width: 16),
                        Expanded(flex: 10, child: _profissionaisHoje()),
                      ],
                    )
                  else ...[
                    _proximasConsultas(false),
                    const SizedBox(height: 16),
                    _profissionaisHoje(),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
