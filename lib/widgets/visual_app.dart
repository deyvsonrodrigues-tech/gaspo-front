import 'package:flutter/material.dart';

import '../app/tema.dart';
import '../modelos/consulta.dart';
import '../modelos/profissional.dart';
import '../utils/formatadores.dart';

// Peças do novo visual (proposta de redesign) usadas por Início,
// Especialistas, Perfil do profissional e Agendamento.

/// Paleta do redesign: azul de ação mais legível, marinho da marca e cores
/// de status que sempre vêm acompanhadas de texto.
class CoresApp {
  CoresApp._();

  static const azul = Color(0xFF2D5BFF);
  static const azulEscuro = Color(0xFF1636B8);
  static const azulTexto = Color(0xFF1E46E6);
  static const azulClaro = Color(0xFFEEF2FF);
  static const azulBorda = Color(0xFFDCE4FF);
  static const marinho = Color(0xFF0B1B4D);
  static const cabecalho = Color(0xFF2B4C9E);
  static const ciano = Color(0xFF0E7490);
  static const cianoClaro = Color(0xFFE3F6FA);
  static const verde = Color(0xFF0F7B52);
  static const verdeClaro = Color(0xFFE7F6EE);
  static const laranja = Color(0xFFA64B00);
  static const laranjaClaro = Color(0xFFFFF3E0);
  static const cinza = Color(0xFF5B6478);

  /// Fundo de destaque suave (claro) que continua legível no modo escuro.
  static Color fundoSuave(BuildContext context, Color claro, Color cor) =>
      context.temaEscuro ? cor.withValues(alpha: 0.22) : claro;

  /// Texto colorido que continua legível no modo escuro.
  static Color textoCor(BuildContext context, Color cor) =>
      context.temaEscuro ? Color.lerp(cor, Colors.white, 0.55)! : cor;
}

/// Cor do ponto de disponibilidade do profissional.
Color corDoStatus(StatusProfissional status) => switch (status) {
      StatusProfissional.presente => const Color(0xFF16A34A),
      StatusProfissional.ocupado => const Color(0xFFF59E0B),
      StatusProfissional.ausente => const Color(0xFF8C94A8),
    };

/// Iniciais do nome, sem o "Dr." / "Dra.".
String iniciaisDe(String nome) => nome
    .replaceAll(RegExp(r'^(Dra?\.)\s*'), '')
    .split(' ')
    .where((parte) => parte.isNotEmpty)
    .take(2)
    .map((parte) => parte[0].toUpperCase())
    .join();

/// Selo pequeno (pílula) com ponto opcional: cor + palavra, nunca só cor.
class Selo extends StatelessWidget {
  final String texto;
  final Color cor;
  final Color fundo;
  final bool ponto;
  final Widget? icone;

  const Selo({
    super.key,
    required this.texto,
    required this.cor,
    required this.fundo,
    this.ponto = false,
    this.icone,
  });

  @override
  Widget build(BuildContext context) {
    final corTexto = CoresApp.textoCor(context, cor);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: context.temaEscuro ? cor.withValues(alpha: 0.22) : fundo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ponto) ...[
            Container(width: 6, height: 6, decoration: BoxDecoration(color: corTexto, shape: BoxShape.circle)),
            const SizedBox(width: 6),
          ],
          if (icone != null) ...[icone!, const SizedBox(width: 5)],
          Flexible(
            child: Text(
              texto,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: corTexto),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ícone dentro de um quadrado arredondado colorido.
class TileIcone extends StatelessWidget {
  final IconData icone;
  final Color cor;
  final Color fundo;
  final double tamanho;

  const TileIcone({
    super.key,
    required this.icone,
    required this.cor,
    required this.fundo,
    this.tamanho = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        color: CoresApp.fundoSuave(context, fundo, cor),
        borderRadius: BorderRadius.circular(tamanho * 0.3),
      ),
      child: Icon(icone, color: CoresApp.textoCor(context, cor), size: tamanho * 0.5),
    );
  }
}

/// Cartão branco com borda de 1 px e sombra mínima; com [onTap], é tocável.
class CartaoApp extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double raio;
  final Color? corBorda;
  final double larguraBorda;

  const CartaoApp({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.raio = 16,
    this.corBorda,
    this.larguraBorda = 1,
  });

