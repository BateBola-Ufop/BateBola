import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Variações do toast no Figma ("Snackbar": Danger, Success, Warning, Info).
enum TipoToast {
  erro(
    icone: Icons.cancel,
    corIcone: Color(0xFFD32F2F),
    halo: Color(0xFFD32F2F),
    brilho: Color(0xFFF44336),
    brilhoFim: Color(0xFFE31A1A),
  ),
  sucesso(
    icone: Icons.check_circle,
    corIcone: Color(0xFF388E3C),
    halo: Color(0xFF1B5E20),
    brilho: Color(0xFF4CAF50),
    brilhoFim: Color(0xFF1B5E20),
  ),
  aviso(
    icone: Icons.error,
    corIcone: Color(0xFFFFA000),
    halo: Color(0xFFFF6F00),
    brilho: Color(0xFFFF6F00),
    brilhoFim: Color(0xFFFF6F00),
  ),
  info(
    icone: Icons.info,
    corIcone: Color(0xFF005CE6),
    halo: Color(0xFF0086FF),
    brilho: Color(0xFF0086FF),
    brilhoFim: Color(0xFF164194),
  );

  const TipoToast({
    required this.icone,
    required this.corIcone,
    required this.halo,
    required this.brilho,
    required this.brilhoFim,
  });

  final IconData icone;
  final Color corIcone;

  /// Círculo claro atrás do ícone.
  final Color halo;

  /// Brilho colorido que sai do ícone e some em direção à direita.
  final Color brilho;
  final Color brilhoFim;
}

/// Quanto tempo o toast fica na tela, se a pessoa não fechar antes.
const duracaoToast = Duration(seconds: 5);

/// Duração do esmaecer, ao aparecer e ao sumir.
const _duracaoFade = Duration(milliseconds: 220);

/// Largura do toast no desktop (Figma: 424 px). Em telas estreitas usa a
/// largura disponível e põe o botão de ação embaixo do texto (versão Mobile).
const _larguraToast = 424.0;
const _larguraEstreita = 480.0;

/// Altura do cabeçalho do app: o toast aparece logo abaixo dele, à direita.
const _alturaTopo = 72.0;

OverlayEntry? _entradaAtual;
GlobalKey<_ToastAnimadoState>? _toastAtual;

