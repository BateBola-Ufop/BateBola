import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/animacao_modal.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../quadras/domain/quadra.dart';
import '../../data/agendamento_repositorio.dart';
import '../../domain/agendamento_erro.dart';
import '../../domain/convite.dart';

/// Nome do convidado: de 2 a 120 caracteres (igual ao banco).
String? validarNomeConvidado(String? valor) {
  final nome = valor?.trim() ?? '';
  if (nome.length < 2) return 'Informe seu nome completo';
  if (nome.length > 120) return 'O nome pode ter no máximo 120 caracteres';
  return null;
}

/// DDDs em uso no Brasil.
const _ddds = {
  11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 24, 27, 28, //
  31, 32, 33, 34, 35, 37, 38, 41, 42, 43, 44, 45, 46, 47, 48, 49, //
  51, 53, 54, 55, 61, 62, 63, 64, 65, 66, 67, 68, 69, 71, 73, 74, 75, 77, //
  79, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92, 93, 94, 95, 96, 97, 98, 99,
};

/// Telefone com 10 ou 11 dígitos e um DDD que existe.
String? validarTelefoneConvidado(String? valor) {
  final basico = Validators.phone(valor);
  if (basico != null) return basico;
  final ddd = int.parse(Validators.onlyDigits(valor!).substring(0, 2));
  return _ddds.contains(ddd) ? null : 'DDD inválido. Confira o número';
}

/// Etapas do convite (Figma, seção Convidado).
enum EtapaConvite {
  /// G01: os dados do jogo e a decisão.
  convite,

  /// G02: nome e telefone para entrar no jogo.
  formulario,

  /// G03: o servidor confirmou a presença.
  confirmado,

  /// G04: a pessoa preferiu não ir (só navegação; a vaga continua livre).
  ignorado,
}

/// Link do convite (`/convite/<codigo>`), sem login. G01 mostra o jogo e
/// quem já confirmou; "Aceitar convite" abre o formulário (G02), que confirma
/// a presença (G03); "Ignorar convite" leva à G04. O endereço não muda entre
/// as etapas, então os links já compartilhados continuam valendo.
class ConvitePage extends StatefulWidget {
  const ConvitePage({
    super.key,
    required this.codigo,
    this.onEntrar,
    this.onEntrarProprietario,
  });

  final String codigo;

  /// "Entrar" da G03: o acesso de jogador do site.
  final VoidCallback? onEntrar;

  /// "Entrar como proprietário" da G03: o acesso de proprietário do site.
  final VoidCallback? onEntrarProprietario;

  /// Largura a partir da qual o cartão e as ações ficam lado a lado.
  static const larguraDuasColunas = 840.0;

  @override
  State<ConvitePage> createState() => _ConvitePageState();
}

class _ConvitePageState extends State<ConvitePage> {
  AgendamentoRepositorio get _repositorio => AgendamentoRepositorio.atual;

  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();

  late Future<Convite?> _convite = _carregar();

  /// Último convite recebido: ao atualizar a lista, a página não volta para
  /// o "Abrindo o convite...".
  Convite? _atual;

  /// Foto e endereço da quadra, se os dados públicos permitirem achá-la.
  Quadra? _quadra;

  EtapaConvite _etapa = EtapaConvite.convite;
  bool _enviando = false;
  String? _erro;

  /// Posição de quem acabou de confirmar na lista de convidados, quando dá
  /// para saber com segurança (ver [_confirmar]).
  int? _minhaLinha;

  Future<Convite?> _carregar() async {
    final convite = await _repositorio.verConvite(widget.codigo);
    _atual = convite;
    if (convite != null && _quadra == null) _buscarQuadra(convite);
    return convite;
  }

