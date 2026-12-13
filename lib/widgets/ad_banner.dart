/// Banner de anúncios (AdMob).
///
/// No Android e no iOS usa o `google_mobile_ads`; no navegador (web), onde o
/// AdMob não funciona, usa uma versão vazia, para o app compilar nas duas
/// plataformas.
library;

export 'ad_banner_stub.dart' if (dart.library.io) 'ad_banner_mobile.dart';
