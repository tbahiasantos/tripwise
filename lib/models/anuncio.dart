/// Anúncio patrocinado segmentado por destino ou por tipo de viagem
/// (tabela `anuncios`).
class Anuncio {
  final int id;
  final String anunciante;
  final String titulo;
  final String texto;
  final String chamada;

  /// true quando o anúncio é do próprio destino (e não só do tipo de viagem).
  final bool doDestino;

  const Anuncio({
    required this.id,
    required this.anunciante,
    required this.titulo,
    required this.texto,
    required this.chamada,
    required this.doDestino,
  });

  factory Anuncio.fromMap(Map<String, Object?> m) => Anuncio(
        id: m['id'] as int,
        anunciante: m['anunciante'] as String,
        titulo: m['titulo'] as String,
        texto: m['texto'] as String,
        chamada: m['chamada'] as String,
        doDestino: m['destino_id'] != null,
      );
}
