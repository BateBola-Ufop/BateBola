import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/arquivo/escolher_imagem.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../domain/quadra.dart';

/// Foto da quadra enquanto o proprietário edita: a que já está gravada, a
/// nova escolhida agora (ainda não enviada) e se a atual foi removida.
class EstadoFoto {
  EstadoFoto({this.atual});

  /// Foto já gravada na quadra (endereço do Storage ou `data:` URL).
  String? atual;

  /// Foto escolhida agora.
  FotoQuadra? nova;

  /// A pessoa tirou a foto atual (volta à foto padrão ao salvar).
  bool remover = false;
  String? erro;

  bool get temFoto => nova != null || (atual != null && !remover);

  /// Abre o seletor de imagem do aparelho. Os testes podem trocar.
  @visibleForTesting
  static Future<ImagemEscolhida?> Function() escolher = escolherImagem;

  /// Abre o seletor e guarda a imagem, se for válida. Devolve `true` se algo
  /// mudou (para a tela se redesenhar).
  Future<bool> escolherNova() async {
    final imagem = await escolher();
    if (imagem == null) return false;
    erro = FotoQuadra.validar(tipo: imagem.tipo, tamanho: imagem.bytes.length);
    if (erro == null) {
      nova = FotoQuadra(bytes: imagem.bytes, tipo: imagem.tipo);
      remover = false;
    }
    return true;
  }

  void tirar() {
    nova = null;
    remover = true;
    erro = null;
  }

  /// A foto como aparece agora (nova, atual ou a padrão).
  Widget imagem({Key? key}) {
    final nova = this.nova;
    if (nova != null) {
      return Image.memory(
        nova.bytes,
        key: const Key('previa-foto-nova'),
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      );
    }
    return FotoDaQuadra(key: key, url: remover ? null : atual);
  }
}

/// Etapa "Fotos" do anúncio (Figma "Anúncio — fotos"): área para escolher a
/// foto, a prévia com a etiqueta "Foto de capa" e a dica embaixo.
class CampoFotoAnuncio extends StatelessWidget {
  const CampoFotoAnuncio({
    super.key,
    required this.estado,
    required this.onMudou,
    this.habilitado = true,
  });

  final EstadoFoto estado;
  final VoidCallback onMudou;
  final bool habilitado;

  Future<void> _escolher() async {
    if (await estado.escolherNova()) onMudou();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final erro = estado.erro;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.primaryHover),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Escolha a foto da sua quadra', style: text.headlineSmall),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Selecione o arquivo no seu computador ou celular. JPG, PNG ou '
                'WebP, até 5 MB.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                key: const Key('escolher-foto'),
                style: estiloContornoMedio,
                onPressed: habilitado ? _escolher : null,
                child: Text(estado.temFoto ? 'Trocar foto' : 'Selecionar foto'),
              ),
            ],
          ),
        ),
        if (erro != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(erro, style: const TextStyle(color: AppColors.required)),
        ],
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            SizedBox(
              width: 300,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                    child: AspectRatio(
                      aspectRatio: 300 / 190,
                      child: estado.imagem(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  EtiquetaSituacao(
                    texto: estado.temFoto ? 'Foto de capa' : 'Foto padrão',
                    ativa: estado.temFoto,
                  ),
                ],
              ),
            ),
            if (estado.temFoto)
              TextButton(
                key: const Key('remover-foto'),
                onPressed: habilitado
                    ? () {
                        estado.tirar();
                        onMudou();
                      }
                    : null,
                child: const Text('Remover foto'),
              ),
          ],
        ),
        if (!estado.temFoto) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Sem foto: os clientes veem a foto padrão.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}

/// Cartão da foto na tela "Editar quadra": a foto, "Alterar foto" e a
/// observação de que muda o anúncio.
class CartaoFotoEdicao extends StatelessWidget {
  const CartaoFotoEdicao({
    super.key,
    required this.estado,
    required this.onMudou,
    this.habilitado = true,
  });

  final EstadoFoto estado;
  final VoidCallback onMudou;
  final bool habilitado;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final erro = estado.erro;

    return CartaoContorno(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            child: AspectRatio(aspectRatio: 300 / 230, child: estado.imagem()),
          ),
          if (!estado.temFoto) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Sem foto: os clientes veem a foto padrão.',
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton(
                key: const Key('escolher-foto'),
                style: estiloContornoMedio,
                onPressed: habilitado
                    ? () async {
                        if (await estado.escolherNova()) onMudou();
                      }
                    : null,
                child: Text(estado.temFoto ? 'Alterar foto' : 'Escolher foto'),
              ),
              if (estado.temFoto)
                TextButton(
                  key: const Key('remover-foto'),
                  onPressed: habilitado
                      ? () {
                          estado.tirar();
                          onMudou();
                        }
                      : null,
                  child: const Text('Remover foto'),
                ),
            ],
          ),
          if (erro != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(erro, style: const TextStyle(color: AppColors.required)),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'A atualização será exibida no anúncio da quadra. JPG, PNG ou '
            'WebP, até 5 MB.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