/// Mostra o toast do Figma no canto de cima, à direita, embaixo do
/// cabeçalho. Aparece e some esmaecendo; some sozinho depois de [duracao] ou
/// ao tocar no X. Um toast novo substitui o que estiver na tela.
void mostrarToast(
  BuildContext context, {
  Key? key,
  required String titulo,
  String? mensagem,
  TipoToast tipo = TipoToast.sucesso,
  String? rotuloAcao,
  VoidCallback? onAcao,
  Duration duracao = duracaoToast,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  // Só um toast por vez.
  _entradaAtual?.remove();
  _entradaAtual = null;

  final chave = GlobalKey<_ToastAnimadoState>();
  late final OverlayEntry entrada;
  entrada = OverlayEntry(
    builder: (contexto) => _ToastAnimado(
      key: chave,
      duracao: duracao,
      aoSumir: () {
        if (_entradaAtual == entrada) {
          _entradaAtual = null;
          _toastAtual = null;
        }
        if (entrada.mounted) entrada.remove();
      },
      child: AppToast(
        key: key,
        titulo: titulo,
        mensagem: mensagem,
        tipo: tipo,
        rotuloAcao: rotuloAcao,
        onAcao: onAcao == null
            ? null
            : () {
                chave.currentState?.fechar();
                onAcao();
              },
        onFechar: () => chave.currentState?.fechar(),
      ),
    ),
  );
  _entradaAtual = entrada;
  _toastAtual = chave;
  overlay.insert(entrada);
}

/// Fecha o toast que estiver na tela (por exemplo, ao sair da página).
void fecharToast() => _toastAtual?.currentState?.fechar();

/// Posiciona o toast, cuida do esmaecer e do tempo na tela.
class _ToastAnimado extends StatefulWidget {
  const _ToastAnimado({
    super.key,
    required this.duracao,
    required this.aoSumir,
    required this.child,
  });

  final Duration duracao;
  final VoidCallback aoSumir;
  final Widget child;

  @override
  State<_ToastAnimado> createState() => _ToastAnimadoState();
}

class _ToastAnimadoState extends State<_ToastAnimado>
    with SingleTickerProviderStateMixin {
  late final _animacao = AnimationController(
    vsync: this,
    duration: _duracaoFade,
  );
  Timer? _tempo;

  @override
  void initState() {
    super.initState();
    _animacao.forward();
    _tempo = Timer(widget.duracao, fechar);
  }

  Future<void> fechar() async {
    _tempo?.cancel();
    if (!mounted || _animacao.status == AnimationStatus.reverse) return;
    await _animacao.reverse();
    widget.aoSumir();
  }

  @override
  void dispose() {
    _tempo?.cancel();
    _animacao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tela = MediaQuery.sizeOf(context);
    final estreita = tela.width < _larguraEstreita;
    final margem = estreita ? AppSpacing.md : AppSpacing.lg;
    final topo =
        MediaQuery.paddingOf(context).top + _alturaTopo + AppSpacing.md;

    return Positioned(
      top: topo,
      right: margem,
      left: estreita ? margem : null,
      child: SafeArea(
        top: false,
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: _animacao,
            curve: Curves.easeOut,
            reverseCurve: Curves.easeIn,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: estreita ? double.infinity : _larguraToast,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Cartão do toast do Figma: ícone com halo, título em negrito, mensagem,
/// botão de texto opcional e o X. Em larguras pequenas, o botão de texto vai
/// para baixo da mensagem.
class AppToast extends StatelessWidget {
  const AppToast({
    super.key,
    required this.titulo,
    this.mensagem,
    this.tipo = TipoToast.sucesso,
    this.rotuloAcao,
    this.onAcao,
    this.onFechar,
  });

  final String titulo;
  final String? mensagem;
  final TipoToast tipo;
  final String? rotuloAcao;
  final VoidCallback? onAcao;
  final VoidCallback? onFechar;

  static const _corTitulo = Color(0xFF1A1A1A);
  static const _corTexto = Color(0xFF212121);
  static const _corBotoes = Color(0xFF616161);

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final mensagem = this.mensagem;
    final rotuloAcao = this.rotuloAcao;

    final acao = rotuloAcao == null
        ? null
        : TextButton(
            key: const Key('toast-acao'),
            onPressed: onAcao,
            style: TextButton.styleFrom(
              foregroundColor: _corBotoes,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 24),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: estilos.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(rotuloAcao),
          );

    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(
          builder: (context, limites) {
            final empilhado = limites.maxWidth < 360;
            final textos = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: estilos.bodyMedium?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _corTitulo,
                  ),
                ),
                if (mensagem != null && mensagem.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    mensagem,
                    style: estilos.bodySmall?.copyWith(
                      fontSize: 12,
                      color: _corTexto,
                    ),
                  ),
                ],
                if (empilhado && acao != null) ...[
                  const SizedBox(height: AppSpacing.smd),
                  acao,
                ],
              ],
            );

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                // Contorno largo e suave do Figma (#212121 a 5%).
                border: Border.all(
                  color: _corTexto.withValues(alpha: 0.05),
                  width: 4,
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: DecoratedBox(
                  // Brilho colorido saindo do ícone (gradiente radial do
                  // Figma, com 30% de opacidade).
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.85, -0.2),
                      radius: 1.6,
                      colors: [
                        tipo.brilho.withValues(alpha: 0.18),
                        tipo.brilhoFim.withValues(alpha: 0.015),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    child: Row(
                      crossAxisAlignment: empilhado
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: tipo.halo.withValues(alpha: 0.10),
                          ),
                          child: Icon(
                            tipo.icone,
                            key: ValueKey('toast-${tipo.name}'),
                            size: 20,
                            color: tipo.corIcone,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: textos),
                        if (!empilhado && acao != null) ...[
                          const SizedBox(width: AppSpacing.md),
                          acao,
                        ],
                        const SizedBox(width: AppSpacing.sm),
                        IconButton(
                          key: const Key('fechar-toast'),
                          tooltip: 'Fechar',
                          onPressed: onFechar,
                          icon: const Icon(Icons.close, size: 20),
                          color: _corBotoes,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 32,
                            height: 32,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
