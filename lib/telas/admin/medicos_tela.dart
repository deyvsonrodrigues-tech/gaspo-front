import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/profissional.dart';
import '../../servicos/profissional_service.dart';
import '../../utils/mensagens.dart';
import '../../widgets/estrutura_funcionario.dart';
import '../../widgets/visual_app.dart';

/// Painel Admin: lista de médicos, com cadastro, edição, status e remoção.
class MedicosTela extends StatefulWidget {
  /// Permite injetar outra implementação (ex.: nos testes).
  final ProfissionalService? service;

  const MedicosTela({super.key, this.service});

  @override
  State<MedicosTela> createState() => _MedicosTelaState();
}

class _MedicosTelaState extends State<MedicosTela> {
  late final ProfissionalService _service = widget.service ?? ProfissionalService.instancia;

  List<Profissional> _profissionais = [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final lista = await _service.listar();
      if (mounted) setState(() => _profissionais = List.of(lista)..sort((a, b) => a.nome.compareTo(b.nome)));
    } catch (_) {
      if (mounted) mostrarMensagem(context, 'Não foi possível carregar os médicos.');
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  /// Abre o formulário; ao voltar com uma mensagem, mostra e recarrega.
  Future<void> _abrirFormulario([Profissional? profissional]) async {
    final mensagem = await Navigator.pushNamed(context, Rotas.formularioMedico, arguments: profissional);
    if (!mounted) return;
    if (mensagem is String) mostrarMensagem(context, mensagem);
    _carregar();
  }

  Future<void> _alterarStatus(Profissional profissional, StatusProfissional status) async {
    if (profissional.status == status) return;
    try {
      final atualizado = await _service.atualizarStatus(profissional.id, status);
      if (!mounted) return;
      setState(() {
        final indice = _profissionais.indexOf(profissional);
        if (indice != -1) _profissionais[indice] = atualizado;
      });
    } catch (_) {
      if (mounted) mostrarMensagem(context, 'Não foi possível alterar o status.');
    }
  }

  Future<void> _remover(Profissional profissional) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover médico'),
        content: Text('Remover ${profissional.nome} da lista de médicos?'),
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
      await _service.remover(profissional.id);
      if (!mounted) return;
      setState(() => _profissionais.remove(profissional));
      mostrarMensagem(context, '${profissional.nome} foi removido.');
    } catch (_) {
      if (mounted) mostrarMensagem(context, 'Não foi possível remover o médico.');
    }
  }

  /// Médicos | Avisos. Avisos abre a tela de avisos publicados.
  Widget _segmento() {
    Widget opcao(String rotulo, bool selecionado, VoidCallback? onTap) {
      return Expanded(
        child: Semantics(
          selected: selecionado,
          button: true,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selecionado ? context.cores.superficie : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                boxShadow: [
                  if (selecionado)
                    BoxShadow(color: const Color(0xFF0F1730).withValues(alpha: 0.08), blurRadius: 4, offset: const Offset(0, 1)),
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
      child: Row(
        children: [
          opcao('Médicos', true, null),
          opcao('Avisos', false, () => Navigator.pushNamed(context, Rotas.avisosPublicados)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _profissionais.length;
    return EstruturaFuncionario(
      atual: SecaoFuncionario.medicos,
      corpo: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // No celular esta aba é o "Mais" (Médicos e Avisos).
                CabecalhoFuncionario(titulo: EstruturaFuncionario.menuLateral(context) ? 'Médicos' : 'Mais'),
                const SizedBox(height: 14),
                _segmento(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _carregando ? '' : '$total ${total == 1 ? 'profissional' : 'profissionais'}',
                        style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _abrirFormulario(),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Novo médico'),
                      style: FilledButton.styleFrom(
                        backgroundColor: CoresApp.fundoSuave(context, CoresApp.azulClaro, CoresApp.azul),
                        foregroundColor: CoresApp.textoCor(context, CoresApp.azulTexto),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_carregando)
                  const Center(child: CircularProgressIndicator())
                else if (_profissionais.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text('Nenhum médico cadastrado.', style: TextStyle(color: context.cores.textoSecundario)),
                    ),
                  )
                else
                  CartaoApp(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, profissional) in _profissionais.indexed) ...[
                          if (i > 0) Divider(height: 1, color: context.cores.borda),
                          _ItemMedico(
                            profissional: profissional,
                            onStatus: (status) => _alterarStatus(profissional, status),
                            onEditar: () => _abrirFormulario(profissional),
                            onRemover: () => _remover(profissional),
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  'O status muda num toque, direto na lista. Editar e remover ficam no lápis.',
                  style: TextStyle(fontSize: 12, color: context.cores.textoSecundario),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemMedico extends StatelessWidget {
  final Profissional profissional;
  final ValueChanged<StatusProfissional> onStatus;
  final VoidCallback onEditar;
  final VoidCallback onRemover;

  const _ItemMedico({
    required this.profissional,
    required this.onStatus,
    required this.onEditar,
    required this.onRemover,
  });

  (Color, Color) _cores(StatusProfissional s) => switch (s) {
        StatusProfissional.presente => (CoresApp.verde, CoresApp.verdeClaro),
        StatusProfissional.ocupado => (CoresApp.laranja, CoresApp.laranjaClaro),
        StatusProfissional.ausente => (CoresApp.cinza, const Color(0xFFF1F3F8)),
      };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AvatarIniciais(nome: profissional.nome, status: profissional.status, tamanho: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profissional.nome,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto),
                    ),
                    Text(
                      profissional.especialidade,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: context.cores.textoSecundario),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Editar ou remover ${profissional.nome}',
                icon: Icon(Icons.edit_outlined, color: context.cores.textoSecundario),
                onSelected: (acao) => acao == 'editar' ? onEditar() : onRemover(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'editar', child: Text('Editar médico')),
                  PopupMenuItem(value: 'remover', child: Text('Remover médico')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Status em três opções; a escolhida fica em destaque.
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: context.cores.superficieAlternativa,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  for (final status in StatusProfissional.values)
                    Expanded(
                      child: Semantics(
                        selected: status == profissional.status,
                        button: true,
                        child: GestureDetector(
                          onTap: () => onStatus(status),
                          child: Container(
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: status == profissional.status ? context.cores.superficie : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                if (status == profissional.status)
                                  BoxShadow(
                                    color: const Color(0xFF0F1730).withValues(alpha: 0.06),
                                    blurRadius: 3,
                                    offset: const Offset(0, 1),
                                  ),
                              ],
                            ),
                            child: Text(
                              status.rotulo,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: status == profissional.status
                                    ? CoresApp.textoCor(context, _cores(status).$1)
                                    : context.cores.textoSecundario,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
