import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/perfil_acesso.dart';
import '../../servicos/auth_service.dart';
import '../../utils/mensagens.dart';
import '../../utils/validadores.dart';
import '../../widgets/botao_destaque.dart';
import '../../widgets/visual_acesso.dart';

/// Login por CPF e senha, sobre o fundo ilustrado do GASPO.
///
/// Em telas largas, a apresentação do app fica à esquerda e o cartão de
/// vidro fosco com o formulário à direita; no celular, o cartão ocupa o centro.
class LoginTela extends StatefulWidget {
  final PerfilAcesso perfil;

  const LoginTela({super.key, this.perfil = PerfilAcesso.usuario});

  @override
  State<LoginTela> createState() => _LoginTelaState();
}

class _LoginTelaState extends State<LoginTela> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController cpfController = TextEditingController();
  final TextEditingController senhaController = TextEditingController();
  final _mascaraCpf = mascaraCpf();

  bool senhaOculta = true;
  bool _entrando = false;

  bool get _funcionario => widget.perfil == PerfilAcesso.funcionario;

  @override
  void dispose() {
    cpfController.dispose();
    senhaController.dispose();
    super.dispose();
  }

  Future<void> entrar() async {
    if (_entrando || !_formKey.currentState!.validate()) return;

    setState(() => _entrando = true);
    try {
      await AuthService.instancia.entrar(cpf: cpfController.text, senha: senhaController.text, perfil: widget.perfil);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _entrando = false);
      mostrarMensagem(context, e.mensagem);
      return;
    }
    if (!mounted) return;

    // Funcionário vai para o Painel Admin; paciente, para o Início.
    final destino = _funcionario ? Rotas.painelFuncionario : Rotas.home;
    Navigator.pushNamedAndRemoveUntil(context, destino, (_) => false);
  }

  Widget _formulario() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Surgir(
            ordem: 2,
            child: SeloAcesso(
              icone: _funcionario ? Icons.badge_outlined : Icons.person_outline,
              texto: _funcionario ? 'Acesso do funcionário' : 'Acesso do paciente',
            ),
          ),
          const SizedBox(height: 18),
          const Surgir(
            ordem: 3,
            child: CabecalhoCartao(
              titulo: 'Bem-vindo de volta',
              subtitulo: 'Informe seu CPF e sua senha para acessar o aplicativo.',
            ),
          ),
          const SizedBox(height: 28),

          // CAMPO CPF
          Surgir(
            ordem: 4,
            child: TextFormField(
              controller: cpfController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [_mascaraCpf],
              style: TextStyle(fontSize: 16, color: context.cores.texto, letterSpacing: 0.4),
              decoration: decoracaoCampoAcesso(context, 'CPF', Icons.badge_outlined, dica: '000.000.000-00'),
              validator: validarCpf,
            ),
          ),
          const SizedBox(height: 16),

          // CAMPO SENHA
          Surgir(
            ordem: 5,
            child: TextFormField(
              controller: senhaController,
              obscureText: senhaOculta,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => entrar(),
              style: TextStyle(fontSize: 16, color: context.cores.texto),
              decoration: decoracaoCampoAcesso(
                context,
                'Senha',
                Icons.lock_outline,
                sufixo: IconButton(
                  tooltip: senhaOculta ? 'Mostrar senha' : 'Ocultar senha',
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (filho, animacao) => ScaleTransition(scale: animacao, child: filho),
                    child: Icon(
                      senhaOculta ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      key: ValueKey(senhaOculta),
                      color: context.cores.titulo,
                    ),
                  ),
                  onPressed: () => setState(() => senhaOculta = !senhaOculta),
                ),
              ),
              validator: (v) => validarObrigatorio(v, 'Informe sua senha.'),
            ),
          ),
          const SizedBox(height: 28),

          // BOTÃO DE ENTRAR
          Surgir(
            ordem: 6,
            child: BotaoDestaque(texto: 'Entrar', onPressed: entrar, carregando: _entrando),
          ),
          const SizedBox(height: 18),
          Surgir(
            ordem: 7,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline_rounded, size: 14, color: context.cores.textoSecundario),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Use o CPF cadastrado na sua Unidade de Saúde',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: context.cores.textoSecundario),
                  ),
                ),
              ],
            ),
          ),

          // CRIAR CONTA (só pacientes criam conta pelo app)
          if (!_funcionario) ...[
            const SizedBox(height: 14),
            Divider(color: context.cores.borda, height: 1),
            const SizedBox(height: 10),
            Surgir(
              ordem: 8,
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Ainda não tem uma conta?', style: TextStyle(fontSize: 14, color: context.cores.texto)),
                    TextButton(
                      onPressed: () => Navigator.pushReplacementNamed(context, Rotas.cadastro),
                      child: Text(
                        'Criar conta',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: context.cores.destaque),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutAcesso(cartao: CartaoVidro(child: _formulario()));
  }
}
