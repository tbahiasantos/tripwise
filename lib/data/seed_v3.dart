/// Dados da versão 3 do banco: região e melhor época dos destinos, novos
/// destinos do catálogo, categorias normalizadas e parceiros afiliados.
library;

/// Tipos de viagem (tabela `categorias`), na ordem do questionário.
const categoriasSeed = ['Praia', 'Montanha', 'Cidade', 'Natureza', 'Cultura'];

/// Região e melhor época dos 8 destinos que já vinham na versão 1.
const regiaoEpocaV1 = {
  'Porto Seguro': ('Nordeste', 'set a mar'),
  "Arraial d'Ajuda": ('Nordeste', 'set a mar'),
  'Salvador': ('Nordeste', 'set a mar'),
  'Rio de Janeiro': ('Sudeste', 'o ano todo'),
  'Florianópolis': ('Sul', 'dez a mar'),
  'Gramado': ('Sul', 'jun a ago'),
  'Bonito': ('Centro-Oeste', 'mai a set'),
  'Ouro Preto': ('Sudeste', 'abr a set'),
};

/// Destinos novos da versão 3 (o catálogo passa de 8 para 20 destinos).
///
/// Custos de referência saindo de Belo Horizonte, na ordem de `custosItens`:
/// passagem ida e volta por pessoa, hospedagem por noite (quarto para até
/// 2 pessoas), alimentação por pessoa/dia e passeios por pessoa.
const destinosV3 = [
  (
    nome: 'Jericoacoara',
    uf: 'CE',
    categorias: 'Praia,Natureza',
    transporte: 'voo + 4h de transfer',
    descricao:
        'Vila de areia com dunas, lagoas de água doce e um dos pores do sol mais famosos do país.',
    destaque: 'Lagoas e dunas no mesmo passeio',
    matchBase: 84,
    regiao: 'Nordeste',
    epoca: 'jul a jan',
    custos: [900.0, 220.0, 60.0, 200.0],
    roteiro: [
      ('Chegada', 'Transfer de Fortaleza e pôr do sol na Duna do Pôr do Sol'),
      ('Lagoas', 'Lagoa do Paraíso e Lagoa Azul'),
      ('Pedra Furada', 'Caminhada pela praia até a Pedra Furada'),
      ('Passeio de buggy', 'Árvore da Preguiça e Mangue Seco'),
      ('Retorno', 'Café na vila e transfer para Fortaleza'),
    ],
  ),
  (
    nome: 'Maceió',
    uf: 'AL',
    categorias: 'Praia',
    transporte: 'voo 2h',
    descricao:
        'Mar verde-esmeralda, piscinas naturais e orla urbana com boa estrutura de hotéis.',
    destaque: 'Piscinas naturais de Pajuçara',
    matchBase: 81,
    regiao: 'Nordeste',
    epoca: 'set a mar',
    custos: [650.0, 180.0, 45.0, 120.0],
    roteiro: [
      ('Chegada', 'Orla de Ponta Verde e feirinha de artesanato'),
      ('Piscinas naturais', 'Jangada até as piscinas de Pajuçara'),
      ('Praia do Gunga', 'Passeio de buggy pelas falésias'),
      ('Maragogi', 'Galés de Maragogi (bate e volta)'),
      ('Retorno', 'Praia de Jatiúca e voo de volta'),
    ],
  ),
  (
    nome: 'Porto de Galinhas',
    uf: 'PE',
    categorias: 'Praia',
    transporte: 'voo + 1h de transfer',
    descricao:
        'Piscinas naturais com peixes coloridos, vila charmosa e resorts para todos os bolsos.',
    destaque: 'Passeio de jangada nas piscinas',
    matchBase: 80,
    regiao: 'Nordeste',
    epoca: 'set a mar',
    custos: [700.0, 200.0, 50.0, 130.0],
    roteiro: [
      ('Chegada', 'Transfer de Recife e vila de Porto'),
      ('Piscinas naturais', 'Jangada na maré baixa'),
      ('Muro Alto', 'Dia de praia de águas calmas'),
      ('Carneiros', 'Igrejinha de São Benedito e praia dos Carneiros'),
      ('Retorno', 'Compras na vila e voo de volta'),
    ],
  ),
  (
    nome: 'Fernando de Noronha',
    uf: 'PE',
    categorias: 'Praia,Natureza',
    transporte: 'voo com conexão em Recife',
    descricao:
        'Arquipélago protegido com algumas das praias mais bonitas do mundo e mergulho com vida marinha.',
    destaque: 'Mergulho com tartarugas e golfinhos',
    matchBase: 90,
    regiao: 'Nordeste',
    epoca: 'ago a dez',
    custos: [1800.0, 450.0, 90.0, 600.0],
    roteiro: [
      ('Chegada', 'Taxa de preservação e pôr do sol no Forte do Boldró'),
      ('Ilhatour', 'Volta pela ilha com guia local'),
      ('Baía do Sancho', 'Escadaria na pedra e mergulho livre'),
      ('Passeio de barco', 'Golfinhos-rotadores na Baía dos Golfinhos'),
      ('Retorno', 'Praia do Cachorro e voo de volta'),
    ],
  ),
  (
    nome: 'Chapada Diamantina',
    uf: 'BA',
    categorias: 'Natureza,Montanha',
    transporte: 'voo + 6h de ônibus',
    descricao:
        'Cachoeiras, grutas e trilhas no coração da Bahia, com base na cidade histórica de Lençóis.',
    destaque: 'Morro do Pai Inácio e Cachoeira da Fumaça',
    matchBase: 87,
    regiao: 'Nordeste',
    epoca: 'abr a out',
    custos: [600.0, 140.0, 45.0, 300.0],
    roteiro: [
      ('Chegada', 'Lençóis e Ribeirão do Meio'),
      ('Pai Inácio', 'Morro do Pai Inácio e Gruta da Lapa Doce'),
      ('Poço Azul', 'Flutuação no Poço Azul e Poço Encantado'),
      ('Cachoeira da Fumaça', 'Trilha por cima da cachoeira'),
      ('Retorno', 'Centro histórico e ônibus para Salvador'),
    ],
  ),
  (
    nome: 'Lençóis Maranhenses',
    uf: 'MA',
    categorias: 'Natureza',
    transporte: 'voo + 4h de transfer',
    descricao:
        'Dunas brancas e lagoas de água cristalina que se formam com a chuva, um cenário único no mundo.',
    destaque: 'Lagoas entre as dunas',
    matchBase: 88,
    regiao: 'Nordeste',
    epoca: 'jun a set',
    custos: [950.0, 170.0, 50.0, 350.0],
    roteiro: [
      ('Chegada', 'Transfer de São Luís até Barreirinhas'),
      ('Lagoa Azul', 'Passeio de 4x4 e banho de lagoa'),
      ('Rio Preguiças', 'Lancha até Vassouras, Mandacaru e Caburé'),
      ('Lagoa Bonita', 'Pôr do sol nas dunas'),
      ('Retorno', 'Transfer para São Luís e voo de volta'),
    ],
  ),
  (
    nome: 'Foz do Iguaçu',
    uf: 'PR',
    categorias: 'Natureza,Cidade',
    transporte: 'voo com conexão',
    descricao:
        'Cataratas do Iguaçu, usina de Itaipu e compras na fronteira com Argentina e Paraguai.',
    destaque: 'Cataratas dos dois lados da fronteira',
    matchBase: 87,
    regiao: 'Sul',
    epoca: 'o ano todo',
    custos: [650.0, 180.0, 55.0, 300.0],
    roteiro: [
      ('Chegada', 'Marco das Três Fronteiras ao pôr do sol'),
      ('Cataratas (Brasil)', 'Parque Nacional e Parque das Aves'),
      ('Cataratas (Argentina)', 'Garganta do Diabo'),
      ('Itaipu', 'Visita panorâmica à usina'),
      ('Retorno', 'Compras e voo de volta'),
    ],
  ),
  (
    nome: 'São Paulo',
    uf: 'SP',
    categorias: 'Cidade,Cultura',
    transporte: 'voo 1h10',
    descricao:
        'Museus, gastronomia do mundo todo e vida cultural intensa em todos os bairros.',
    destaque: 'Capital da gastronomia e dos museus',
    matchBase: 82,
    regiao: 'Sudeste',
    epoca: 'o ano todo',
    custos: [250.0, 230.0, 70.0, 150.0],
    roteiro: [
      ('Chegada', 'Avenida Paulista e MASP'),
      ('Centro', 'Mercado Municipal, Pinacoteca e Sala São Paulo'),
      ('Ibirapuera', 'Parque, MAM e Museu Afro Brasil'),
      ('Bairros', 'Liberdade, Vila Madalena e Beco do Batman'),
      ('Retorno', 'Brunch e voo de volta'),
    ],
  ),
  (
    nome: 'Paraty',
    uf: 'RJ',
    categorias: 'Praia,Cultura',
    transporte: 'ônibus 9h',
    descricao:
        'Centro histórico colonial preservado, ilhas, cachoeiras e alambiques entre o mar e a serra.',
    destaque: 'Passeio de escuna pelas ilhas',
    matchBase: 81,
    regiao: 'Sudeste',
    epoca: 'mar a jun',
    custos: [220.0, 230.0, 55.0, 180.0],
    roteiro: [
      ('Chegada', 'Centro histórico e ruas de pedra'),
      ('Escuna', 'Ilhas e praias da baía de Paraty'),
      ('Trindade', 'Piscina natural do Cachadaço'),
      ('Serra', 'Cachoeiras e alambiques'),
      ('Retorno', 'Café no centro e ônibus de volta'),
    ],
  ),
  (
    nome: 'Monte Verde',
    uf: 'MG',
    categorias: 'Montanha',
    transporte: 'ônibus 6h',
    descricao:
        'Vila de montanha no sul de Minas, com clima frio, chalés e trilhas na Serra da Mantiqueira.',
    destaque: 'Chalés e clima de serra perto de BH',
    matchBase: 84,
    regiao: 'Sudeste',
    epoca: 'mai a ago',
    custos: [180.0, 250.0, 60.0, 100.0],
    roteiro: [
      ('Chegada', 'Avenida principal e fondue'),
      ('Pedra Redonda', 'Trilha com vista da Mantiqueira'),
      ('Arvorismo', 'Parque de aventura e tirolesa'),
      ('Pedra Partida', 'Trilha e piquenique'),
      ('Retorno', 'Compras de queijos e volta'),
    ],
  ),
  (
    nome: 'Capitólio',
    uf: 'MG',
    categorias: 'Natureza',
    transporte: 'ônibus 4h',
    descricao:
        'Cânions e cachoeiras no Lago de Furnas, conhecido como o mar de Minas.',
    destaque: 'Lancha pelos cânions de Furnas',
    matchBase: 86,
    regiao: 'Sudeste',
    epoca: 'abr a out',
    custos: [150.0, 180.0, 50.0, 160.0],
    roteiro: [
      ('Chegada', 'Mirante dos Cânions'),
      ('Cânions', 'Passeio de lancha e Cascatinha'),
      ('Cachoeiras', 'Trilha do Sol e Cachoeira Dicadinha'),
      ('Serra da Canastra', 'Bate e volta à nascente do São Francisco'),
      ('Retorno', 'Lago de Furnas pela manhã e volta'),
    ],
  ),
  (
    nome: 'Brumadinho',
    uf: 'MG',
    categorias: 'Cultura,Natureza',
    transporte: 'ônibus 1h30',
    descricao:
        'Sede do Inhotim, um dos maiores museus de arte contemporânea a céu aberto do mundo.',
    destaque: 'Inhotim a 60 km de BH',
    matchBase: 85,
    regiao: 'Sudeste',
    epoca: 'abr a out',
    custos: [60.0, 200.0, 60.0, 150.0],
    roteiro: [
      ('Chegada', 'Check-in e restaurante de comida mineira'),
      ('Inhotim (eixo amarelo)', 'Galerias e jardins'),
      ('Inhotim (eixo rosa)', 'Obras ao ar livre e lagos'),
      ('Serra da Moeda', 'Mirante e voo livre'),
      ('Retorno', 'Feira local e volta para BH'),
    ],
  ),
];

