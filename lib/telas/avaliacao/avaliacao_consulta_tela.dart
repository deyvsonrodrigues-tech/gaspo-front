import 'package:flutter/material.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/avaliacao_consulta.dart';
import '../../modelos/consulta.dart';
import '../../modelos/profissional.dart';
import '../../servicos/avaliacao_consulta_service.dart';
import '../../servicos/consulta_service.dart';
import '../../servicos/profissional_service.dart';
import '../../utils/formatadores.dart';
import '../../utils/mensagens.dart';
import '../../utils/validadores.dart';
import '../../widgets/visual_app.dart';

/// Avaliação da consulta (etapa 1 de 2). Parte das consultas realizadas que
/// ainda não foram avaliadas; "Avaliar outra consulta" permite informar o
/// profissional e a data à mão.
class AvaliacaoConsultaTela extends StatefulWidget {
  /// Permitem injetar outras implementações (ex.: nos testes).
  final AvaliacaoConsultaService? service;
  final ConsultaService? consultaService;

  const AvaliacaoConsultaTela({super.key, this.service, this.consultaService});

  static const List<String> rotulosNota = ['Ruim', 'Regular', 'Bom', 'Muito bom', 'Excelente'];
  static const int tamanhoMaximoComentario = 500;

  @override
  State<AvaliacaoConsultaTela> createState() => _AvaliacaoConsultaTelaState();
}

