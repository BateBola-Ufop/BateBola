import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/arquivo/escolher_imagem.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/quadras_repositorio.dart';
import '../../domain/quadra.dart';
import '../widgets/editor_janelas.dart';

/// Formulário de quadra: cadastra uma quadra nova ou edita uma existente,
/// incluindo os horários de funcionamento por dia da semana (T21, T23).
class FormularioQuadraPage extends StatefulWidget {
  const FormularioQuadraPage({super.key, this.quadraId});

  /// `null` para cadastrar uma quadra nova.
  final String? quadraId;

  /// Abre o seletor de imagem do aparelho. Os testes podem trocar.
  @visibleForTesting
  static Future<ImagemEscolhida?> Function() escolherFoto = escolherImagem;

  @override
  State<FormularioQuadraPage> createState() => _FormularioQuadraPageState();
}

class _FormularioQuadraPageState extends State<FormularioQuadraPage> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _descricao = TextEditingController();

  final List<(int, int)?> _janelas = List<(int, int)?>.filled(7, null);
  String? _erroJanelas;

  /// Erro do banco no nome (nome repetido), mostrado no próprio campo.
  String? _erroNome;
  String? _erroSalvar;
  bool _salvando = false;

  /// Foto já gravada na quadra em edição.
  String? _fotoAtual;

  /// Foto escolhida agora, ainda não enviada.
  FotoQuadra? _fotoNova;

  /// A pessoa tirou a foto atual (volta à foto padrão ao salvar).
  bool _removerFoto = false;
  String? _erroFoto;

  bool get _temFoto =>
      _fotoNova != null || (_fotoAtual != null && !_removerFoto);

  /// Quadra em edição; `null` ao cadastrar uma nova.
  late final Future<Quadra?> _abertura;

  bool get _editando => widget.quadraId != null;

  @override
  void initState() {
    super.initState();
    _abertura = _abrir();
  }

  Future<Quadra?> _abrir() async {
    final quadraId = widget.quadraId;
    if (quadraId == null) return null;

    final quadra = await QuadrasRepositorio.atual.buscar(quadraId);
    if (quadra == null) return null;

    _nome.text = quadra.nome;
    _descricao.text = quadra.descricao;
    _fotoAtual = quadra.fotoUrl;
    for (final janela in quadra.janelas) {
      _janelas[janela.diaSemana] = (janela.horaInicio, janela.horaFim);
    }
    return quadra;
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    super.dispose();
  }

  Future<void> _escolherFoto() async {
    final imagem = await FormularioQuadraPage.escolherFoto();
    if (imagem == null || !mounted) return;
    final erro = FotoQuadra.validar(
      tipo: imagem.tipo,
      tamanho: imagem.bytes.length,
    );
    setState(() {
      _erroFoto = erro;
      if (erro == null) {
        _fotoNova = FotoQuadra(bytes: imagem.bytes, tipo: imagem.tipo);
        _removerFoto = false;
      }
    });
  }

  void _tirarFoto() => setState(() {
    _fotoNova = null;
    _removerFoto = true;
    _erroFoto = null;
  });

  Future<void> _salvar() async {
    _erroNome = null;
    if (!_formKey.currentState!.validate()) return;

    for (final faixa in _janelas) {
      if (faixa != null && faixa.$2 <= faixa.$1) {
        setState(() {
          _erroJanelas =
              'O horário de fim deve ser depois do horário de início.';
        });
        return;
      }
    }

    final janelas = [
      for (var dia = 0; dia < 7; dia++)
        if (_janelas[dia] != null)
          JanelaFuncionamento(
            diaSemana: dia,
            horaInicio: _janelas[dia]!.$1,
            horaFim: _janelas[dia]!.$2,
          ),
    ];

    setState(() {
      _salvando = true;
      _erroJanelas = null;
      _erroSalvar = null;
    });

    final repositorio = QuadrasRepositorio.atual;
    try {
      if (_editando) {
        await repositorio.editar(
          id: widget.quadraId!,
          nome: _nome.text.trim(),
          descricao: _descricao.text.trim(),
          janelas: janelas,
          foto: _fotoNova,
          removerFoto: _removerFoto,
        );
      } else {
        await repositorio.cadastrar(
          nome: _nome.text.trim(),
          descricao: _descricao.text.trim(),
          janelas: janelas,
          foto: _fotoNova,
        );
      }
    } on NomeQuadraEmUsoException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erroNome = erro.mensagem;
        _salvando = false;
      });
      _formKey.currentState!.validate();
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erroSalvar = 'Não foi possível salvar a quadra. Tente de novo.';
        _salvando = false;
      });
      return;
    }

    if (!mounted) return;
    context.go(AppRoutes.proprietarioQuadras);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Quadra?>(
      future: _abertura,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const PageBody(
            child: LoadingView(message: 'Carregando quadra...'),
          );
        }
        if (_editando && (snapshot.hasError || snapshot.data == null)) {
          return EmptyView(
            message: 'Quadra não encontrada.',
            icon: Icons.search_off,
            action: AppSecondaryButton(
              label: 'Voltar',
              onPressed: () => context.go(AppRoutes.proprietarioQuadras),
            ),
          );
        }
        return _formulario(context);
      },
    );
  }

  Widget _formulario(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final erro = _erroJanelas;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go(AppRoutes.proprietarioQuadras),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Voltar às quadras'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _editando ? 'Editar quadra' : 'Nova quadra',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.lg),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    label: 'Nome',
                    hint: 'Ex.: Quadra 2',
                    controller: _nome,
                    validator: (valor) {
                      final erro = Validators.required(
                        valor,
                        message: 'Informe o nome da quadra',
                      );
                      if (erro != null) return erro;
                      return _erroNome;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Descrição',
                    hint: 'Ex.: Piso rápido, descoberta',
                    controller: _descricao,
                    isRequired: false,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _secaoFoto(context),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Horários de funcionamento',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Só é possível reservar horários dentro desses períodos.',
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  EditorJanelas(
                    janelas: _janelas,
                    onChanged: (dia, faixa) =>
                        setState(() => _janelas[dia] = faixa),
                  ),
                  if (erro != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      erro,
                      style: const TextStyle(color: AppColors.required),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  if (_erroSalvar case final erroSalvar?) ...[
                    Text(
                      erroSalvar,
                      style: const TextStyle(color: AppColors.required),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  AppPrimaryButton(
                    label: _salvando ? 'Salvando...' : 'Salvar',
                    onPressed: _salvando ? null : _salvar,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _secaoFoto(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fotoNova = _fotoNova;
    final erro = _erroFoto;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Foto da quadra',
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Aparece para os clientes no cartão e no painel de horários. '
          'JPG, PNG ou WebP, até 5 MB.',
          style: text.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: 278,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            child: AspectRatio(
              aspectRatio: 278 / 200,
              child: fotoNova != null
                  ? Image.memory(
                      fotoNova.bytes,
                      key: const Key('previa-foto-nova'),
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    )
                  : FotoDaQuadra(url: _removerFoto ? null : _fotoAtual),
            ),
          ),
        ),
        if (!_temFoto) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Sem foto: os clientes veem a foto padrão.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              key: const Key('escolher-foto'),
              style: estiloContornoCompacto,
              onPressed: _salvando ? null : _escolherFoto,
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: Text(_temFoto ? 'Trocar foto' : 'Escolher foto'),
            ),
            if (_temFoto)
              TextButton(
                key: const Key('remover-foto'),
                onPressed: _salvando ? null : _tirarFoto,
                child: const Text('Remover foto'),
              ),
          ],
        ),
        if (erro != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(erro, style: const TextStyle(color: AppColors.required)),
        ],
      ],
    );
  }
}