  /// O convite traz só o nome da quadra e o do espaço. Se exatamente uma
  /// quadra ativa tiver esses dois nomes, usa a foto e o endereço dela.
  Future<void> _buscarQuadra(Convite convite) async {
    try {
      final quadras = await _repositorio.buscarQuadrasAtivas();
      final iguais = [
        for (final q in quadras)
          if (q.nome == convite.quadraNome &&
              q.nomeEspaco == convite.nomeEspaco)
            q,
      ];
      if (iguais.length == 1 && mounted) {
        setState(() => _quadra = iguais.first);
      }
    } catch (_) {
      // Sem foto e sem endereço: o resto do convite continua.
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  void _irPara(EtapaConvite etapa) => setState(() {
    _etapa = etapa;
    _erro = null;
  });

  /// Espera entre as leituras da lista depois de confirmar.
  static const atrasoReleitura = Duration(milliseconds: 700);

  // Nenhuma variável local é alterada dentro de try/catch e depois lida num
  // closure (setState): no build web de produção (dart2js), esse padrão
  // gerava "ReferenceError: t3 is not defined" logo depois de o banco gravar
  // a presença, e a tela mostrava o erro de conexão.
  Future<void> _confirmar(Convite antes) async {
    if (_enviando) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });

    final meuNome = primeiroNome(_nome.text);
    final erro = await _enviar(antes, meuNome);
    if (!mounted) return;
    if (erro != null) {
      // Os campos continuam preenchidos para tentar de novo.
      _mostrarErro(erro);
      return;
    }

    // A presença já está gravada: a tela SEMPRE avança para o estado
    // confirmado, mesmo que algo falhe ao montar a lista nova.
    final resultado = await _resultado(antes, meuNome);
    if (!mounted) return;
    _mostrarConfirmado(resultado.convite, resultado.minhaLinha);
    try {
      await mostrarPresencaConfirmada(context);
    } catch (e, pilha) {
      _registrar('modal de presença confirmada', e, pilha);
    }
  }

  void _mostrarErro(String mensagem) => setState(() {
    _enviando = false;
    _erro = mensagem;
  });

  void _mostrarConfirmado(Convite convite, int? minhaLinha) => setState(() {
    _enviando = false;
    _erro = null;
    _etapa = EtapaConvite.confirmado;
    _minhaLinha = minhaLinha;
    _atual = convite;
    _convite = Future.value(convite);
  });

  /// Grava a presença. Devolve a mensagem de erro, ou `null` se deu certo.
  Future<String?> _enviar(Convite antes, String meuNome) async {
    try {
      await _repositorio.entrarNoConvite(
        codigo: widget.codigo,
        nome: _nome.text,
        telefone: _telefone.text,
      );
      return null;
    } on AgendamentoException catch (e) {
      // "Telefone já confirmado" logo depois de enviar: o pedido anterior
      // pode ter sido gravado sem a tela avançar. Se a lista já traz o nome
      // de quem confirmou, é sucesso.
      if (e.codigo == CodigoErroAgendamento.jaConfirmado) {
        final agora = await _lerConvite();
        if (agora != null &&
            agora.convidados.length > antes.convidados.length &&
            agora.convidados.contains(meuNome)) {
          return null;
        }
      }
      return e.mensagem;
    } catch (e, pilha) {
      _registrar('entrar_no_convite', e, pilha);
      return 'Não foi possível confirmar agora. Confira sua conexão e tente '
          'de novo.';
    }
  }

  /// Lista nova e a linha de "Você" nela, depois de confirmar.
  Future<({Convite convite, int? minhaLinha})> _resultado(
    Convite antes,
    String meuNome,
  ) async {
    try {
      final convite = await _listaDepoisDeConfirmar(antes, meuNome);
      return (convite: convite, minhaLinha: _linhaDe(convite, antes, meuNome));
    } catch (e, pilha) {
      _registrar('lista depois de confirmar', e, pilha);
      final convite = _comMeuNome(antes, meuNome);
      return (convite: convite, minhaLinha: _linhaDe(convite, antes, meuNome));
    }
  }

