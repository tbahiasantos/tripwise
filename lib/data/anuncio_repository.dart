import '../models/anuncio.dart';
import '../models/destination.dart';
import 'database_helper.dart';

/// Anúncios patrocinados segmentados (monetização por publicidade direta).
class AnuncioRepository {
  AnuncioRepository._();

  /// READ: o anúncio mais relevante para o destino. Primeiro um anúncio do
  /// próprio destino; senão, um do tipo de viagem (na ordem das categorias).
  static Future<Anuncio?> paraDestino(Destination d) async {
    final db = await DatabaseHelper.db();
    final doDestino = await db.query('anuncios',
        where: 'destino_id = ? AND ativo = 1',
        whereArgs: [d.id],
        orderBy: 'id',
        limit: 1);
    if (doDestino.isNotEmpty) return Anuncio.fromMap(doDestino.first);
    for (final categoria in d.categorias) {
      final porTipo = await db.query('anuncios',
          where: 'categoria = ? AND destino_id IS NULL AND ativo = 1',
          whereArgs: [categoria],
          orderBy: 'id',
          limit: 1);
      if (porTipo.isNotEmpty) return Anuncio.fromMap(porTipo.first);
    }
    return null;
  }

  /// CREATE: registra que o anúncio foi exibido (e se houve clique).
  static Future<int> registrar(int anuncioId, int? usuarioId,
      {bool clicou = false}) async {
    final db = await DatabaseHelper.db();
    return db.insert('impressoes_anuncio', {
      'anuncio_id': anuncioId,
      'usuario_id': usuarioId,
      'clicou': clicou ? 1 : 0,
    });
  }
}
