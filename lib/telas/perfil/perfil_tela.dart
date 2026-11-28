import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../servicos/preferencias.dart';
import '../../servicos/sessao_usuario.dart';
import '../../utils/sessao.dart';
import '../../widgets/avatar_usuario.dart';
import '../../widgets/gaspo_bottom_nav.dart';
import '../../widgets/visual_app.dart';

/// Perfil do paciente: foto, dados pessoais, preferências e suporte.
class PerfilTela extends StatelessWidget {
  const PerfilTela({super.key});

  /// CPF com o meio à mostra (***.982.247-**), para identificar sem expor.
  static String? cpfMascarado(String? cpf) {
    final digitos = cpf?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (digitos.length != 11) return null;
    return '***.${digitos.substring(3, 6)}.${digitos.substring(6, 9)}-**';
  }

  Widget _secao(BuildContext context, String titulo, List<Widget> linhas) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.only(bottom: 8), child: TituloSecao(titulo)),
          CartaoApp(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, linha) in linhas.indexed) ...[
                  if (i > 0) Divider(height: 1, color: context.cores.borda),
                  linha,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Linha de dado (rótulo acima, valor abaixo), sem ação.
  Widget _dado(BuildContext context, IconData icone, String rotulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          TileIcone(icone: icone, cor: CoresApp.cinza, fundo: const Color(0xFFF1F3F8)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rotulo, style: TextStyle(fontSize: 12, color: context.cores.textoSecundario)),
                Text(valor, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Linha com interruptor (ListTile: o toque na linha inteira liga e desliga).
  Widget _interruptor(
    BuildContext context, {
    required IconData icone,
    required String titulo,
    String? subtitulo,
    required bool valor,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: TileIcone(icone: icone, cor: CoresApp.azulTexto, fundo: CoresApp.azulClaro),
      title: Text(titulo, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.cores.texto)),
      subtitle: subtitulo == null
          ? null
          : Text(subtitulo, style: TextStyle(fontSize: 12, color: context.cores.textoSecundario)),
      trailing: Switch(
        value: valor,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: CoresApp.azul,
      ),
      onTap: () => onChanged(!valor),
    );
  }

  Widget _acao(
    BuildContext context, {
    required IconData icone,
    required String titulo,
    required VoidCallback onTap,
    bool perigo = false,
  }) {
    const vermelho = Color(0xFFC4321F);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: TileIcone(
        icone: icone,
        cor: perigo ? vermelho : CoresApp.cinza,
        fundo: perigo ? const Color(0xFFFDECEA) : const Color(0xFFF1F3F8),
      ),
      title: Text(
        titulo,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: perigo ? CoresApp.textoCor(context, vermelho) : context.cores.texto,
        ),
      ),
      trailing: perigo ? null : Icon(Icons.chevron_right_rounded, color: context.cores.textoFraco),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = usuarioAtual;
    final cpf = cpfMascarado(usuario.cpf);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                Text(
                  'Perfil',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: context.cores.tituloForte),
                ),
                const SizedBox(height: 14),

                // CARTÃO DO USUÁRIO: tocar na foto abre câmera, galeria ou remover.
                CartaoApp(
                  child: Row(
                    children: [
                      // Nó próprio para o leitor de tela anunciar "Alterar foto do perfil".
                      Semantics(
                        container: true,
                        child: AvatarUsuario(
                          raio: 32,
                          editavel: true,
                          fundo: CoresApp.fundoSuave(context, CoresApp.azulBorda, CoresApp.azul),
                          corIcone: CoresApp.textoCor(context, CoresApp.azulEscuro),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              usuario.nome,
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.cores.texto),
                            ),
                            if (cpf != null)
                              Text('CPF $cpf', style: TextStyle(fontSize: 13, color: context.cores.textoSecundario)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                _secao(context, 'Dados pessoais', [
                  _dado(context, Icons.mail_outline_rounded, 'E-mail', usuario.email ?? 'Não informado'),
                  _dado(context, Icons.phone_outlined, 'Telefone', usuario.telefone ?? 'Não informado'),
                  // A API não guarda endereço; aparece só no modo local.
                  if (usuario.endereco != null) _dado(context, Icons.place_outlined, 'Endereço', usuario.endereco!),
                ]),

                // Preferências salvas no aparelho; a tela acompanha as mudanças.
                ListenableBuilder(
                  listenable: Preferencias.instancia,
                  builder: (context, _) {
                    final preferencias = Preferencias.instancia;
                    return _secao(context, 'Preferências', [
                      _interruptor(
                        context,
                        icone: Icons.dark_mode_outlined,
                        titulo: 'Modo escuro',
                        valor: preferencias.modoEscuro,
                        onChanged: preferencias.definirModoEscuro,
                      ),
                      _interruptor(
                        context,
                        icone: Icons.notifications_off_outlined,
                        titulo: 'Modo silencioso',
                        subtitulo: preferencias.modoSilencioso
                            ? 'Alertas de notificações ocultos'
                            : 'Esconde contadores e destaques',
                        valor: preferencias.modoSilencioso,
                        onChanged: preferencias.definirModoSilencioso,
                      ),
                    ]);
                  },
                ),

                _secao(context, 'Suporte', [
                  _acao(
                    context,
                    icone: Icons.help_outline_rounded,
                    titulo: 'Ajuda e contatos',
                    onTap: () => Navigator.pushNamed(context, Rotas.ajuda),
                  ),
                  _acao(
                    context,
                    icone: Icons.logout_rounded,
                    titulo: 'Sair da conta',
                    perigo: true,
                    onTap: () => sairDaConta(context),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const GaspoBottomNav(currentIndex: GaspoBottomNav.perfil),
    );
  }
}
