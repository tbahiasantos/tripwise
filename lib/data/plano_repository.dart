import 'database_helper.dart';

/// Plano do usuário (grátis ou premium) e a regra de limite do plano grátis.
class PlanoRepository {
  PlanoRepository._();

  static const gratis = 'gratis';
  static const premium = 'premium';

  /// Quantas viagens o plano grátis pode ter salvas ao mesmo tempo.
  static const limiteViagensGratis = 3;

  /// READ: plano do usuário ('gratis' quando não encontra).
  static Future<String> planoDe(int usuarioId) async {
    final db = await DatabaseHelper.db();
    final linhas = await db.query('usuarios',
        columns: ['plano'], where: 'id = ?', whereArgs: [usuarioId], limit: 1);
    if (linhas.isEmpty) return gratis;
    return (linhas.first['plano'] as String?) ?? gratis;
  }

  static Future<bool> isPremium(int usuarioId) async =>
      await planoDe(usuarioId) == premium;

  /// Preços de demonstração do Premium, em reais.
  static const precoMensal = 9.90;
  static const precoAnual = 59.90;

  /// UPDATE: troca o plano e registra o histórico em `assinaturas`.
  /// A assinatura do app é uma simulação (sem cobrança real).
  static Future<void> definir(int usuarioId, String plano,
      {String periodicidade = 'mensal'}) async {
    if (plano != gratis && plano != premium) {
      throw ArgumentError('Plano inválido: $plano');
    }
    if (periodicidade != 'mensal' && periodicidade != 'anual') {
      throw ArgumentError('Periodicidade inválida: $periodicidade');
    }
    final db = await DatabaseHelper.db();
    await db.transaction((txn) async {
      final atual = await txn.query('usuarios',
          columns: ['plano'], where: 'id = ?', whereArgs: [usuarioId], limit: 1);
      final eraPremium = atual.isNotEmpty && atual.first['plano'] == premium;
      await txn.update('usuarios', {'plano': plano},
          where: 'id = ?', whereArgs: [usuarioId]);
      if (plano == premium && !eraPremium) {
        await txn.insert('assinaturas', {
          'usuario_id': usuarioId,
          'periodicidade': periodicidade,
          'valor': periodicidade == 'anual' ? precoAnual : precoMensal,
        });
      } else if (plano == gratis && eraPremium) {
        await txn.rawUpdate(
            "UPDATE assinaturas SET status = 'cancelada', fim = CURRENT_TIMESTAMP "
            "WHERE usuario_id = ? AND status = 'ativa'",
            [usuarioId]);
      }
    });
  }

  /// READ: histórico de assinaturas do usuário (mais recente primeiro).
  static Future<List<Map<String, Object?>>> historico(int usuarioId) async {
    final db = await DatabaseHelper.db();
    return db.query('assinaturas',
        where: 'usuario_id = ?', whereArgs: [usuarioId], orderBy: 'id DESC');
  }

  static Future<int> contarViagens(int usuarioId) async {
    final db = await DatabaseHelper.db();
    final linhas = await db.rawQuery(
        'SELECT COUNT(*) AS n FROM viagens WHERE usuario_id = ?', [usuarioId]);
    return linhas.first['n'] as int;
  }

  /// O plano grátis guarda até [limiteViagensGratis] viagens; o Premium, sem limite.
  static Future<bool> podeSalvarViagem(int usuarioId) async {
    if (await isPremium(usuarioId)) return true;
    return await contarViagens(usuarioId) < limiteViagensGratis;
  }
}
