import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sql;

import 'db_factory_stub.dart'
    if (dart.library.js_interop) 'db_factory_web.dart';
import 'schema.dart';
import 'seed_v3.dart';

/// Abre o banco SQLite do app, cria as tabelas e insere os dados iniciais.
///
/// Segue o padrão do `SQLHelper` visto em aula: um único ponto de acesso
/// ao banco, usado pelos repositórios de cada tabela.
class DatabaseHelper {
  DatabaseHelper._();

  static const nomeArquivo = 'tripwise.db';
  static const versao = 3;

  /// Permite usar outro caminho (ex.: banco em memória nos testes).
  static String? caminhoPersonalizado;

  static sql.Database? _db;

  static Future<sql.Database> db() async {
    if (_db != null) return _db!;
    configurarFabricaBanco();
    final caminho = caminhoPersonalizado ??
        (kIsWeb
            ? nomeArquivo
            : p.join(await sql.getDatabasesPath(), nomeArquivo));
    _db = await sql.openDatabase(
      caminho,
      version: versao,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _criar,
      onUpgrade: _migrar,
    );
    return _db!;
  }

  static Future<void> _criar(sql.Database db, int version) async {
    final batch = db.batch();
    for (final comando in schemaV1) {
      batch.execute(comando);
    }
    for (final estilo in estilosSeed) {
      batch.insert('estilos', {'nome': estilo});
    }
    await batch.commit(noResult: true);
    await _inserirDestinos(db, destinosSeed);
    // Banco novo passa pelas mesmas migrações de quem atualiza o app.
    await _migrar(db, 1, version);
    debugPrint('Banco $nomeArquivo criado (versão $version).');
  }

  /// Aplica as migrações em ordem, da versão [de] até a [para].
  static Future<void> _migrar(sql.Database db, int de, int para) async {
    if (de < 2 && para >= 2) {
      for (final comando in migracaoV2) {
        await db.execute(comando);
      }
      debugPrint('Banco migrado para a versão 2 (plano do usuário).');
    }
    if (de < 3 && para >= 3) {
      await _migrarV3(db);
      debugPrint('Banco migrado para a versão 3 (catálogo e monetização).');
    }
  }

  /// Versão 3: novas tabelas e dados (categorias, novos destinos e ofertas).
  static Future<void> _migrarV3(sql.DatabaseExecutor db) async {
    for (final comando in migracaoV3) {
      await db.execute(comando);
    }
    // Categorias normalizadas, a partir do texto antigo "Praia,Cultura".
    for (final nome in categoriasSeed) {
      await db.insert('categorias', {'nome': nome});
    }
    final antigos = await db.query('destinos', columns: ['id', 'nome', 'categorias']);
    for (final d in antigos) {
      await _ligarCategorias(db, d['id'] as int, d['categorias'] as String);
      final extra = regiaoEpocaV1[d['nome']];
      if (extra != null) {
        await db.update('destinos', {'regiao': extra.$1, 'melhor_epoca': extra.$2},
            where: 'id = ?', whereArgs: [d['id']]);
      }
    }
    // Novos destinos do catálogo (os que ainda não existem).
    final existentes = {for (final d in antigos) d['nome']};
    for (final d in destinosV3) {
      if (existentes.contains(d.nome)) continue;
      final id = await _inserirDestino(db, (
        nome: d.nome,
        uf: d.uf,
        categorias: d.categorias,
        transporte: d.transporte,
        descricao: d.descricao,
        destaque: d.destaque,
        matchBase: d.matchBase,
        custos: d.custos,
        roteiro: d.roteiro,
      ));
      await db.update('destinos', {'regiao': d.regiao, 'melhor_epoca': d.epoca},
          where: 'id = ?', whereArgs: [id]);
      await _ligarCategorias(db, id, d.categorias);
    }
    // Parceiros afiliados e uma oferta de cada tipo por destino.
    final parceiro = <String, int>{};
    for (final p in parceirosSeed) {
      parceiro[p.$2] = await db.insert('parceiros', {
        'nome': p.$1,
        'tipo': p.$2,
        'comissao_percent': p.$3,
        'site': p.$4,
      });
    }
    final destinos = await db.query('destinos', columns: ['id', 'nome']);
    for (final d in destinos) {
      final id = d['id'] as int;
      final custos = {
        for (final c in await db.query('custos_destino',
            where: 'destino_id = ?', whereArgs: [id]))
          c['item']: (c['valor'] as num).toDouble(),
      };
      final slug = Uri.encodeComponent((d['nome'] as String).toLowerCase());
      final passeio = await db.query('roteiro_modelo',
          columns: ['titulo'],
          where: 'destino_id = ? AND dia = 2',
          whereArgs: [id],
          limit: 1);
      final ofertas = [
        ('hospedagem', 'Hospedagem parceira em ${d['nome']}',
            ((custos['Hospedagem'] ?? 0) * 0.9).roundToDouble(), 'noite'),
        ('passeio',
            'Passeio: ${passeio.isEmpty ? d['nome'] : passeio.first['titulo']}',
            ((custos['Passeios'] ?? 0) * 0.6).roundToDouble(), 'pessoa'),
        ('seguro', 'Seguro viagem nacional', 9.9, 'pessoa_dia'),
      ];
      for (final o in ofertas) {
        await db.insert('ofertas', {
          'destino_id': id,
          'parceiro_id': parceiro[o.$1],
          'titulo': o.$2,
          'preco_a_partir': o.$3,
          'unidade': o.$4,
          'url_afiliado':
              'https://example.com/${o.$1}?destino=$slug&ref=tripwise',
        });
      }
    }
    await _inserirAnuncios(db);
  }