  /// Lê o convite de novo; `null` se a leitura falhar.
  Future<Convite?> _lerConvite() async {
    try {
      return await _repositorio.verConvite(widget.codigo);
    } catch (e, pilha) {
      _registrar('ver_convite', e, pilha);
      return null;
    }
  }

  /// A leitura logo depois da confirmação pode vir sem o nome novo: tenta
  /// três vezes e, se o servidor ainda não o devolver, acrescenta o nome à
  /// lista anterior (a confirmação já foi gravada).
  Future<Convite> _listaDepoisDeConfirmar(Convite antes, String meuNome) async {
    for (var tentativa = 0; tentativa < 3; tentativa++) {
      if (tentativa > 0) await Future<void>.delayed(atrasoReleitura);
      final depois = await _lerConvite();
      if (!mounted) return _comMeuNome(antes, meuNome);
      if (depois != null &&
          depois.convidados.length > antes.convidados.length) {
        return depois;
      }
    }
    return _comMeuNome(antes, meuNome);
  }

  /// [antes] com o nome de quem confirmou no fim da lista.
  static Convite _comMeuNome(Convite antes, String meuNome) => Convite(
    codigo: antes.codigo,
    quadraNome: antes.quadraNome,
    nomeEspaco: antes.nomeEspaco,
    data: antes.data,
    hora: antes.hora,
    responsavel: antes.responsavel,
    convidados: [...antes.convidados, meuNome],
    vagas: antes.vagas > 0 ? antes.vagas - 1 : 0,
    encerrado: antes.encerrado,
  );

  /// A API só traz primeiros nomes, que podem se repetir: a linha só vira
  /// "Você" se a lista nova for exatamente a antiga mais o nome de quem
  /// confirmou.
  static int? _linhaDe(Convite atualizado, Convite antes, String meuNome) {
    final lista = atualizado.convidados;
    final ok =
        lista.length == antes.convidados.length + 1 &&
        lista.last == meuNome &&
        _mesmaLista(lista.sublist(0, lista.length - 1), antes.convidados);
    return ok ? lista.length - 1 : null;
  }

  /// Deixa no console do navegador o erro que, na versão publicada, sumiria
  /// em silêncio.
  static void _registrar(String onde, Object erro, StackTrace pilha) {
    debugPrint('[convite] falha em $onde: $erro');
    debugPrintStack(stackTrace: pilha);
  }

