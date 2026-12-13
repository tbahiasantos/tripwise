import '../models/oferta.dart';
import 'database_helper.dart';

/// Ofertas de parceiros afiliados e registro dos cliques (monetização).
class OfertaRepository {
  OfertaRepository._();

  /// READ: ofertas ativas do destino, com o nome e a comissão do parceiro.
  static Future<List<Oferta>> listarPorDestino(int destinoId) async {
    final db = await DatabaseHelper.db();
    final linhas = await db.rawQuery('''
      SELECT o.id, o.destino_id, o.titulo, o.preco_a_partir, o.unidade,
             o.url_afiliado, p.nome AS parceiro, p.tipo, p.comissao_percent
      FROM ofertas o
      JOIN parceiros p ON p.id = o.parceiro_id
      WHERE o.destino_id = ? AND o.ativa = 1
      ORDER BY o.id''', [destinoId]);
    return linhas.map(Oferta.fromMap).toList();
  }

  /// CREATE: registra o clique no link de afiliado (base da comissão).
  static Future<int> registrarClique(int usuarioId, int ofertaId) async {
    final db = await DatabaseHelper.db();
    return db.insert(
        'cliques_oferta', {'usuario_id': usuarioId, 'oferta_id': ofertaId});
  }

  /// READ: cliques por parceiro (visão `vw_cliques_por_parceiro`).
  static Future<List<Map<String, Object?>>> cliquesPorParceiro() async {
    final db = await DatabaseHelper.db();
    return db.query('vw_cliques_por_parceiro', orderBy: 'cliques DESC, parceiro');
  }
}
