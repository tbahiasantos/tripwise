/// Oferta de um parceiro afiliado para um destino (tabelas `ofertas` e
/// `parceiros`). O TripWise recebe comissão quando a reserva é feita pelo
/// link de afiliado.
class Oferta {
  final int id;
  final int destinoId;
  final String parceiro;
  final String tipo;
  final double comissaoPercent;
  final String titulo;
  final double precoAPartir;
  final String unidade;
  final String urlAfiliado;

  const Oferta({
    required this.id,
    required this.destinoId,
    required this.parceiro,
    required this.tipo,
    required this.comissaoPercent,
    required this.titulo,
    required this.precoAPartir,
    required this.unidade,
    required this.urlAfiliado,
  });

  factory Oferta.fromMap(Map<String, Object?> m) => Oferta(
        id: m['id'] as int,
        destinoId: m['destino_id'] as int,
        parceiro: m['parceiro'] as String,
        tipo: m['tipo'] as String,
        comissaoPercent: (m['comissao_percent'] as num).toDouble(),
        titulo: m['titulo'] as String,
        precoAPartir: (m['preco_a_partir'] as num).toDouble(),
        unidade: m['unidade'] as String,
        urlAfiliado: m['url_afiliado'] as String,
      );

  /// Texto da unidade do preço: "por noite", "por pessoa"...
  String get unidadeTexto => switch (unidade) {
        'noite' => 'por noite',
        'pessoa_dia' => 'por pessoa/dia',
        _ => 'por pessoa',
      };
}