  /// Anúncios patrocinados: por destino (pelo nome) ou por tipo de viagem.
  static Future<void> _inserirAnuncios(sql.DatabaseExecutor db) async {
    for (final a in anunciosSeed) {
      int? destinoId;
      if (a.$5 != null) {
        final d = await db.query('destinos',
            columns: ['id'], where: 'nome = ?', whereArgs: [a.$5], limit: 1);
        if (d.isEmpty) continue;
        destinoId = d.first['id'] as int;
      }
      await db.insert('anuncios', {
        'anunciante': a.$1,
        'titulo': a.$2,
        'texto': a.$3,
        'chamada': a.$4,
        'destino_id': destinoId,
        'categoria': a.$6,
      });
    }
  }

  /// Liga o destino às categorias do texto "Praia,Cultura", na mesma ordem.
  static Future<void> _ligarCategorias(
      sql.DatabaseExecutor db, int destinoId, String texto) async {
    final nomes = texto.split(',').map((c) => c.trim()).where((c) => c.isNotEmpty);
    var ordem = 1;
    for (final nome in nomes) {
      final cat = await db.query('categorias',
          columns: ['id'], where: 'nome = ?', whereArgs: [nome], limit: 1);
      final categoriaId = cat.isEmpty
          ? await db.insert('categorias', {'nome': nome})
          : cat.first['id'] as int;
      await db.insert('destino_categorias', {
        'destino_id': destinoId,
        'categoria_id': categoriaId,
        'ordem': ordem++,
      });
    }
  }

  static Future<void> _inserirDestinos(
      sql.DatabaseExecutor db, List<DestinoSeed> destinos) async {
    for (final d in destinos) {
      await _inserirDestino(db, d);
    }
  }

  /// Insere um destino com os custos e o roteiro modelo. Devolve o id.
  static Future<int> _inserirDestino(sql.DatabaseExecutor db, DestinoSeed d) async {
    final id = await db.insert('destinos', {
      'nome': d.nome,
      'uf': d.uf,
      'categorias': d.categorias,
      'info_transporte': d.transporte,
      'descricao': d.descricao,
      'destaque': d.destaque,
      'match_base': d.matchBase,
    });
    final batch = db.batch();
    for (var i = 0; i < custosItens.length; i++) {
      batch.insert('custos_destino', {
        'destino_id': id,
        'item': custosItens[i].$1,
        'valor': d.custos[i],
        'unidade': custosItens[i].$2,
      });
    }
    for (var dia = 0; dia < d.roteiro.length; dia++) {
      batch.insert('roteiro_modelo', {
        'destino_id': id,
        'dia': dia + 1,
        'titulo': d.roteiro[dia].$1,
        'descricao': d.roteiro[dia].$2,
      });
    }
    await batch.commit(noResult: true);
    return id;
  }

  /// Fecha a conexão (usado nos testes).
  static Future<void> fechar() async {
    await _db?.close();
    _db = null;
  }
}
