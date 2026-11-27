import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/perfil_acesso.dart';
import '../../widgets/visual_acesso.dart';

/// Escolha do perfil de acesso (paciente ou funcionário), cadastro e ajuda.
class EntradaTela extends StatelessWidget {
  const EntradaTela({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutAcesso(
      mostrarVoltar: false,
      cartao: CartaoVidro(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Surgir(
              ordem: 2,
              child: CabecalhoCartao(
                titulo: 'Boas-vindas ao GASPO',
                subtitulo: 'Escolha como você quer acessar o aplicativo.',
              ),
            ),
            const SizedBox(height: 24),
            Surgir(
              ordem: 3,
              child: Text(
                'Entrar como:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                  color: context.cores.textoSecundario,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Surgir(
              ordem: 4,
              child: _OpcaoPerfil(
                perfil: PerfilAcesso.usuario,
                icone: Icons.person_outline_rounded,
                titulo: 'Usuário',
                descricao: 'Paciente: agende consultas e acompanhe avisos.',
              ),
            ),
            const SizedBox(height: 12),
            const Surgir(
              ordem: 5,
              child: _OpcaoPerfil(
                perfil: PerfilAcesso.funcionario,
                icone: Icons.badge_outlined,
                titulo: 'Funcionário',
                descricao: 'Equipe da unidade: médicos, agenda e avisos.',
              ),
            ),
            const SizedBox(height: 18),
            Divider(color: context.cores.borda, height: 1),
            const SizedBox(height: 10),
            Surgir(
              ordem: 6,
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Ainda não tem uma conta?', style: TextStyle(fontSize: 14, color: context.cores.texto)),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, Rotas.cadastro),
                      child: Text(
                        'Cadastrar-se',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: context.cores.destaque),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Surgir(
              ordem: 7,
              child: Center(
                child: TextButton.icon(
                  onPressed: () => Navigator.pushNamed(context, Rotas.ajuda),
                  icon: Icon(Icons.help_outline_rounded, size: 18, color: context.cores.textoSecundario),
                  label: Text('Ajuda', style: TextStyle(fontSize: 14, color: context.cores.textoSecundario)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cartão de escolha de perfil: realça e desliza a seta ao passar o mouse.
class _OpcaoPerfil extends StatefulWidget {
  final PerfilAcesso perfil;
  final IconData icone;
  final String titulo;
  final String descricao;

  const _OpcaoPerfil({required this.perfil, required this.icone, required this.titulo, required this.descricao});

  @override
  State<_OpcaoPerfil> createState() => _OpcaoPerfilState();
}

class _OpcaoPerfilState extends State<_OpcaoPerfil> {
  bool _sobre = false;

  @override
  Widget build(BuildContext context) {
    final escuro = context.temaEscuro;
    final destaque = context.cores.destaque;
    return MouseRegion(
      onEnter: (_) => setState(() => _sobre = true),
      onExit: (_) => setState(() => _sobre = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _sobre ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: escuro
              ? Colors.white.withValues(alpha: _sobre ? 0.10 : 0.06)
              : (_sobre ? Colors.white : const Color(0xFFF3F5FC)),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _sobre ? destaque : (escuro ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE3E7F3)),
            width: _sobre ? 1.6 : 1,
          ),
          boxShadow: [
            if (_sobre)
              BoxShadow(color: GaspoCores.azul.withValues(alpha: 0.18), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.pushNamed(context, Rotas.login, arguments: widget.perfil),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF3B6BFF), Color(0xFF002BFF)],
                      ),
                    ),
                    child: Icon(widget.icone, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.titulo,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: context.cores.tituloForte),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.descricao,
                          style: TextStyle(fontSize: 13, color: context.cores.textoSecundario, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  AnimatedPadding(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.only(left: _sobre ? 12 : 6),
                    child: Icon(Icons.arrow_forward_rounded, color: destaque),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
