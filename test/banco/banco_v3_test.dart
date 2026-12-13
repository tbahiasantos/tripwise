import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:tripwise/data/anuncio_repository.dart';
import 'package:tripwise/data/database_helper.dart';
import 'package:tripwise/data/destino_repository.dart';
import 'package:tripwise/data/oferta_repository.dart';
import 'package:tripwise/data/plano_repository.dart';
import 'package:tripwise/data/schema.dart';
import 'package:tripwise/data/usuario_repository.dart';

/// Versão 3 do banco: catálogo maior, categorias normalizadas, afiliados e
/// histórico de assinaturas.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await DatabaseHelper.fechar();
    DatabaseHelper.caminhoPersonalizado = inMemoryDatabasePath;
  });

  tearDown(() async {
    await DatabaseHelper.fechar();
  });

  group('Catálogo de destinos', () {
    test('tem 20 destinos completos, com região e melhor época', () async {
      final destinos = await DestinoRepository.listar();

      expect(destinos, hasLength(20));
      for (final d in destinos) {
        expect(d.costs, hasLength(4), reason: d.name);
        expect(d.itinerary, hasLength(5), reason: d.name);
        expect(d.regiao, isNotEmpty, reason: d.name);
        expect(d.melhorEpoca, isNotEmpty, reason: d.name);
        expect(d.categorias, isNotEmpty, reason: d.name);
      }
    });

    test('categorias vêm da tabela normalizada, na ordem original', () async {
      final db = await DatabaseHelper.db();
      final categorias = await db.query('categorias', orderBy: 'id');
      expect(categorias.map((c) => c['nome']),
          ['Praia', 'Montanha', 'Cidade', 'Natureza', 'Cultura']);

      final destinos = await DestinoRepository.listar();
      final salvador = destinos.firstWhere((d) => d.name == 'Salvador');
      final rio = destinos.firstWhere((d) => d.name == 'Rio de Janeiro');
      expect(salvador.categorias, ['Praia', 'Cultura']);
      expect(rio.categorias, ['Cidade', 'Praia', 'Cultura']);
    });

    test('não aceita a mesma categoria duas vezes no destino', () async {
      final db = await DatabaseHelper.db();
      final ligacao = (await db.query('destino_categorias', limit: 1)).first;
      expect(
        () => db.insert('destino_categorias', {
          'destino_id': ligacao['destino_id'],
          'categoria_id': ligacao['categoria_id'],
        }),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('Afiliados', () {
    test('cada destino tem ofertas de hospedagem, passeio e seguro', () async {
      final destinos = await DestinoRepository.listar();
      for (final d in destinos) {
        final ofertas = await OfertaRepository.listarPorDestino(d.id);
        expect(ofertas.map((o) => o.tipo),
            ['hospedagem', 'passeio', 'seguro'],
            reason: d.name);
        expect(ofertas.every((o) => o.urlAfiliado.contains('ref=tripwise')),
            isTrue);
      }
    });

    test('o clique no link de afiliado entra no relatório do parceiro',
        () async {
      final usuario = await UsuarioRepository.cadastrar(
          nome: 'Marina Costa', email: 'clique@x.com', senha: '123456');
      final destino = (await DestinoRepository.listar()).first;
      final hospedagem =
          (await OfertaRepository.listarPorDestino(destino.id)).first;

      await OfertaRepository.registrarClique(usuario, hospedagem.id);
      await OfertaRepository.registrarClique(usuario, hospedagem.id);

      final relatorio = await OfertaRepository.cliquesPorParceiro();
      final linha =
          relatorio.firstWhere((r) => r['parceiro'] == hospedagem.parceiro);
      expect(linha['cliques'], 2);
      expect(linha['comissao_percent'], 12.0);

      // Excluir a conta apaga os cliques em cascata.
      await UsuarioRepository.excluir(usuario);
      final db = await DatabaseHelper.db();
      expect(await db.query('cliques_oferta'), isEmpty);
    });

    test('oferta com preço negativo é recusada', () async {
      final db = await DatabaseHelper.db();
      final oferta = (await db.query('ofertas', limit: 1)).first;
      expect(
        () => db.insert('ofertas', {
          for (final e in oferta.entries)
            if (e.key != 'id') e.key: e.value,
          'preco_a_partir': -1,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('Anúncios patrocinados', () {
    test('o anúncio do próprio destino vem primeiro', () async {
      final destinos = await DestinoRepository.listar();
      final porto = destinos.firstWhere((d) => d.name == 'Porto Seguro');
      final anuncio = await AnuncioRepository.paraDestino(porto);
      expect(anuncio!.anunciante, 'Escuna Recife de Fora');
      expect(anuncio.doDestino, isTrue);
    });

    test('sem anúncio do destino, usa o do tipo de viagem', () async {
      final destinos = await DestinoRepository.listar();
      final salvador = destinos.firstWhere((d) => d.name == 'Salvador');
      final monteVerde = destinos.firstWhere((d) => d.name == 'Monte Verde');
      expect((await AnuncioRepository.paraDestino(salvador))!.anunciante,
          'SolMais'); // Praia
      final serra = await AnuncioRepository.paraDestino(monteVerde);
      expect(serra!.anunciante, 'Serra Outdoor'); // Montanha
      expect(serra.doDestino, isFalse);
    });

    test('impressão e clique ficam registrados e somem com a conta', () async {
      final usuario = await UsuarioRepository.cadastrar(
          nome: 'Marina Costa', email: 'anuncio@x.com', senha: '123456');
      final destino = (await DestinoRepository.listar()).first;
      final anuncio = (await AnuncioRepository.paraDestino(destino))!;

      await AnuncioRepository.registrar(anuncio.id, usuario);
      await AnuncioRepository.registrar(anuncio.id, usuario, clicou: true);

      final db = await DatabaseHelper.db();
      final linhas = await db.query('impressoes_anuncio');
      expect(linhas, hasLength(2));
      expect(linhas.where((l) => l['clicou'] == 1), hasLength(1));

      await UsuarioRepository.excluir(usuario);
      expect(await db.query('impressoes_anuncio'), isEmpty);
    });
  });

  group('Assinaturas', () {
    test('assinar e cancelar o Premium ficam no histórico', () async {
      final id = await UsuarioRepository.cadastrar(
          nome: 'Marina Costa', email: 'assina@x.com', senha: '123456');

      await PlanoRepository.definir(id, PlanoRepository.premium);
      var historico = await PlanoRepository.historico(id);
      expect(historico, hasLength(1));
      expect(historico.first['status'], 'ativa');
      expect(historico.first['valor'], PlanoRepository.precoMensal);

      final db = await DatabaseHelper.db();
      final ativas = (await db.query('vw_assinaturas_ativas')).first;
      expect(ativas['assinantes'], 1);
      expect(ativas['receita_mensal'], closeTo(9.9, 0.001));

      await PlanoRepository.definir(id, PlanoRepository.gratis);
      historico = await PlanoRepository.historico(id);
      expect(historico.first['status'], 'cancelada');
      expect(historico.first['fim'], isNotNull);
    });

    test('plano anual conta 1/12 na receita mensal', () async {
      final id = await UsuarioRepository.cadastrar(
          nome: 'Marina Costa', email: 'anual@x.com', senha: '123456');

      await PlanoRepository.definir(id, PlanoRepository.premium,
          periodicidade: 'anual');

      final db = await DatabaseHelper.db();
      final ativas = (await db.query('vw_assinaturas_ativas')).first;
      expect(ativas['receita_mensal'],
          closeTo(PlanoRepository.precoAnual / 12, 0.001));
    });

    test('assinar duas vezes não duplica a assinatura ativa', () async {
      final id = await UsuarioRepository.cadastrar(
          nome: 'Marina Costa', email: 'dupla@x.com', senha: '123456');

      await PlanoRepository.definir(id, PlanoRepository.premium);
      await PlanoRepository.definir(id, PlanoRepository.premium);

      expect(await PlanoRepository.historico(id), hasLength(1));
    });
  });

  test('banco da versão 2 é migrado para a 3 sem perder dados', () async {
    final pasta = Directory.systemTemp.createTempSync('tripwise_v3');
    // O Windows não apaga arquivo aberto: fecha o banco antes de limpar.
    addTearDown(() async {
      await DatabaseHelper.fechar();
      if (pasta.existsSync()) pasta.deleteSync(recursive: true);
    });
    final caminho = '${pasta.path}/v2.db';

    final antigo = await databaseFactory.openDatabase(
      caminho,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          for (final comando in [...schemaV1, ...migracaoV2]) {
            await db.execute(comando);
          }
          await db.insert('usuarios', {
            'nome': 'Ana Antiga',
            'email': 'antiga@x.com',
            'senha_hash': 'x',
            'plano': 'premium',
          });
          await db.insert('destinos', {
            'nome': 'Salvador',
            'uf': 'BA',
            'categorias': 'Praia,Cultura',
            'match_base': 83,
          });
        },
      ),
    );
    await antigo.close();

    DatabaseHelper.caminhoPersonalizado = caminho;
    final db = await DatabaseHelper.db();

    final versao = await db.rawQuery('PRAGMA user_version');
    expect(versao.first['user_version'], 3);
    expect((await db.query('usuarios')).single['plano'], 'premium');

    final destinos = await DestinoRepository.listar();
    expect(destinos, hasLength(13)); // 1 antigo + 12 novos
    final salvador = destinos.firstWhere((d) => d.name == 'Salvador');
    expect(salvador.categorias, ['Praia', 'Cultura']);
    expect(salvador.regiao, 'Nordeste');
    expect(await OfertaRepository.listarPorDestino(salvador.id), hasLength(3));
  });
}