  static bool _mesmaLista(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Convite?>(
      future: _convite,
      builder: (context, snapshot) {
        final pronto = snapshot.connectionState == ConnectionState.done;
        if (!pronto && _atual == null) {
          return const LoadingView(message: 'Abrindo o convite...');
        }
        if (pronto && snapshot.hasError) {
          return ErrorView(
            message:
                'Não foi possível abrir o convite. Confira sua conexão e '
                'tente de novo.',
            onRetry: () => setState(() => _convite = _carregar()),
          );
        }
        final convite = pronto ? snapshot.data : _atual;
        if (convite == null) {
          return EmptyView(
            key: const Key('convite-invalido'),
            message: 'Convite não encontrado. Confira o link.',
            icon: Icons.link_off,
            action: AppSecondaryButton(
              label: 'Ver quadras',
              onPressed: () => context.go(AppRoutes.quadras),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) => _pagina(
            context,
            convite,
            duasColunas: constraints.maxWidth >= ConvitePage.larguraDuasColunas,
          ),
        );
      },
    );
  }

  Widget _pagina(
    BuildContext context,
    Convite convite, {
    required bool duasColunas,
  }) {
    final cabecalho = _cabecalho(context, convite);
    final acoes = _acoes(context, convite);
    const espaco = SizedBox(height: AppSpacing.lg);

    final Widget conteudo;
    if (duasColunas) {
      conteudo = Row(
        children: [
          Expanded(
            flex: 11,
            child: _CartaoJogo(
              convite: convite,
              quadra: _quadra,
              mostrarLista: _etapa != EtapaConvite.ignorado,
              minhaLinha: _minhaLinha,
            ),
          ),
          const SizedBox(width: AppSpacing.xxl),
          Expanded(
            flex: 9,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [cabecalho, espaco, acoes],
            ),
          ),
        ],
      );
    } else {
      // Celular (Figma): os dados do jogo antes da decisão na G01; o
      // formulário (G02) e as ações (G04) antes do resumo.
      final cartao = _CartaoJogo(
        convite: convite,
        quadra: _quadra,
        mostrarLista: _etapa == EtapaConvite.confirmado,
        minhaLinha: _minhaLinha,
      );
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: switch (_etapa) {
          EtapaConvite.convite => [
            cabecalho,
            espaco,
            cartao,
            espaco,
            acoes,
            espaco,
            _ListaConfirmados(convite: convite, minhaLinha: null),
          ],
          EtapaConvite.confirmado => [cabecalho, espaco, cartao, espaco, acoes],
          EtapaConvite.formulario || EtapaConvite.ignorado => [
            cabecalho,
            espaco,
            acoes,
            const SizedBox(height: AppSpacing.xl),
            cartao,
          ],
        },
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: duasColunas ? AppSpacing.xl : AppSpacing.md,
        vertical: duasColunas ? AppSpacing.xl : AppSpacing.lg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: conteudo,
        ),
      ),
    );
  }

  // ---- títulos e ações (à direita no desktop) -----------------------------

  Widget _cabecalho(BuildContext context, Convite convite) {
    final text = Theme.of(context).textTheme;
    final estilo = text.headlineMedium?.copyWith(
      fontSize: 32,
      height: 1.3,
      fontWeight: FontWeight.w400,
    );

    Widget titulo(String antes, String destaque, Key key) => Text.rich(
      key: key,
      TextSpan(
        text: antes,
        children: [
          TextSpan(
            text: destaque,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      style: estilo,
    );

    Widget subtitulo(String texto) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        texto,
        style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: switch (_etapa) {
        EtapaConvite.convite => [
          titulo(
            'Você quer jogar tênis com ',
            '${convite.responsavel}?',
            const Key('titulo-convite'),
          ),
          subtitulo(
            'Confira os dados do jogo e aceite ou recuse este convite.',
          ),
        ],
        EtapaConvite.formulario => [
          titulo(
            'Confirme ',
            'sua participação',
            const Key('titulo-formulario'),
          ),
          subtitulo('Preencha seus dados para entrar na lista de jogadores.'),
        ],
        EtapaConvite.confirmado => [
          // Figma: check verde sobre um círculo verde-claro.
          Container(
            key: const Key('icone-presenca-confirmada'),
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.successLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: AppColors.success,
              size: 24,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          titulo('Presença ', 'confirmada!', const Key('presenca-confirmada')),
          subtitulo(
            _minhaLinha == null
                ? 'Sua presença está confirmada e seu nome já está na '
                      'lista de convidados.'
                : 'Seu nome já está na lista de convidados.',
          ),
        ],
        EtapaConvite.ignorado => [
          titulo('Convite ', 'ignorado', const Key('convite-ignorado')),
          subtitulo('Sua presença não foi confirmada.'),
        ],
      },
    );
  }

  Widget _acoes(BuildContext context, Convite convite) {
    Widget acessarSite() => FilledButton(
      key: const Key('acessar-site'),
      onPressed: () => context.go(AppRoutes.quadras),
      child: const Text('Acessar o site'),
    );

    switch (_etapa) {
      case EtapaConvite.convite:
        final aviso = convite.encerrado
            ? ('convite-encerrado', 'Este jogo já começou ou já passou.')
            : convite.lotado
            ? ('convite-lotado', 'O jogo já está completo.')
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (aviso case (final chave, final texto)) ...[
              Text(
                texto,
                key: Key(chave),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              acessarSite(),
            ] else ...[
              FilledButton(
                key: const Key('aceitar-convite'),
                onPressed: () => _irPara(EtapaConvite.formulario),
                child: const Text('Aceitar convite'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                key: const Key('ignorar-convite'),
                onPressed: () => _irPara(EtapaConvite.ignorado),
                child: const Text('Ignorar convite'),
              ),
            ],
          ],
        );
      case EtapaConvite.formulario:
        return _formulario(context, convite);
      case EtapaConvite.confirmado:
        return _chamadasFinais(context, acessarSite());
      case EtapaConvite.ignorado:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            acessarSite(),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              key: const Key('voltar-convite'),
              onPressed: () => _irPara(EtapaConvite.convite),
              child: const Text('Voltar ao convite'),
            ),
          ],
        );
    }
  }

  Widget _formulario(BuildContext context, Convite convite) {
    final text = Theme.of(context).textTheme;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            key: const Key('convite-nome'),
            label: 'Nome completo',
            hint: 'Digite seu nome',
            controller: _nome,
            validator: validarNomeConvidado,
          ),
          const SizedBox(height: AppSpacing.md),
          AppPhoneField(
            key: const Key('convite-telefone'),
            label: 'Telefone',
            controller: _telefone,
            validator: validarTelefoneConvidado,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _confirmar(convite),
          ),
          if (_erro != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _erro!,
              key: const Key('erro-convite'),
              style: text.bodyMedium?.copyWith(color: AppColors.required),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const Key('confirmar-presenca'),
            onPressed: _enviando ? null : () => _confirmar(convite),
            child: Text(_enviando ? 'Confirmando...' : 'Se juntar ao jogo'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            key: const Key('voltar-convite'),
            onPressed: _enviando ? null : () => _irPara(EtapaConvite.convite),
            child: const Text('Voltar ao convite'),
          ),
        ],
      ),
    );
  }

  /// G03: "Continue no BateBola" e, separado, "Você tem uma quadra de
  /// tênis?".
  Widget _chamadasFinais(BuildContext context, Widget acessarSite) {
    final text = Theme.of(context).textTheme;
    final secundario = text.bodySmall?.copyWith(color: AppColors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Continue no BateBola', style: text.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Entre ou crie uma conta para organizar seus próprios jogos.',
          style: secundario,
        ),
        const SizedBox(height: AppSpacing.md),
        acessarSite,
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          key: const Key('entrar-jogador-convite'),
          onPressed: widget.onEntrar,
          child: const Text('Entrar'),
        ),
        const SizedBox(height: AppSpacing.xxl),
        Text.rich(
          const TextSpan(
            text: 'Você tem uma ',
            children: [
              TextSpan(
                text: 'quadra de tênis?',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w400),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Anuncie sua quadra e receba reservas de quem quer jogar.',
          textAlign: TextAlign.center,
          style: secundario,
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton(
          key: const Key('entrar-proprietario-convite'),
          onPressed: widget.onEntrarProprietario,
          child: const Text('Entrar como proprietário'),
        ),
      ],
    );
  }
}

