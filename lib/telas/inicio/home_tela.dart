import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../dados/dados_exemplo.dart';
import '../../modelos/avaliacao_consulta.dart';
import '../../modelos/consulta.dart';
import '../../modelos/profissional.dart';
import '../../servicos/avaliacao_consulta_service.dart';
import '../../servicos/aviso_service.dart';
import '../../servicos/consulta_service.dart';
import '../../servicos/profissional_service.dart';
import '../../servicos/sessao_usuario.dart';
import '../../utils/formatadores.dart';
import '../../widgets/avatar_usuario.dart';
import '../../widgets/gaspo_bottom_nav.dart';
import '../../widgets/sino_notificacoes.dart';
import '../../widgets/visual_app.dart';

/// Início do paciente: cabeçalho com a próxima consulta e as quatro categorias,
/// cada uma com um resumo (quem está presente, avisos novos, avaliações pendentes).
class HomeTela extends StatefulWidget {
  const HomeTela({super.key});

  /// A partir desta largura, os cartões de categoria ficam em uma única linha.
  static const double larguraLayoutLargo = 800;

  @override
  State<HomeTela> createState() => _HomeTelaState();
}

class _HomeTelaState extends State<HomeTela> {
  static const List<String> _diasDaSemana = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];

  bool _carregandoConsulta = true;
  Consulta? _proxima;
  int? _presentes;
  int _avisosNovos = 0;
  int _avaliacoesPendentes = 0;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  /// Cada resumo é independente: se um falhar, os outros aparecem.
  Future<void> _carregar() async {
    await Future.wait([
      _carregarProxima(),
      _carregarPresentes(),
      _carregarAvisos(),
      _carregarPendentes(),
    ]);
  }

  Future<void> _carregarProxima() async {
    try {
      final ativas = await ConsultaService.instancia.listarAtivas();
      if (mounted) setState(() => _proxima = ativas.firstOrNull);
    } catch (_) {
      // Sem a próxima consulta, a faixa oferece o agendamento.
    } finally {
      if (mounted) setState(() => _carregandoConsulta = false);
    }
  }

  Future<void> _carregarPresentes() async {
    try {
      final lista = await ProfissionalService.instancia.listar();
      final presentes = lista.where((p) => p.status == StatusProfissional.presente).length;
      if (mounted) setState(() => _presentes = presentes);
    } catch (_) {}
  }

  Future<void> _carregarAvisos() async {
    try {
      final avisos = await AvisoService.instancia.listar();
      final novos = avisos.where((a) => a.visivelParaPacientes && a.publicadoHoje).length;
      if (mounted) setState(() => _avisosNovos = novos);
    } catch (_) {}
  }

  /// Consultas finalizadas que ainda não têm avaliação (mesmo profissional e dia).
  Future<void> _carregarPendentes() async {
    try {
      final resultados = await Future.wait([
        ConsultaService.instancia.listarHistorico(),
        AvaliacaoConsultaService.instancia.listarMinhas(),
      ]);
      final historico = resultados[0] as List<Consulta>;
      final avaliadas = resultados[1] as List<AvaliacaoConsulta>;
      final pendentes = historico.where((c) {
        if (c.status != StatusConsulta.finalizada) return false;
        return !avaliadas.any((a) => a.profissionalId == c.profissionalId && DateUtils.isSameDay(a.dataConsulta, c.dataHora));
      }).length;
      if (mounted) setState(() => _avaliacoesPendentes = pendentes);
    } catch (_) {}
  }

  Future<void> _abrir(String rota) async {
    await Navigator.pushNamed(context, rota);
    if (mounted) _carregar();
  }

  // ---------- Cabeçalho ----------

  Widget _cabecalho() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [CoresApp.cabecalho, CoresApp.marinho],
        ),
        boxShadow: [
          BoxShadow(color: CoresApp.marinho.withValues(alpha: 0.28), blurRadius: 30, offset: const Offset(0, 12)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            // Brilho ciano no canto e a linha de batimento ao fundo.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(1, -1),
                    radius: 1.1,
                    colors: [const Color(0xFF22C3E6).withValues(alpha: 0.30), const Color(0x0022C3E6)],
                  ),
                ),
              ),
            ),
            const Positioned(left: 0, right: 0, top: 58, height: 56, child: CustomPaint(painter: _PintorBatimento())),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                        ),
                        child: const AvatarUsuario(raio: 24, fundo: Colors.white24, corIcone: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bem-vindo ao GASPO',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13),
                            ),
                            Text(
                              usuarioAtual.nome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const SinoNotificacoes(),
                    ],
                  ),
                  const SizedBox(height: 52),
                  _faixaProximaConsulta(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Próxima consulta dentro do cabeçalho; sem nenhuma, um atalho para agendar.
  Widget _faixaProximaConsulta() {
    if (_carregandoConsulta) return const SizedBox(height: 62);
    final consulta = _proxima;

    final Widget bloco;
    final String linha1;
    final String linha2;
    final String rota;
    if (consulta == null) {
      bloco = const Icon(Icons.event_available_rounded, color: CoresApp.azulEscuro, size: 22);
      linha1 = 'Nenhuma consulta marcada';
      linha2 = 'Agendar uma consulta';
      rota = Rotas.agendamento;
    } else {
      final data = consulta.dataHora;
      bloco = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(mesAbreviado(data), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: CoresApp.azulEscuro)),
          Text(
            '${data.day}',
            style: const TextStyle(fontSize: 17, height: 1.1, fontWeight: FontWeight.w800, color: CoresApp.azulEscuro),
          ),
        ],
      );
      linha1 = 'Próxima consulta · ${_diasDaSemana[data.weekday - 1]}, ${formatarHora(TimeOfDay.fromDateTime(data))}';
      linha2 = [consulta.nomeProfissional, ?consulta.especialidadeProfissional].join(' · ');
      rota = Rotas.historico;
    }

    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrir(rota),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: bloco,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(linha1, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.75))),
                    Text(
                      linha2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Categorias ----------

  Widget _quadroCategorias() {
    final escuro = context.temaEscuro;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: escuro
              ? [CoresApp.azul.withValues(alpha: 0.18), const Color(0xFF22C3E6).withValues(alpha: 0.12)]
              : const [CoresApp.azulClaro, CoresApp.cianoClaro],
        ),
        border: Border.all(color: escuro ? Colors.white12 : CoresApp.azulBorda),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: CoresApp.azul, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Categorias',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: context.cores.tituloForte),
                ),
                Text(
                  'Escolha o serviço que você precisa.',
                  style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _cartoes() {
    final presentes = _presentes;
    return [
      _CartaoCategoria(
        titulo: 'Especialistas',
        icone: Icons.medical_services_outlined,
        cor: CoresApp.azulTexto,
        fundo: CoresApp.azulClaro,
        detalhe: presentes == null
            ? 'Médicos da unidade'
            : '$presentes ${presentes == 1 ? 'presente' : 'presentes'} agora',
        pontoVerde: presentes != null && presentes > 0,
        onTap: () => _abrir(Rotas.especialistas),
      ),
      _CartaoCategoria(
        titulo: 'Comunicados',
        icone: Icons.campaign_outlined,
        cor: CoresApp.laranja,
        fundo: CoresApp.laranjaClaro,
        detalhe: 'Avisos da unidade',
        selo: _avisosNovos == 0
            ? null
            : Selo(
                texto: _avisosNovos == 1 ? '1 novo' : '$_avisosNovos novos',
                cor: CoresApp.azulTexto,
                fundo: CoresApp.azulClaro,
              ),
        onTap: () => _abrir(Rotas.avisos),
      ),
      _CartaoCategoria(
        titulo: 'Avaliação',
        icone: Icons.star_outline_rounded,
        cor: CoresApp.verde,
        fundo: CoresApp.verdeClaro,
        detalhe: 'Conte como foi',
        selo: _avaliacoesPendentes == 0
            ? null
            : Selo(
                texto: _avaliacoesPendentes == 1 ? '1 pendente' : '$_avaliacoesPendentes pendentes',
                cor: CoresApp.laranja,
                fundo: CoresApp.laranjaClaro,
              ),
        onTap: () => _abrir(Rotas.avaliacaoConsulta),
      ),
      _CartaoCategoria(
        titulo: 'Localização',
        icone: Icons.place_outlined,
        cor: CoresApp.ciano,
        fundo: CoresApp.cianoClaro,
        detalhe: unidadeSaude.horarioFuncionamento ?? 'Endereço e contatos',
        onTap: () => _abrir(Rotas.localizacao),
      ),
    ];
  }

  Widget _gradeCartoes(double largura) {
    final cartoes = _cartoes();
    // Telas largas (web/tablet): os 4 cartões em uma única linha.
    final porLinha = largura >= HomeTela.larguraLayoutLargo ? 4 : 2;
    return Column(
      children: [
        for (var i = 0; i < cartoes.length; i += porLinha) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + porLinha && j < cartoes.length; j++) ...[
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _carregar,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _cabecalho(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _quadroCategorias(),
                            const SizedBox(height: 14),
                            _gradeCartoes(constraints.maxWidth),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const GaspoBottomNav(currentIndex: GaspoBottomNav.inicio),
    );
  }
}

/// Cartão de categoria: ícone colorido, selo ou seta, título e um resumo.
class _CartaoCategoria extends StatelessWidget {
  final String titulo;
  final IconData icone;
  final Color cor;
  final Color fundo;
  final String detalhe;
  final bool pontoVerde;
  final Widget? selo;
  final VoidCallback onTap;

  const _CartaoCategoria({
    required this.titulo,
    required this.icone,
    required this.cor,
    required this.fundo,
    required this.detalhe,
    this.pontoVerde = false,
    this.selo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CartaoApp(
      raio: 20,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TileIcone(icone: icone, cor: cor, fundo: fundo, tamanho: 48),
              const SizedBox(width: 8),
              // Com fonte grande, o selo quebra a linha em vez de estourar o cartão.
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: selo ?? Icon(Icons.north_east_rounded, size: 18, color: context.cores.textoFraco),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            titulo,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.cores.texto),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              if (pontoVerde) ...[
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(detalhe, style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Linha de batimento cardíaco discreta, com um trecho em destaque.
class _PintorBatimento extends CustomPainter {
  const _PintorBatimento();

  @override
  void paint(Canvas canvas, Size size) {
    final escala = size.height / 60;
    final y = size.height * 0.6;
    Path batimento(double inicio) => Path()
      ..moveTo(inicio, y)
      ..relativeLineTo(8 * escala, 10 * escala)
      ..relativeLineTo(10 * escala, -38 * escala)
      ..relativeLineTo(10 * escala, 32 * escala)
      ..relativeLineTo(8 * escala, -14 * escala);

    final linha = Path()..moveTo(0, y);
    for (var x = 0.0; x < size.width; x += 140 * escala) {
      linha
        ..lineTo(x + 96 * escala, y)
        ..addPath(batimento(x + 96 * escala), Offset.zero)
        ..moveTo(x + 132 * escala, y);
    }
    canvas.drawPath(
      linha,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.10),
    );
    canvas.drawPath(
      batimento(size.width * 0.54),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xBF67E8F9),
    );
  }

  @override
  bool shouldRepaint(_PintorBatimento oldDelegate) => false;
}