  @override
  Widget build(BuildContext context) {
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(raio),
      side: BorderSide(color: corBorda ?? context.cores.borda, width: larguraBorda),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(raio),
        boxShadow: [
          BoxShadow(color: const Color(0xFF0F1730).withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 1)),
        ],
      ),
      child: Material(
        color: context.cores.superficie,
        shape: forma,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

/// Avatar com as iniciais e o ponto de disponibilidade no canto.
class AvatarIniciais extends StatelessWidget {
  final String nome;
  final StatusProfissional? status;
  final double tamanho;

  const AvatarIniciais({super.key, required this.nome, this.status, this.tamanho = 48});

  @override
  Widget build(BuildContext context) {
    final ponto = tamanho * 0.27;
    return SizedBox(
      width: tamanho,
      height: tamanho,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: tamanho,
            height: tamanho,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: CoresApp.fundoSuave(context, CoresApp.azulBorda, CoresApp.azul),
              shape: BoxShape.circle,
            ),
            child: Text(
              iniciaisDe(nome),
              style: TextStyle(
                fontSize: tamanho * 0.31,
                fontWeight: FontWeight.w700,
                color: CoresApp.textoCor(context, CoresApp.azulEscuro),
              ),
            ),
          ),
          if (status != null)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: ponto,
                height: ponto,
                decoration: BoxDecoration(
                  color: corDoStatus(status!),
                  shape: BoxShape.circle,
                  border: Border.all(color: context.cores.superficie, width: tamanho * 0.05),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Botão redondo de 44 px (voltar e afins).
class BotaoCircular extends StatelessWidget {
  final IconData icone;
  final String dica;
  final VoidCallback onPressed;

  const BotaoCircular({super.key, required this.icone, required this.dica, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: dica,
      child: Material(
        color: context.cores.superficie,
        shape: CircleBorder(side: BorderSide(color: context.cores.borda)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(width: 44, height: 44, child: Icon(icone, size: 22, color: context.cores.texto)),
        ),
      ),
    );
  }
}

/// Barra de topo compacta: voltar (quando há para onde) e título centralizado.
class BarraTopoApp extends StatelessWidget {
  final String titulo;

  const BarraTopoApp({super.key, required this.titulo});

  @override
  Widget build(BuildContext context) {
    final podeVoltar = Navigator.canPop(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: podeVoltar
                ? BotaoCircular(icone: Icons.chevron_left_rounded, dica: 'Voltar', onPressed: () => Navigator.maybePop(context))
                : null,
          ),
          Expanded(
            child: Text(
              titulo,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: context.cores.texto),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// Botão principal azul, de largura total, com indicador de carregamento.
class BotaoPrimarioApp extends StatelessWidget {
  final String texto;
  final VoidCallback? onPressed;
  final bool carregando;

  const BotaoPrimarioApp({super.key, required this.texto, required this.onPressed, this.carregando = false});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: CoresApp.azul.withValues(alpha: 0.28), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: ElevatedButton(
        onPressed: carregando ? null : onPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: CoresApp.azul,
          disabledBackgroundColor: CoresApp.azul.withValues(alpha: 0.7),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: carregando
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Text(texto),
      ),
    );
  }
}

/// Chip de filtro: selecionado fica escuro (estilo da proposta).
class ChipFiltro extends StatelessWidget {
  final String rotulo;
  final bool selecionado;
  final VoidCallback onTap;

  const ChipFiltro({super.key, required this.rotulo, required this.selecionado, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final escuro = context.temaEscuro;
    final fundoSelecionado = escuro ? Colors.white : const Color(0xFF0F1730);
    return Semantics(
      selected: selecionado,
      button: true,
      child: Material(
        color: selecionado ? fundoSelecionado : context.cores.superficie,
        shape: StadiumBorder(side: BorderSide(color: selecionado ? fundoSelecionado : context.cores.borda)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              rotulo,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: selecionado ? (escuro ? const Color(0xFF0F1730) : Colors.white) : context.cores.texto,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Selo de status da consulta (cor + ponto + palavra).
class SeloConsulta extends StatelessWidget {
  final StatusConsulta status;

  const SeloConsulta({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (texto, cor, fundo) = switch (status) {
      StatusConsulta.agendada => ('Agendada', CoresApp.azulTexto, CoresApp.azulClaro),
      StatusConsulta.confirmada => ('Confirmada', CoresApp.ciano, CoresApp.cianoClaro),
      StatusConsulta.finalizada => ('Realizada', CoresApp.verde, CoresApp.verdeClaro),
      StatusConsulta.cancelada => ('Cancelada', const Color(0xFFC4321F), const Color(0xFFFDECEA)),
    };
    return Selo(texto: texto, cor: cor, fundo: fundo, ponto: true);
  }
}

/// Bloco com o mês e o dia (ex.: NOV / 27).
class BlocoData extends StatelessWidget {
  final DateTime data;
  final bool apagado;

  const BlocoData({super.key, required this.data, this.apagado = false});

  @override
  Widget build(BuildContext context) {
    final cor = apagado ? context.cores.textoSecundario : CoresApp.textoCor(context, CoresApp.azulEscuro);
    return Container(
      width: 52,
      height: 56,
      decoration: BoxDecoration(
        color: apagado
            ? context.cores.superficieAlternativa
            : CoresApp.fundoSuave(context, CoresApp.azulClaro, CoresApp.azul),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(mesAbreviado(data), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: cor)),
          Text(
            data.day.toString().padLeft(2, '0'),
            style: TextStyle(fontSize: 20, height: 1.1, fontWeight: FontWeight.w700, color: cor),
          ),
        ],
      ),
    );
  }
}

/// Título de seção em caixa alta, discreto.
class TituloSecao extends StatelessWidget {
  final String texto;

  const TituloSecao(this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      texto.toUpperCase(),
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.4, color: context.cores.textoSecundario),
    );
  }
}
