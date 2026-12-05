import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'quadra_ilustracao.dart';

/// Foto padrão das quadras (a do Figma), para quadras sem foto própria.
const capaQuadra = 'assets/images/capa-quadra.jpg';

/// Foto de uma quadra, cobrindo o espaço disponível.
///
/// [url] é a foto enviada pelo proprietário: um endereço do Storage ou, nos
/// dados simulados, um `data:` URL. Sem foto, usa a [capaQuadra]; se a imagem
/// não carregar, mostra a quadra desenhada.
class FotoDaQuadra extends StatelessWidget {
  const FotoDaQuadra({super.key, this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    Widget reserva(BuildContext _, Object _, StackTrace? _) =>
        const QuadraIlustracao(fundo: AppColors.primaryLight);

    final url = this.url;
    if (url == null || url.isEmpty) {
      return Image.asset(
        capaQuadra,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: reserva,
      );
    }
    if (url.startsWith('data:')) {
      return Image.memory(
        UriData.parse(url).contentAsBytes(),
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: reserva,
      );
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: reserva,
    );
  }
}