class _AvaliacaoConsultaTelaState extends State<AvaliacaoConsultaTela> {
  static const List<String> _diasDaSemana = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];

  late final AvaliacaoConsultaService _avaliacoes = widget.service ?? AvaliacaoConsultaService.instancia;
  late final ConsultaService _consultas = widget.consultaService ?? ConsultaService.instancia;

  final _formKey = GlobalKey<FormState>();
  final _dataController = TextEditingController();
  final _horarioController = TextEditingController();
  final _comentarioController = TextEditingController();
  final _dataMask = MaskTextInputFormatter(mask: '##/##/####', filter: {'#': RegExp(r'[0-9]')});
  final _horarioMask = MaskTextInputFormatter(mask: '##:##', filter: {'#': RegExp(r'[0-9]')});

  /// Consultas realizadas ainda sem avaliação (nulo enquanto carrega).
  List<Consulta>? _pendentes;
  Consulta? _selecionada;
  bool _manual = false;

  List<Profissional> _profissionais = [];
  String? _profissionalSelecionado;

  int _nota = 0;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _dataController.dispose();
    _horarioController.dispose();
    _comentarioController.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    ProfissionalService.instancia.listar().then((lista) {
      if (mounted) setState(() => _profissionais = lista);
    }).catchError((_) {});

    var pendentes = <Consulta>[];
    try {
      final resultados = await Future.wait([_consultas.listarHistorico(), _avaliacoes.listarMinhas()]);
      final historico = resultados[0] as List<Consulta>;
      final avaliadas = resultados[1] as List<AvaliacaoConsulta>;
      pendentes = historico
          .where((c) => c.status == StatusConsulta.finalizada)
          .where((c) => !avaliadas.any(
                (a) => a.profissionalId == c.profissionalId && DateUtils.isSameDay(a.dataConsulta, c.dataHora),
              ))
          .take(3)
          .toList();
    } catch (_) {
      // Sem a lista, a avaliação é feita informando os dados à mão.
    }
    if (!mounted) return;
    setState(() {
      _pendentes = pendentes;
      _selecionada = pendentes.firstOrNull;
      _manual = pendentes.isEmpty;
    });
  }

  String? _validarData(String? valor) {
    if (valor == null || valor.trim().isEmpty) return 'Informe a data.';
    final data = lerData(valor);
    if (data == null) return 'Data inválida.';
    if (data.isAfter(DateTime.now())) return 'Data no futuro.';
    return null;
  }

  String? _validarHorario(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return null; // opcional
    if (texto.length != 5) return 'Horário incompleto.';
    final hora = int.parse(texto.substring(0, 2));
    final minuto = int.parse(texto.substring(3));
    return hora > 23 || minuto > 59 ? 'Horário inválido.' : null;
  }

  /// Salva a avaliação da consulta e segue para a avaliação do profissional.
  Future<void> _enviar() async {
    if (_manual && !_formKey.currentState!.validate()) return;
    if (_nota == 0) {
      mostrarMensagem(context, 'Toque nas estrelas para dar uma nota.');
      return;
    }

    final DadosAvaliacaoConsulta dados;
    final String nomeProfissional;
    final consulta = _selecionada;
    if (!_manual && consulta != null) {
      nomeProfissional = consulta.nomeProfissional;
      dados = DadosAvaliacaoConsulta(
        nota: _nota,
        comentario: _comentarioController.text,
        especialidade: consulta.especialidadeProfissional,
        profissionalId: consulta.profissionalId,
        dataConsulta: DateUtils.dateOnly(consulta.dataHora),
        horarioConsulta: TimeOfDay.fromDateTime(consulta.dataHora),
        unidade: consulta.nomeUnidade,
      );
    } else {
      final profissional = _profissionais.firstWhere((p) => p.nome == _profissionalSelecionado);
      final horario = _horarioController.text.trim();
      nomeProfissional = profissional.nome;
      dados = DadosAvaliacaoConsulta(
        nota: _nota,
        comentario: _comentarioController.text,
        profissionalId: profissional.id,
        dataConsulta: lerData(_dataController.text)!,
        horarioConsulta: horario.isEmpty
            ? null
            : TimeOfDay(hour: int.parse(horario.substring(0, 2)), minute: int.parse(horario.substring(3))),
      );
    }

    setState(() => _enviando = true);
    try {
      await _avaliacoes.avaliar(dados);
    } on AvaliacaoConsultaException catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      mostrarMensagem(context, e.mensagem);
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() => _enviando = false);
      mostrarMensagem(context, 'Não foi possível enviar a avaliação. Tente novamente.');
      return;
    }
    if (!mounted) return;
    setState(() => _enviando = false);
    mostrarMensagem(context, 'Avaliação da consulta registrada.');

    // O profissional desta consulta já chega selecionado na próxima etapa.
    Navigator.pushNamed(context, Rotas.avaliacaoProfissional, arguments: nomeProfissional);
  }

  // ---------- Partes da tela ----------

  Widget _topo() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              BotaoCircular(icone: Icons.close_rounded, dica: 'Fechar', onPressed: () => Navigator.maybePop(context)),
              Expanded(
                child: Text(
                  'Etapa 1 de 2',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.cores.textoSecundario),
                ),
              ),
              const SizedBox(width: 44),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: 0.5,
              minHeight: 4,
              color: CoresApp.azul,
              backgroundColor: context.cores.borda,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartaoConsulta(Consulta consulta, {required bool varias}) {
    final selecionada = consulta == _selecionada;
    final hora = formatarHora(TimeOfDay.fromDateTime(consulta.dataHora));
    final detalhes = [?consulta.especialidadeProfissional, _diasDaSemana[consulta.dataHora.weekday - 1], hora, ?consulta.nomeUnidade];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selecionada,
        child: CartaoApp(
          corBorda: varias && selecionada ? CoresApp.azul : null,
          larguraBorda: varias && selecionada ? 2 : 1,
          onTap: varias ? () => setState(() => _selecionada = consulta) : null,
          child: Row(
            children: [
              BlocoData(data: consulta.dataHora, apagado: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      consulta.nomeProfissional,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto),
                    ),
                    Text(detalhes.join(' · '), style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const SeloConsulta(status: StatusConsulta.finalizada),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decoracao(String rotulo, IconData icone, {String? dica}) {
    OutlineInputBorder borda(Color cor, [double largura = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: cor, width: largura),
        );
    return InputDecoration(
      labelText: rotulo,
      hintText: dica,
      prefixIcon: Icon(icone, color: context.cores.textoSecundario),
      filled: true,
      fillColor: context.cores.superficie,
      border: borda(context.cores.borda),
      enabledBorder: borda(context.cores.borda),
      focusedBorder: borda(CoresApp.azul, 2),
    );
  }

  /// Informar a consulta à mão: profissional, data e horário (opcional).
  Widget _camposManuais() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _profissionalSelecionado,
            decoration: _decoracao('Profissional', Icons.person_outline_rounded),
            items: [
              for (final p in _profissionais)
                DropdownMenuItem(value: p.nome, child: Text(p.nome, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (valor) => setState(() => _profissionalSelecionado = valor),
            validator: (v) => v == null ? 'Escolha o profissional.' : null,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _dataController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [_dataMask],
                  decoration: _decoracao('Data', Icons.calendar_today_outlined, dica: 'dd/mm/aaaa'),
                  validator: _validarData,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _horarioController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [_horarioMask],
                  decoration: _decoracao('Horário', Icons.schedule_rounded, dica: 'hh:mm'),
                  validator: _validarHorario,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _consulta() {
    final pendentes = _pendentes;
    if (pendentes == null) {
      return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
    }
    if (_manual) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _camposManuais(),
          if (pendentes.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _manual = false),
              child: const Text('Escolher uma consulta realizada'),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final c in pendentes) _cartaoConsulta(c, varias: pendentes.length > 1),
        TextButton(
          onPressed: () => setState(() => _manual = true),
          child: const Text('Avaliar outra consulta'),
        ),
      ],
    );
  }

  Widget _estrelas() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              Semantics(
                button: true,
                selected: i <= _nota,
                label: '$i ${i == 1 ? 'estrela' : 'estrelas'}, ${AvaliacaoConsultaTela.rotulosNota[i - 1]}',
                excludeSemantics: true,
                child: InkResponse(
                  onTap: () => setState(() => _nota = i),
                  radius: 28,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: AnimatedScale(
                      scale: i <= _nota ? 1.0 : 0.92,
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        i <= _nota ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 44,
                        color: i <= _nota ? const Color(0xFFF5A524) : context.cores.textoFraco,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _nota == 0 ? 'Toque para dar uma nota' : AvaliacaoConsultaTela.rotulosNota[_nota - 1],
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: _nota == 0 ? context.cores.textoSecundario : context.cores.texto,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          AvaliacaoConsultaTela.rotulosNota.join(' · '),
          style: TextStyle(fontSize: 12, color: context.cores.textoSecundario),
        ),
      ],
    );
  }

  Widget _comentario() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Comentário (opcional)',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.cores.texto),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _comentarioController,
          minLines: 3,
          maxLines: 5,
          maxLength: AvaliacaoConsultaTela.tamanhoMaximoComentario,
          style: TextStyle(fontSize: 15, color: context.cores.texto),
          decoration: InputDecoration(
            hintText: 'O que foi bom? O que pode melhorar?',
            hintStyle: TextStyle(color: context.cores.textoFraco),
            filled: true,
            fillColor: context.cores.superficie,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: context.cores.borda)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.cores.borda),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: CoresApp.azul, width: 2),
            ),
          ),
        ),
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
              children: [
                _topo(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Como foi sua consulta?',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: context.cores.tituloForte,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sua avaliação ajuda a unidade a melhorar o atendimento.',
                          style: TextStyle(fontSize: 15, color: context.cores.textoSecundario),
                        ),
                        const SizedBox(height: 18),
                        _consulta(),
                        const SizedBox(height: 12),
                        _estrelas(),
                        const SizedBox(height: 22),
                        _comentario(),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Column(
                    children: [
                      BotaoPrimarioApp(texto: 'Continuar para o profissional', onPressed: _enviar, carregando: _enviando),
                      TextButton(
                        onPressed: () => Navigator.maybePop(context),
                        child: const Text('Agora não'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
