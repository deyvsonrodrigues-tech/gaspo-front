import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/agenda.dart';
import '../../modelos/avaliacao.dart';
import '../../modelos/profissional.dart';
import '../../servicos/avaliacao_service.dart';
import '../../servicos/consulta_service.dart';
import '../../utils/formatadores.dart';
import '../../widgets/visual_app.dart';
import '../agendamento/agendamento_tela.dart';
import '../avaliacao/avaliacao_profissional_tela.dart';

/// Perfil do Profissional: dados, disponibilidade, próximos horários livres,
/// local de atendimento e avaliações dos pacientes.
class PerfilProfissionalTela extends StatefulWidget {
  final Profissional profissional;

  /// Permitem injetar outras implementações (ex.: nos testes).
  final ConsultaService? consultaService;
  final AvaliacaoService? avaliacaoService;

  const PerfilProfissionalTela({
    super.key,
    required this.profissional,
    this.consultaService,
    this.avaliacaoService,
  });

  @override
  State<PerfilProfissionalTela> createState() => _PerfilProfissionalTelaState();
}

class _PerfilProfissionalTelaState extends State<PerfilProfissionalTela> {
  static const int _diasDeBusca = 7;
  static const int _maximoHorarios = 8;
  static const List<String> _diasDaSemana = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
  static const List<String> _meses = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];

  late final ConsultaService _consultas = widget.consultaService ?? ConsultaService.instancia;
  late final AvaliacaoService _avaliacoesService = widget.avaliacaoService ?? AvaliacaoService.instancia;

  Profissional get _profissional => widget.profissional;

  List<HorarioAgenda> _horarios = [];
  List<Avaliacao> _avaliacoes = [];
  bool _carregando = true;
  bool _erro = false;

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
      final resultados = await Future.wait([_buscarProximosHorarios(), _avaliacoesService.listarPorProfissional(_profissional.id)]);
      if (!mounted) return;
      setState(() {
        _horarios = resultados[0] as List<HorarioAgenda>;
        _avaliacoes = resultados[1] as List<Avaliacao>;
      });
    } catch (_) {
      if (mounted) setState(() => _erro = true);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  /// A API busca horários livres por dia; percorre os próximos dias.
  Future<List<HorarioAgenda>> _buscarProximosHorarios() async {
    final agora = DateTime.now();
    final hoje = DateUtils.dateOnly(agora);
    final encontrados = <HorarioAgenda>[];
    for (var i = 0; i < _diasDeBusca && encontrados.length < _maximoHorarios; i++) {
      final dia = DateUtils.addDaysToDate(hoje, i);
      final livres = await _consultas.horariosDisponiveis(profissionalId: _profissional.id, data: dia);
      encontrados.addAll(livres.where((h) => _dataHora(h).isAfter(agora)));
    }
    return encontrados.take(_maximoHorarios).toList();
  }

  DateTime _dataHora(HorarioAgenda h) =>
      DateTime(h.data.year, h.data.month, h.data.day, h.horario.hour, h.horario.minute);

  String _diaPorExtenso(DateTime dia) => '${_diasDaSemana[dia.weekday - 1]}, ${dia.day} de ${_meses[dia.month - 1]}';

  Future<void> _agendar({HorarioAgenda? horario}) async {
    await Navigator.pushNamed(
      context,
      Rotas.agendamento,
      arguments: AgendamentoArgumentos(_profissional, horario: horario),
    );
    if (mounted) _carregar();
  }

  Future<void> _avaliar() async {
    await Navigator.pushNamed(
      context,
      Rotas.avaliacaoProfissional,
      arguments: AvaliacaoProfissionalArgumentos(medico: _profissional.nome, voltarAoEnviar: true),
    );
    if (mounted) _carregar();
  }

  /// Usa a média das avaliações registradas; sem nenhuma, mostra a nota de
  /// exemplo da lista de especialistas (a API não envia nota pronta).
  String get _resumoNota {
    final media = mediaDasNotas(_avaliacoes);
    final (nota, total) = media == null
        ? (_profissional.nota, _profissional.totalAvaliacoes)
        : (media, _avaliacoes.length);
    if (total == 0) return 'Sem avaliações';
    return '${nota.toStringAsFixed(1).replaceAll('.', ',')} · $total ${total == 1 ? 'avaliação' : 'avaliações'}';
  }

  (String, Color, Color) get _seloStatus => switch (_profissional.status) {
        StatusProfissional.presente => ('Presente agora', CoresApp.verde, CoresApp.verdeClaro),
        StatusProfissional.ocupado => ('Ocupado agora', CoresApp.laranja, CoresApp.laranjaClaro),
        StatusProfissional.ausente => ('Ausente hoje', CoresApp.cinza, const Color(0xFFF1F3F8)),
      };

  // ---------- Partes da tela ----------

  Widget _cabecalho() {
    final (status, cor, fundo) = _seloStatus;
    return Column(
      children: [
        AvatarIniciais(nome: _profissional.nome, status: _profissional.status, tamanho: 88),
        const SizedBox(height: 12),
        Text(
          _profissional.nome,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: context.cores.tituloForte),
        ),
        const SizedBox(height: 2),
        Text(
          _profissional.especialidade,
          style: TextStyle(fontSize: 15, color: context.cores.textoSecundario),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Selo(texto: status, cor: cor, fundo: fundo, ponto: true),
            Selo(
              texto: _resumoNota,
              cor: context.cores.texto,
              fundo: const Color(0xFFF1F3F8),
              icone: const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF5A524)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tituloCartao(String titulo, {String? acao, VoidCallback? onAcao}) {
    return Row(
      children: [
        Expanded(
          child: Text(titulo, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto)),
        ),
        if (acao != null)
          TextButton(
            onPressed: onAcao,
            style: TextButton.styleFrom(
              foregroundColor: CoresApp.textoCor(context, CoresApp.azulTexto),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(44, 36),
              textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            child: Text(acao),
          ),
      ],
    );
  }

  Widget _cartaoHorarios() {
    final Widget conteudo;
    if (_carregando) {
      conteudo = const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()));
    } else if (_erro) {
      conteudo = TextButton.icon(
        onPressed: _carregar,
        icon: const Icon(Icons.refresh),
        label: const Text('Não foi possível carregar. Tentar de novo'),
      );
    } else if (_horarios.isEmpty) {
      conteudo = Text(
        'Sem horários livres nos próximos $_diasDeBusca dias.',
        style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
      );
    } else {
      // Horários agrupados por dia, em grade de 4.
      final porDia = <DateTime, List<HorarioAgenda>>{};
      for (final h in _horarios) {
        porDia.putIfAbsent(DateUtils.dateOnly(h.data), () => []).add(h);
      }
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final MapEntry(key: dia, value: horarios) in porDia.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Text(_diaPorExtenso(dia), style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
            ),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2,
              children: [
                for (final horario in horarios)
                  OutlinedButton(
                    onPressed: () => _agendar(horario: horario),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: context.cores.texto,
                      side: BorderSide(color: context.cores.borda),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    child: Text(formatarHora(horario.horario)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ],
      );
    }
    return CartaoApp(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tituloCartao('Próximos horários livres', acao: 'Ver agenda', onAcao: () => _agendar()),
          Padding(padding: const EdgeInsets.only(right: 8), child: conteudo),
        ],
      ),
    );
  }

  Widget _linhaInfo(IconData icone, Color cor, Color fundo, String titulo, String texto, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            TileIcone(icone: icone, cor: cor, fundo: fundo),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto)),
                  Text(texto, style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
                ],
              ),
            ),
            if (onTap != null) Icon(Icons.chevron_right_rounded, color: context.cores.textoFraco),
          ],
        ),
      ),
    );
  }

  Widget _cartaoAtendimento() {
    final unidade = _profissional.unidade;
    final contato = [?_profissional.email, ?_profissional.telefone];
    if (unidade == null && contato.isEmpty) {
      return Text(
        'Informações de atendimento não cadastradas.',
        style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
      );
    }
    final linhas = [
      if (unidade != null)
        _linhaInfo(
          Icons.place_outlined,
          CoresApp.ciano,
          CoresApp.cianoClaro,
          unidade.nome ?? 'Unidade de Saúde',
          [unidade.endereco, ?unidade.horarioFuncionamento].join(' · '),
          onTap: () => Navigator.pushNamed(context, Rotas.localizacao),
        ),
      if (contato.isNotEmpty)
        _linhaInfo(Icons.mail_outline_rounded, CoresApp.azulTexto, CoresApp.azulClaro, 'Contato', contato.join(' · ')),
    ];
    return CartaoApp(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, linha) in linhas.indexed) ...[
            if (i > 0) Divider(height: 1, color: context.cores.borda),
            linha,
          ],
        ],
      ),
    );
  }

  Widget _cartaoAvaliacoes() {
    return CartaoApp(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tituloCartao('Avaliações', acao: 'Avaliar', onAcao: _avaliar),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _carregando || _erro
                ? const SizedBox.shrink()
                : _avaliacoes.isEmpty
                    ? Text(
                        'Ainda não há avaliações deste profissional.',
                        style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, avaliacao) in _avaliacoes.indexed) ...[
                            if (i > 0) Divider(height: 24, color: context.cores.borda),
                            _avaliacao(avaliacao),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _avaliacao(Avaliacao avaliacao) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 5; i++)
              Icon(
                Icons.star_rounded,
                size: 16,
                color: i < avaliacao.nota ? const Color(0xFFF5A524) : context.cores.estrelaInativa,
              ),
            const Spacer(),
            Text(formatarData(avaliacao.dataAvaliacao), style: TextStyle(fontSize: 12, color: context.cores.textoFraco)),
          ],
        ),
        if (avaliacao.comentario != null) ...[
          const SizedBox(height: 6),
          Text(
            '“${avaliacao.comentario!}”',
            style: TextStyle(fontSize: 14, height: 1.45, color: context.cores.texto),
          ),
        ],
        const SizedBox(height: 4),
        Text(avaliacao.nomePaciente ?? 'Paciente', style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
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
                const BarraTopoApp(titulo: 'Profissional'),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _cabecalho(),
                        const SizedBox(height: 20),
                        _cartaoHorarios(),
                        const SizedBox(height: 14),
                        _cartaoAtendimento(),
                        const SizedBox(height: 14),
                        _cartaoAvaliacoes(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: context.cores.superficie,
          border: Border(top: BorderSide(color: context.cores.borda)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: BotaoPrimarioApp(texto: 'Agendar consulta', onPressed: () => _agendar()),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
