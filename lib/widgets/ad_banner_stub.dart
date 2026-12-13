import 'package:flutter/widgets.dart';

/// Versão para o navegador: o AdMob não roda na web, então não há anúncios.
Future<void> iniciarAnuncios() async {}

/// No navegador o banner não ocupa espaço.
class AdBanner extends StatelessWidget {
  const AdBanner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
