import 'package:flutter/material.dart';

import '../../app/rotas.dart';
import '../../app/tema.dart';
import '../../modelos/usuario.dart';
import '../../servicos/auth_service.dart';
import '../../utils/mensagens.dart';
import '../../utils/validadores.dart';
import '../../widgets/botao_destaque.dart';
import '../../widgets/visual_acesso.dart';

/// Cadastro de paciente. Os campos seguem o UsuarioCadastroDTO da API
/// (nome, CPF, data de nascimento, telefone, e-mail e senha).
class CadastroTela extends StatefulWidget {
  const CadastroTela({super.key});

  static const int tamanhoMinimoSenha = 6;

  @override
  State<CadastroTela> createState() => _CadastroTelaState();
}

class _CadastroTelaState extends State<CadastroTela> {
  final _formKey = GlobalKey<FormState>();

  final nome = TextEditingController();
  final nascimento = TextEditingController();
  final cpf = TextEditingController();
  final email = TextEditingController();
  final telefone = TextEditingController();
  final senha = TextEditingController();
  final confirmarSenha = TextEditingController();

  final _mascaraData = mascaraData();
  final _mascaraCpf = mascaraCpf();
  final _mascaraTelefone = mascaraTelefone();

  bool mostrarSenha = false;
  bool _enviando = false;

  @override
  void dispose() {
    nome.dispose();
    nascimento.dispose();
    cpf.dispose();
    email.dispose();
    telefone.dispose();
    senha.dispose();
    confirmarSenha.dispose();
    super.dispose();
  }

  // BOTÃO CRIAR CONTA
  Future<void> cadastrar() async {
    if (_enviando || !_formKey.currentState!.validate()) return;

    setState(() => _enviando = true);
    try {
      await AuthService.instancia.cadastrar(
        DadosCadastro(
          nome: nome.text,
          cpf: cpf.text,
          dataNascimento: lerData(nascimento.text),
          telefone: telefone.text,
          email: email.text,
          senha: senha.text,
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      mostrarMensagem(context, e.mensagem);
      return;
    }
    if (!mounted) return;

    mostrarMensagem(context, 'Conta criada! Entre com seu CPF e sua senha.');
    Navigator.pushReplacementNamed(context, Rotas.login);
  }

  String? _validarSenha(String? valor) {
    if (valor == null || valor.isEmpty) return 'Crie uma senha.';
    if (valor.length < CadastroTela.tamanhoMinimoSenha) {
      return 'Use pelo menos ${CadastroTela.tamanhoMinimoSenha} caracteres.';
    }
    return null;
  }

  String? _validarConfirmacao(String? valor) {
    if (valor == null || valor.isEmpty) return 'Repita a senha.';
    return valor == senha.text ? null : 'As senhas não coincidem.';
  }

  Widget _secao(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 14),
      child: Text(
        titulo,
        style: TextStyle(fontSize: 15, color: context.cores.destaque, fontWeight: FontWeight.w700, letterSpacing: 0.2),
      ),
    );
  }