// ---- cartão do jogo (à esquerda no desktop) --------------------------------

class _CartaoJogo extends StatelessWidget {
  const _CartaoJogo({
    required this.convite,
    required this.quadra,
    required this.mostrarLista,
    required this.minhaLinha,
  });

  final Convite convite;
  final Quadra? quadra;
  final bool mostrarLista;
  final int? minhaLinha;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quadra = this.quadra;
    final nome = convite.nomeEspaco.isEmpty
        ? convite.quadraNome
        : '${convite.quadraNome} · ${convite.nomeEspaco}';
    final endereco = quadra == null
        ? ''
        : [
            if (quadra.bairro.trim().isNotEmpty) quadra.bairro.trim(),
            if (quadra.localidade.isNotEmpty) quadra.localidade,
          ].join(', ');
    final foto = quadra?.fotoUrl;

    return Container(
      key: const Key('cartao-jogo'),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (foto != null && foto.isNotEmpty)
            ClipRRect(
              key: const Key('foto-convite'),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: AspectRatio(
                aspectRatio: 16 / 7,
                child: FotoDaQuadra(url: foto),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(nome, style: text.titleMedium),
                if (endereco.isNotEmpty)
                  Text(
                    endereco,
                    key: const Key('endereco-convite'),
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                _Blocos(convite: convite),
                if (mostrarLista) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _ListaConfirmados(convite: convite, minhaLinha: minhaLinha),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Responsável pela reserva" e "Data e horário" em blocos azul-claro: lado
/// a lado quando cabem, um embaixo do outro no celular.
class _Blocos extends StatelessWidget {
  const _Blocos({required this.convite});

  final Convite convite;

  @override
  Widget build(BuildContext context) {
    final responsavel = _Bloco(
      titulo: 'Responsável pela reserva',
      texto: convite.responsavel,
    );
    final data = _Bloco(
      titulo: 'Data e horário',
      texto:
          '${Datas.diaPorExtenso(convite.data)} · '
          '${Datas.faixaHoras(convite.hora)}',
    );
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= 420
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: responsavel),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: data),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                responsavel,
                const SizedBox(height: AppSpacing.sm),
                data,
              ],
            ),
    );
  }
}