/// Parceiros afiliados (nomes fictícios, para demonstração).
/// (nome, tipo, comissão %, site)
const parceirosSeed = [
  ('HospedaBem', 'hospedagem', 12.0, 'https://example.com/hospedabem'),
  ('Passeia+', 'passeio', 8.0, 'https://example.com/passeia'),
  ('ViajeSeguro', 'seguro', 20.0, 'https://example.com/viajeseguro'),
];

/// Anúncios patrocinados (anunciantes fictícios, para demonstração).
/// Os por destino têm prioridade; depois vêm os por tipo de viagem.
/// (anunciante, título, texto, chamada, destino ou null, categoria ou null)
const anunciosSeed = [
  ('Escuna Recife de Fora', 'Passeio de escuna em Porto Seguro',
      'Saídas diárias para os recifes, com parada para mergulho.', 'Ver horários', 'Porto Seguro', null),
  ('Chocolates da Serra', 'Visite a fábrica em Gramado',
      'Degustação e oficina de chocolate para toda a família.', 'Agendar visita', 'Gramado', null),
  ('Bonito Flutua', 'Flutuação com fotos subaquáticas',
      'Rio cristalino, equipamento e fotos inclusos.', 'Reservar', 'Bonito', null),
  ('Museu Vivo Ouro Preto', 'Ingresso combinado para 4 museus',
      'Um ingresso para os principais museus da cidade.', 'Comprar ingresso', 'Ouro Preto', null),
  ('Trilhas da Ilha', 'Guia para as trilhas de Florianópolis',
      'Lagoinha do Leste com guia credenciado.', 'Ver trilhas', 'Florianópolis', null),
  ('SolMais', 'Kit praia com 20% de desconto',
      'Guarda-sol, cadeira e protetor para a sua viagem.', 'Ver oferta', null, 'Praia'),
  ('Serra Outdoor', 'Aluguel de equipamento de trilha',
      'Bota, mochila e bastão para subir a serra.', 'Alugar', null, 'Montanha'),
  ('CityPass Brasil', 'Passe de museus e atrações',
      'Entradas para as principais atrações da cidade.', 'Ver passe', null, 'Cidade'),
  ('EcoGuia', 'Guias de ecoturismo credenciados',
      'Passeios em grupos pequenos e com seguro.', 'Conhecer', null, 'Natureza'),
  ('Rota Cultural', 'City tour histórico com guia',
      'Igrejas, museus e histórias da cidade em 3 horas.', 'Reservar tour', null, 'Cultura'),
];
