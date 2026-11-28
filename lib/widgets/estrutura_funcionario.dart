import 'package:flutter/material.dart';

import '../app/rotas.dart';
import '../app/tema.dart';
import '../servicos/sessao_usuario.dart';
import '../utils/sessao.dart';
import 'visual_app.dart';

/// Seções do painel do funcionário.
enum SecaoFuncionario {
  painel('Painel', Icons.space_dashboard_outlined, Rotas.painelFuncionario),
  consultas('Consultas', Icons.calendar_today_outlined, Rotas.consultasMarcadas),
  agenda('Agenda', Icons.schedule_rounded, Rotas.cadastroHorarios),
  medicos('Médicos', Icons.medical_services_outlined, Rotas.medicos);

  final String rotulo;
  final IconData icone;
  final String rota;

  const SecaoFuncionario(this.rotulo, this.icone, this.rota);
}

/// Estrutura das telas do funcionário: menu lateral escuro no computador e
/// abas embaixo (Painel, Consultas, Agenda, Mais) no celular.
class EstruturaFuncionario extends StatelessWidget {
  final SecaoFuncionario atual;
  final Widget corpo;

  /// A partir desta largura, o menu fica na lateral.
  static const double larguraMenuLateral = 900;

  const EstruturaFuncionario({super.key, required this.atual, required this.corpo});

  /// No computador o menu lateral já mostra o "Sair"; no celular, a tela mostra.
  static bool menuLateral(BuildContext context) => MediaQuery.sizeOf(context).width >= larguraMenuLateral;

  static void irPara(BuildContext context, SecaoFuncionario secao, {SecaoFuncionario? atual}) {
    if (secao == atual) return;
    Navigator.pushNamedAndRemoveUntil(context, secao.rota, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    if (menuLateral(context)) {
      return Scaffold(
        body: Row(
          children: [
            _MenuLateral(atual: atual),
            Expanded(child: SafeArea(child: corpo)),
          ],
        ),
      );
    }
    return Scaffold(
      body: SafeArea(child: corpo),
      bottomNavigationBar: NavigationBar(
        selectedIndex: atual.index,
        height: 68,
        backgroundColor: context.cores.superficie,
        indicatorColor: CoresApp.fundoSuave(context, CoresApp.azulClaro, CoresApp.azul),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) => irPara(context, SecaoFuncionario.values[i], atual: atual),
        destinations: [
          for (final secao in SecaoFuncionario.values)
            NavigationDestination(
              icon: Icon(secao == SecaoFuncionario.medicos ? Icons.more_horiz_rounded : secao.icone),
              label: secao == SecaoFuncionario.medicos ? 'Mais' : secao.rotulo,
            ),
        ],
      ),
    );
  }
}

class _MenuLateral extends StatelessWidget {
  final SecaoFuncionario atual;

  const _MenuLateral({required this.atual});

  Widget _item(BuildContext context, IconData icone, String rotulo, bool selecionado, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selecionado ? Colors.white.withValues(alpha: 0.10) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(icone, size: 20, color: selecionado ? Colors.white : const Color(0xFFC9D2E8)),
                const SizedBox(width: 12),
                Text(
                  rotulo,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selecionado ? FontWeight.w600 : FontWeight.w500,
                    color: selecionado ? Colors.white : const Color(0xFFC9D2E8),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nome = usuarioAtual.nome;
    return Container(
      width: 248,
      color: CoresApp.marinho,
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 24),
                child: Image.asset('assets/logo_gaspo_horizontal_escuro.png', height: 40),
              ),
              for (final secao in SecaoFuncionario.values)
                _item(
                  context,
                  secao.icone,
                  secao.rotulo,
                  secao == atual,
                  () => EstruturaFuncionario.irPara(context, secao, atual: atual),
                ),
              _item(
                context,
                Icons.campaign_outlined,
                'Avisos',
                false,
                () => Navigator.pushNamed(context, Rotas.avisosPublicados),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.12)))),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      child: Text(
                        iniciaisDe(nome.isEmpty ? 'Funcionário' : nome),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nome.isEmpty ? 'Funcionário' : nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                          const Text('Equipe da unidade', style: TextStyle(fontSize: 12, color: Color(0xFFC9D2E8))),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sair da conta',
                      onPressed: () => sairDaConta(context),
                      icon: const Icon(Icons.logout_rounded, color: Color(0xFFC9D2E8), size: 20),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cabeçalho das telas do funcionário: título grande e ações à direita.
class CabecalhoFuncionario extends StatelessWidget {
  final String titulo;
  final String? sobretitulo;
  final List<Widget> acoes;

  const CabecalhoFuncionario({super.key, required this.titulo, this.sobretitulo, this.acoes = const []});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      runSpacing: 12,
      spacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sobretitulo != null)
              Text(sobretitulo!, style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
            Text(
              titulo,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: context.cores.tituloForte),
            ),
          ],
        ),
        if (acoes.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: acoes),
      ],
    );
  }
}
