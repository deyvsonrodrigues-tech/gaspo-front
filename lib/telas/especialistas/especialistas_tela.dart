import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/agenda.dart';
import '../../modelos/profissional.dart';
import '../../servicos/consulta_service.dart';
import '../../servicos/profissional_service.dart';
import '../../utils/formatadores.dart';
import '../../utils/texto.dart';
import '../../widgets/gaspo_bottom_nav.dart';
import '../../widgets/sino_notificacoes.dart';
import '../../widgets/visual_app.dart';

/// Lista de especialistas com busca por nome ou especialidade, filtro por
/// especialidade e a próxima vaga de cada um.
class EspecialistasTela extends StatefulWidget {
  const EspecialistasTela({super.key});

  /// Até quantos dias à frente a próxima vaga é procurada.
  static const int diasDeBusca = 7;

  @override
  State<EspecialistasTela> createState() => _EspecialistasTelaState();
}

class _EspecialistasTelaState extends State<EspecialistasTela> {
  static const List<String> _diasDaSemana = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];

  final _busca = TextEditingController();

  List<Profissional> _todos = [];
  bool _carregando = true;
  bool _erro = false;
  String? _especialidade;

  /// Próxima vaga por profissional (id); ausente do mapa = ainda buscando.
  final Map<int, HorarioAgenda?> _proximaVaga = {};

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
    setState(() {
      _carregando = true;
      _erro = false;
    });
    try {
      final lista = await ProfissionalService.instancia.listar();
      if (!mounted) return;
      setState(() => _todos = lista);
      for (final p in lista) {
        if (p.status != StatusProfissional.ausente) _buscarProximaVaga(p);
      }
    } catch (_) {
      if (mounted) setState(() => _erro = true);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  /// A API busca horários livres por dia; para no primeiro dia com vaga.
  Future<void> _buscarProximaVaga(Profissional profissional) async {
    final agora = DateTime.now();
    final hoje = DateUtils.dateOnly(agora);
    HorarioAgenda? encontrada;
    try {
      for (var i = 0; i < EspecialistasTela.diasDeBusca && encontrada == null; i++) {
        final dia = DateUtils.addDaysToDate(hoje, i);
        final livres = await ConsultaService.instancia.horariosDisponiveis(profissionalId: profissional.id, data: dia);
        encontrada = livres.where((h) => _dataHora(h).isAfter(agora)).firstOrNull;
      }
    } catch (_) {
      // Sem a vaga, a linha mostra só a especialidade.
    }
    if (mounted) setState(() => _proximaVaga[profissional.id] = encontrada);
  }

  DateTime _dataHora(HorarioAgenda h) =>
      DateTime(h.data.year, h.data.month, h.data.day, h.horario.hour, h.horario.minute);

  List<String> get _especialidades => _todos.map((p) => p.especialidade).toSet().toList()..sort();

  /// Busca no nome e na especialidade, sem diferenciar acentos e maiúsculas.
  List<Profissional> get _filtrados {
    final termo = normalizarBusca(_busca.text);
    return _todos.where((p) {
      if (_especialidade != null && p.especialidade != _especialidade) return false;
      if (termo.isEmpty) return true;
      return normalizarBusca(p.nome).contains(termo) || normalizarBusca(p.especialidade).contains(termo);
    }).toList();
  }

  bool get _temFiltro => _busca.text.trim().isNotEmpty || _especialidade != null;

  void _limparFiltros() {
    _busca.clear();
    setState(() => _especialidade = null);
  }

  /// Próxima vaga em azul, ausência ou a busca em andamento.
  (String, bool) _detalheVaga(Profissional p) {
    if (p.status == StatusProfissional.ausente) return ('Ausente hoje', false);
    if (!_proximaVaga.containsKey(p.id)) return ('Buscando vagas…', false);
    final vaga = _proximaVaga[p.id];
    if (vaga == null) return ('Sem vagas nos próximos ${EspecialistasTela.diasDeBusca} dias', false);
    final dia = '${_diasDaSemana[vaga.data.weekday - 1]}, ${vaga.data.day} ${mesAbreviado(vaga.data).toLowerCase()}';
    return ('Vaga: $dia · ${formatarHora(vaga.horario)}', true);
  }

  // ---------- Partes da tela ----------

  Widget _topo() {
    final podeVoltar = Navigator.canPop(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          if (podeVoltar)
            BotaoCircular(icone: Icons.chevron_left_rounded, dica: 'Voltar', onPressed: () => Navigator.maybePop(context)),
          const Spacer(),
          const SinoNotificacoes(fundoClaro: true),
        ],
      ),
    );
  }

  Widget _buildBusca() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: TextField(
        controller: _busca,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: 15, color: context.cores.texto),
        decoration: InputDecoration(
          hintText: 'Nome ou especialidade',
          hintStyle: TextStyle(color: context.cores.textoFraco),
          prefixIcon: Icon(Icons.search_rounded, color: context.cores.textoSecundario),
          suffixIcon: _busca.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Limpar busca',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _busca.clear();
                    setState(() {});
                  },
                ),
          filled: true,
          fillColor: context.cores.superficie,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: context.cores.borda),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: context.cores.borda),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: CoresApp.azul, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _buildFiltroEspecialidade() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
      child: Row(
        children: [
          for (final (rotulo, valor) in [('Todos', null), for (final e in _especialidades) (e, e)])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChipFiltro(
                rotulo: rotulo,
                selecionado: _especialidade == valor,
                onTap: () => setState(() => _especialidade = valor),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResumo(int total) {
    final texto = _temFiltro
        ? '$total ${total == 1 ? 'encontrado' : 'encontrados'}'
        : '$total ${total == 1 ? 'profissional' : 'profissionais'}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Row(
        children: [
          Expanded(child: Text(texto, style: TextStyle(fontSize: 13, color: context.cores.textoSecundario))),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: corDoStatus(StatusProfissional.presente), shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text('presente agora', style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
        ],
      ),
    );
  }

  Widget _buildItem(Profissional profissional) {
    final (detalhe, temVaga) = _detalheVaga(profissional);
    return InkWell(
      onTap: () => Navigator.pushNamed(context, Rotas.perfilProfissional, arguments: profissional),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            AvatarIniciais(nome: profissional.nome, status: profissional.status),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profissional.nome,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto),
                  ),
                  Text(
                    profissional.especialidade,
                    style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
                  ),
                  Text(
                    detalhe,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: temVaga ? FontWeight.w600 : FontWeight.w400,
                      color: temVaga ? CoresApp.textoCor(context, CoresApp.azulTexto) : context.cores.textoSecundario,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.cores.textoFraco),
          ],
        ),
      ),
    );
  }

  Widget _buildLista() {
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
    if (_todos.isEmpty) {
      return Center(
        child: Text('Nenhum especialista cadastrado.', style: TextStyle(color: context.cores.textoSecundario)),
      );
    }
    final filtrados = _filtrados;
    if (filtrados.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Nenhum especialista encontrado.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.cores.textoSecundario),
              ),
              TextButton(onPressed: _limparFiltros, child: const Text('Limpar filtros')),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      children: [
        CartaoApp(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, p) in filtrados.indexed) ...[
                if (i > 0) Divider(height: 1, color: context.cores.borda),
                _buildItem(p),
              ],
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _filtrados.length;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _topo(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: Text(
                    'Especialistas',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: context.cores.tituloForte,
                    ),
                  ),
                ),
                _buildBusca(),
                if (_especialidades.length > 1) _buildFiltroEspecialidade(),
                if (!_carregando && !_erro && _todos.isNotEmpty) _buildResumo(total),
                Expanded(child: _buildLista()),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const GaspoBottomNav(currentIndex: GaspoBottomNav.inicio),
    );
  }
}