class _Bloco extends StatelessWidget {
  const _Bloco({required this.titulo, required this.texto});

  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.smd),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: text.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(texto, style: text.bodySmall),
        ],
      ),
    );
  }
}

/// "Convidados que já confirmaram presença": quem reservou, os primeiros
/// nomes que o servidor devolve e, se identificada, a linha "Você".
class _ListaConfirmados extends StatelessWidget {
  const _ListaConfirmados({required this.convite, required this.minhaLinha});

  final Convite convite;
  final int? minhaLinha;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secundario = text.bodySmall?.copyWith(color: AppColors.textSecondary);
    final vagas = convite.vagas <= 0
        ? 'O jogo está completo.'
        : convite.vagas == 1
        ? 'Resta 1 lugar.'
        : 'Restam ${convite.vagas} lugares.';

    Widget linha(String nome, String? detalhe, {Key? key}) => Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          _Inicial(nome: nome),
          const SizedBox(width: AppSpacing.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome, style: text.bodyMedium),
                if (detalhe != null) Text(detalhe, style: secundario),
              ],
            ),
          ),
        ],
      ),
    );

    return Column(
      key: const Key('lista-confirmados'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Convidados que já confirmaram presença', style: text.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(vagas, key: const Key('vagas-convite'), style: secundario),
        const SizedBox(height: AppSpacing.sm),
        linha(convite.responsavel, 'Quem reservou'),
        // Figma: uma linha fina separa os jogadores.
        for (final (i, nome) in convite.convidados.indexed) ...[
          const Divider(height: 1),
          linha(
            nome,
            i == minhaLinha ? 'Você' : null,
            key: i == minhaLinha ? const Key('linha-voce') : null,
          ),
        ],
      ],
    );
  }
}

class _Inicial extends StatelessWidget {
  const _Inicial({required this.nome});

  final String nome;

  @override
  Widget build(BuildContext context) {
    final texto = nome.trim();
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 16,
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.onPrimary,
        child: Text(
          texto.isEmpty ? '?' : texto.characters.first.toUpperCase(),
          style: const TextStyle(fontSize: 14),
        ),
      ),
    );
  }
}

/// Modal de retorno ao confirmar presença: ícone de sucesso, "Presença
/// confirmada!" e o botão para ver a lista atualizada.
Future<void> mostrarPresencaConfirmada(BuildContext context) {
  return mostrarModalAnimado<void>(
    context,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      return Dialog(
        key: const Key('modal-presenca-confirmada'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.successLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.success,
                    size: 36,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text.rich(
                  TextSpan(
                    text: 'Presença ',
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w400,
                    ),
                    children: const [
                      TextSpan(
                        text: 'confirmada!',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Seu nome já está na lista de convidados.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('fechar-presenca-confirmada'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Ver lista de jogadores'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
