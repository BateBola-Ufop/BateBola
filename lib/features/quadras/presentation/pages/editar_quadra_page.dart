import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../data/quadras_repositorio.dart';
import '../../domain/quadra.dart';
import '../widgets/campo_foto.dart';
import '../widgets/quadra_carregada.dart';

/// "Editar quadra" (T21; Figma P10): nome, descrição e foto. Os horários
/// ficam em "Disponibilidade da quadra".
class EditarQuadraPage extends StatelessWidget {
  const EditarQuadraPage({super.key, required this.quadraId});

  final String quadraId;

  @override
  Widget build(BuildContext context) {
    return QuadraCarregada(
      quadraId: quadraId,
      builder: (context, quadra) => _Formulario(quadra: quadra),
    );
  }
}

class _Formulario extends StatefulWidget {
  const _Formulario({required this.quadra});

  final Quadra quadra;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  final _formKey = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.quadra.nome);
  late final _descricao = TextEditingController(text: widget.quadra.descricao);
  late final _foto = EstadoFoto(atual: widget.quadra.fotoUrl);

  /// Erro do banco no nome (nome repetido), mostrado no próprio campo.
  String? _erroNome;
  String? _erroSalvar;
  bool _salvando = false;

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    _erroNome = null;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erroSalvar = null;
    });
    try {
      await QuadrasRepositorio.atual.editar(
        id: widget.quadra.id,
        nome: _nome.text.trim(),
        descricao: _descricao.text.trim(),
        janelas: widget.quadra.janelas,
        foto: _foto.nova,
        removerFoto: _foto.remover,
      );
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
    context.go(AppRoutes.resultadoDaQuadra(widget.quadra.id, 'salva'));
  }

  @override
  Widget build(BuildContext context) {
    final formulario = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            label: 'Nome da quadra',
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
            hint: 'Ex.: Piso rápido, coberta, com iluminação',
            controller: _descricao,
            isRequired: false,
            maxLines: 4,
            minLines: 3,
            maxLength: 500,
            textInputAction: TextInputAction.newline,
          ),
          if (_erroSalvar case final erro?) ...[
            const SizedBox(height: AppSpacing.md),
            CaixaInfo(titulo: 'Alterações não salvas', texto: erro, erro: true),
          ],
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              TextButton(
                key: const Key('cancelar'),
                onPressed: _salvando
                    ? null
                    : () => context.go(AppRoutes.proprietarioQuadras),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                key: const Key('salvar'),
                style: estiloPrincipalCompacto,
                onPressed: _salvando ? null : _salvar,
                child: Text(_salvando ? 'Salvando...' : 'Salvar alterações'),
              ),
            ],
          ),
        ],
      ),
    );

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TituloPagina(titulo: 'Editar quadra', subtitulo: widget.quadra.nome),
          const SizedBox(height: AppSpacing.lg),
          DuasColunas(
            flexEsquerda: 3,
            flexDireita: 2,
            esquerda: formulario,
            direita: CartaoFotoEdicao(
              estado: _foto,
              onMudou: () => setState(() {}),
              habilitado: !_salvando,
            ),
          ),
        ],
      ),
    );
  }
}