  Widget _campoSenha(
    TextEditingController controller,
    String label,
    FormFieldValidator<String> validator, {
    TextInputAction acao = TextInputAction.next,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: !mostrarSenha,
      textInputAction: acao,
      onFieldSubmitted: acao == TextInputAction.done ? (_) => cadastrar() : null,
      style: TextStyle(fontSize: 16, color: context.cores.texto),
      decoration: decoracaoCampoAcesso(
        context,
        label,
        Icons.lock_outline,
        sufixo: IconButton(
          tooltip: mostrarSenha ? 'Ocultar senhas' : 'Mostrar senhas',
          icon: Icon(
            mostrarSenha ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: context.cores.titulo,
          ),
          onPressed: () => setState(() => mostrarSenha = !mostrarSenha),
        ),
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    const espaco = SizedBox(height: 16);

    return LayoutAcesso(
      apresentacao: const ApresentacaoGaspo(
        titulo: 'Crie sua conta\nem um minuto.',
        subtitulo: 'Com a conta você agenda consultas e acompanha\nos avisos da sua unidade.',
        recursos: [
          (Icons.badge_outlined, 'Só o essencial', 'Nome, CPF, nascimento, e-mail e uma senha.'),
          (Icons.event_available_rounded, 'Pronto para agendar', 'Entre e marque sua primeira consulta.'),
          (Icons.notifications_active_outlined, 'Avisos da unidade', 'Comunicados e mudanças nas suas consultas.'),
        ],
      ),
      cartao: CartaoVidro(
        larguraMaxima: 480,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Surgir(
                ordem: 2,
                child: SeloAcesso(icone: Icons.person_add_alt_1_outlined, texto: 'Novo paciente'),
              ),
              const SizedBox(height: 18),
              const Surgir(
                ordem: 3,
                child: CabecalhoCartao(
                  titulo: 'Criar conta',
                  subtitulo: 'Com a conta você agenda consultas e acompanha os avisos da sua unidade.',
                ),
              ),
              const SizedBox(height: 24),

              _secao('Seus dados'),
              TextFormField(
                controller: nome,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                style: TextStyle(fontSize: 16, color: context.cores.texto),
                decoration: decoracaoCampoAcesso(context, 'Nome completo', Icons.person_outline),
                validator: (v) => validarObrigatorio(v, 'Informe seu nome.'),
              ),
              espaco,
              TextFormField(
                controller: nascimento,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [_mascaraData],
                style: TextStyle(fontSize: 16, color: context.cores.texto),
                decoration: decoracaoCampoAcesso(
                  context,
                  'Data de nascimento',
                  Icons.cake_outlined,
                  dica: 'dd/mm/aaaa',
                ),
                validator: validarDataNascimento,
              ),
              espaco,
              TextFormField(
                controller: cpf,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [_mascaraCpf],
                style: TextStyle(fontSize: 16, color: context.cores.texto),
                decoration: decoracaoCampoAcesso(context, 'CPF', Icons.badge_outlined, dica: '000.000.000-00'),
                validator: validarCpf,
              ),
              espaco,
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                style: TextStyle(fontSize: 16, color: context.cores.texto),
                decoration: decoracaoCampoAcesso(context, 'E-mail', Icons.mail_outline),
                validator: validarEmail,
              ),
              espaco,
              TextFormField(
                controller: telefone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [_mascaraTelefone],
                style: TextStyle(fontSize: 16, color: context.cores.texto),
                decoration: decoracaoCampoAcesso(
                  context,
                  'Telefone (opcional)',
                  Icons.phone_outlined,
                  dica: '(00) 00000-0000',
                ),
                validator: validarTelefone,
              ),
              const SizedBox(height: 24),

              _secao('Sua senha'),
              _campoSenha(senha, 'Senha', _validarSenha),
              Padding(
                padding: EdgeInsets.only(left: 12, top: 6),
                child: Text(
                  'Pelo menos ${CadastroTela.tamanhoMinimoSenha} caracteres.',
                  style: TextStyle(fontSize: 12, color: context.cores.textoSecundario),
                ),
              ),
              espaco,
              _campoSenha(confirmarSenha, 'Confirmar senha', _validarConfirmacao, acao: TextInputAction.done),
              const SizedBox(height: 28),

              // BOTÃO CRIAR CONTA
              BotaoDestaque(texto: 'Criar conta', onPressed: cadastrar, carregando: _enviando),
              const SizedBox(height: 16),

              // JÁ TEM CONTA
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Já possui uma conta?', style: TextStyle(fontSize: 14, color: context.cores.texto)),
                    TextButton(
                      onPressed: () => Navigator.pushReplacementNamed(context, Rotas.login),
                      child: Text(
                        'Entrar',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: context.cores.destaque),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
