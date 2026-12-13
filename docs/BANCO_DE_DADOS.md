# Banco de dados

Resumo do banco SQLite do TripWise. O projeto completo (diagrama entidade-relacionamento, dicionário de dados e matriz CRUD) está na **[documentação da Sprint 4](sprint4-documentacao-do-sistema.pdf)**; o SQL de criação está também no **[PDF da Sprint 3](sprint3-armazenamento-e-persistencia.pdf)**.

## Visão geral

- **Banco:** SQLite, arquivo `tripwise.db`, gravado no próprio aparelho.
- **Pacote:** [`sqflite`](https://pub.dev/packages/sqflite) (no navegador: `sqflite_common_ffi_web`).
- **Sessão do usuário:** [`shared_preferences`](https://pub.dev/packages/shared_preferences), chave `usuario_id`.
- **Versão do esquema:** 3. O banco novo é criado em `onCreate` e passa pelas mesmas migrações (v1 → v2 → v3) de quem atualiza o app (`onUpgrade`).
- **Chaves estrangeiras ativadas** com `PRAGMA foreign_keys = ON`.

```text
Telas  ──►  Repositórios (lib/data/*_repository.dart)  ──►  DatabaseHelper  ──►  SQLite (tripwise.db)
   └────►  Session (lib/data/session.dart)  ──────────────────────────────►  SharedPreferences
```

## Tabelas

| Tabela | Para que serve | Relações |
|---|---|---|
| `usuarios` | Contas (nome, e-mail único, hash da senha, cidade) | 1:N com viagens, buscas e favoritos |
| `estilos` | Catálogo de estilos de viajante | N:N com usuários |
| `usuario_estilos` | Liga usuários aos estilos | FK → usuarios, estilos |
| `destinos` | Destinos avaliados pelo Travel Match | 1:N com custos e roteiro modelo |
| `custos_destino` | Custos de referência (passagem, hospedagem…) com unidade de cálculo | FK → destinos |
| `roteiro_modelo` | Roteiro sugerido de cada destino | FK → destinos |
| `buscas` | Histórico do questionário do match | FK → usuarios |
| `viagens` | Viagens planejadas (datas, pessoas, orçamento, status) | FK → usuarios, destinos |
| `roteiro_itens` | Atividades do roteiro de cada viagem | FK → viagens (cascade) |
| `favoritos` | Destinos favoritados | FK → usuarios, destinos |
| `categorias` / `destino_categorias` | Tipos de viagem e ligação N:N com os destinos (v3) | FK → destinos, categorias |
| `parceiros` | Programas afiliados e % de comissão (v3) | 1:N com ofertas |
| `ofertas` | Ofertas de parceiros por destino (v3) | FK → destinos, parceiros |
| `cliques_oferta` | Cliques em "Ver oferta" (v3) | FK → usuarios, ofertas (cascade) |
| `assinaturas` | Histórico do plano Premium (v3) | FK → usuarios (cascade) |
| `anuncios` / `impressoes_anuncio` | Anúncios patrocinados segmentados e suas exibições/cliques (v3) | FK → destinos, usuarios (cascade) |

O SQL completo de criação está em [`lib/data/schema.dart`](../lib/data/schema.dart).

## Onde está cada operação (CRUD)

| Tabela | Create | Read | Update | Delete |
|---|---|---|---|---|
| `usuarios` | Cadastro | Login, Home, Perfil | Perfil (dados e **alterar senha**) | Perfil → Excluir conta |
| `usuario_estilos` | Cadastro | Perfil | Perfil (troca de estilos) | Cascata ao excluir conta |
| `viagens` | Planejar esta viagem | Home, Minhas Viagens, Viagem | Editar viagem | Minhas Viagens, Viagem |
| `roteiro_itens` | + Atividade / cópia do roteiro sugerido | Tela da viagem | Editar atividade, marcar feita | Lixeira da atividade |
| `favoritos` | ♥ no destino | Tela **Favoritos**, ♥ preenchido | — | ♥ de novo |
| `buscas` | Encontrar meu match | Preenche o questionário | — | Cascata ao excluir conta |
| `ofertas` / `parceiros` | Migração v3 (dados iniciais) | Tela do destino (Reserve com parceiros) | — | — |
| `cliques_oferta` | Ver oferta | Visão `vw_cliques_por_parceiro` | — | Cascata ao excluir conta |
| `assinaturas` | Assinar Premium (mensal/anual) | Visão `vw_assinaturas_ativas` | Voltar ao Grátis (cancelada) | Cascata ao excluir conta |

## Arquivos do código

| Arquivo | Conteúdo |
|---|---|
| `lib/data/schema.dart` | `CREATE TABLE` das 10 tabelas da versão 1, dados iniciais (8 destinos) e as migrações v2 e v3 |
| `lib/data/seed_v3.dart` | Dados da versão 3: 12 novos destinos, região/época, categorias, parceiros e anúncios patrocinados |
| `lib/data/oferta_repository.dart` | Ofertas de parceiros, cliques e relatório de afiliados |
| `lib/data/anuncio_repository.dart` | Anúncio patrocinado mais relevante para o destino e registro de exibições/cliques |
| `lib/data/plano_repository.dart` | Plano Grátis/Premium, limite de viagens e histórico de assinaturas |
| `lib/data/database_helper.dart` | Abre o banco, ativa as chaves estrangeiras, cria tabelas e dados |
| `lib/data/usuario_repository.dart` | CRUD de usuários e estilos, hash da senha e alterar senha |
| `lib/data/viagem_repository.dart` | CRUD de viagens e itens do roteiro |
| `lib/data/destino_repository.dart` | Destinos, cálculo do Travel Match, buscas e favoritos (incluindo a lista de favoritos) |
| `lib/data/session.dart` | Sessão com SharedPreferences |
| `lib/data/db_factory_web.dart` / `db_factory_stub.dart` | Escolhe o SQLite do navegador (web) ou o nativo (Android) |
| `test/banco/` | 48 testes do banco em memória: CRUD, cascata, restrições, favoritos, buscas, senha, perfil, sessão, planos, assinaturas, ofertas e migrações |

## Ver os dados no celular virtual

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb shell "run-as br.pucminas.tripwise sqlite3 databases/tripwise.db '.tables'"
& $adb shell "run-as br.pucminas.tripwise sqlite3 databases/tripwise.db 'SELECT * FROM viagens;'"
```

Mais detalhes no **[Manual de demonstração](DEMONSTRACAO.md#4-provar-que-os-dados-estão-gravados)**.


## Versão 2 do banco: plano do usuário

A versão 2 acrescenta a coluna `plano` na tabela `usuarios`:

| Coluna | Tipo | Restrições |
|---|---|---|
| `plano` | TEXT | obrigatório, padrão `'gratis'`, `CHECK (plano IN ('gratis', 'premium'))` |

- **Migração:** `DatabaseHelper._migrar` aplica `migracaoV2` (em `schema.dart`) no `onUpgrade`. Bancos novos passam pelo mesmo caminho: criam o esquema da versão 1 e aplicam a migração.
- **Regra do plano Grátis:** até 3 viagens salvas ao mesmo tempo (`PlanoRepository.podeSalvarViagem`). O plano Premium não tem limite e não vê o banner de anúncios.
- **A assinatura é simulada:** a tela de planos só grava o plano no banco, sem cobrança real.

## Versão 3 do banco: catálogo e monetização (Sprint 5)

A versão 3 (`migracaoV3` em `schema.dart`, aplicada por `DatabaseHelper._migrarV3`) deixa o catálogo mais rico e guarda os dados de monetização. São **18 tabelas** e **2 visões**.

| Tabela / visão | O que guarda |
|---|---|
| `categorias` + `destino_categorias` | Tipos de viagem normalizados (N:N), com a ordem de exibição. A coluna antiga `destinos.categorias` fica só por compatibilidade, porque o SQLite de Androids antigos não apaga colunas |
| `destinos` (+ `regiao`, `melhor_epoca`) | Catálogo de **20 destinos** (eram 8), com região e melhor época |
| `parceiros` | Programas afiliados: tipo (`hospedagem`, `passeio`, `transporte`, `seguro`) e % de comissão (`CHECK 0–100`) |
| `ofertas` | Oferta por destino e parceiro: preço "a partir de" (`CHECK >= 0`), unidade e link de afiliado |
| `cliques_oferta` | Cada clique em "Ver oferta" (usuário, oferta, data), base para a comissão |
| `assinaturas` | Histórico do Premium: mensal/anual, valor, `ativa`/`cancelada`, início e fim |
| `anuncios` | Anúncios patrocinados segmentados por destino ou por tipo de viagem (`CHECK`: pelo menos um dos dois) |
| `impressoes_anuncio` | Cada exibição e clique em anúncio patrocinado (base da cobrança do anunciante) |
| `vw_cliques_por_parceiro` | Visão: cliques por parceiro e comissão |
| `vw_assinaturas_ativas` | Visão: assinantes ativos e receita mensal recorrente |

- **Índices novos:** `custos_destino`, `roteiro_modelo`, `buscas`, `favoritos`, `destino_categorias`, `ofertas`, `cliques_oferta`, `assinaturas` e `anuncios` (destino e categoria).
- **Migração:** quem tem o app na versão 1 ou 2 é atualizado sem perder dados; os novos destinos e ofertas são inseridos na hora. Testado em `test/banco/banco_v3_test.dart` e `test/banco/plano_test.dart`.
- **Repositórios:** `OfertaRepository` (ofertas, cliques e relatório) e `PlanoRepository.definir` (que agora também grava o histórico em `assinaturas`).
