# TDG-04 — Registro da separação operacional do Edge

- **Data do inventário:** 2026-12-16
- **Status:** TDG-04.01 encerrada documentalmente; decisão APPROVED e implementação PENDING VALIDATION; branch documental `docs/tdg04-separacao-operacional-edge` criada a partir da `community` remota `43b393fa4dca845c9ac76b562158cedc13a48c9d`; patch arquitetural aplicado no commit `2c19b59fba214ecf0d123f5659049d8a66d2d3ad`; formalização GOV-04 registrada em commit documental separado; PR para `community` aguardando revisão e merge pelo fluxo institucional; sincronização institucional em PENDING_SYNC até o merge documental
- **Decisão:** separação operacional do VEREDAS-Edge aprovada definitivamente por Wellington Carvalho em 16/12/2026
- **ADR aprovada:** `VEREDAS-HUB-ADR-0003` em docs/arquitetura/adr-0003-separacao-operacional-veredas-edge.md
- **Identificação institucional aprovada:** `VEREDAS-HUB-ADR-XXXX`, `VEREDAS-CORE-ADR-XXXX`, `VEREDAS-PWA-ADR-XXXX` e `VEREDAS-EDGE-ADR-XXXX`, com sequência numérica própria por repositório e sem renumerar ADRs históricas.
- **Disponibilidade da VEREDAS-HUB-ADR-0003 no Hub:** confirmada em leitura. Não há VEREDAS-HUB-ADR-0003 nas árvores remotas `community`, `integration` ou `main` do Hub; em `community` e `integration` consta apenas `docs/arquitetura/adr-0002-monitoramento-e-checklists.md` e na `main` não foi localizado arquivo ADR. Também não foi localizada ocorrência de `VEREDAS-HUB-ADR` na organização. Logo, `VEREDAS-HUB-ADR-0003` é a identificação definitiva aprovada.
- **Restrições respeitadas:** sem remoção de gitlinks, alteração funcional, Compose, workflows, Rulesets, permissões, fechamento de PRs, merge, promoção, deploy, acesso à VPS, bypass ou remoção temporária de checks. Push e PR documentais foram autorizados; o piloto TDG-04.02 no Edge é somente local, sem publicação remota.

## 1. Estado preservado

Branches protegidas consultadas em leitura:

| Repositório | community | integration | main |
|---|---|---|---|
| VEREDAS | 43b393fa | d0358c95 | 03a0135d |
| VEREDAS-Core | 91bc6828 | 318c70b5 | 43bdb2d0 |
| VEREDAS-PWA | f82a2273 | 17d9bf86 | ceb48fe2 |
| VEREDAS-Edge | 7972394b | ec1c64b5 | 33d288e6 |

Gitlinks do Hub:

| Branch do Hub | Core | Edge | PWA | Leitura |
|---|---|---|---|---|
| community | 776fea5b | ec1c64b5 | 17d9bf86 | apontam para integration dos componentes |
| integration | 776fea5b | ec1c64b5 | 17d9bf86 | mesma composição da community do Hub |
| main | da4a54bf | 7454a20a | db1ba9e1 | composição antiga, anterior às mains atuais dos componentes |

Revalidação em leitura nesta revisão final: os gitlinks do Hub permanecem os da tabela acima. Houve divergência em relação ao snapshot inicial apenas no Core, por avanço já registrado da correção GOV-04: `community` em 91bc6828 e `integration` em 318c70b5, diferindo da candidata anterior 776fea5b somente pelo workflow de governança, conforme a issue #45. A `main` do Core permanece em 43bdb2d0. Essa divergência não altera a decisão TDG-04, mas deve ser considerada na TDG-04.02 e no gate específico da dependência circular do Core.

Bloqueadores e PRs revalidados em leitura, sem fechamento ou alteração por esta frente: Core PR #45 aberto, ready, `integration` para `main`, head 318c70b5, BLOCKED, com `Issues vinculadas` falhando e `Origem e autoria da promoção` verde; VEREDAS PR #91 aberto BLOCKED; PR #92 aberto DIRTY; PR #93 aberto DIRTY, `community` para `main`; VEREDAS PR #95 aberto BLOCKED; PR #96 aberto BLOCKED. Divergência objetiva em relação ao snapshot anterior: o Core PR #48 consta MERGED em 2026-12-16T23:56:04Z, merge `c8c451c3350910817e6ee749ec94e2062f683448`. Esse merge não autoriza troca de contexto em Ruleset, remoção temporária de check obrigatório, bypass ou promoção.

Estado local revalidado: worktree original do Hub em branch feat/lote-85-consolidacao-core, HEAD 3e3a028379d1d6f0a13ead3713d38c9059e16e83, ahead 3 e behind 1 em relação ao upstream. Os três commits locais do lote #85 tocam somente gitlinks de Core/Edge e `deploy/core/Dockerfile.dockerignore`; o commit remoto atrás toca somente o gitlink do Core. Submódulos locais apontam para Core 48dc5c4f, Edge 7972394b e PWA f82a2273. A publicação documental usa worktree independente em `.worktrees/tdg04-separacao-operacional-edge`, sem contaminar o lote #85.

## 2. Inventário classificado de dependências do Edge

| Item | Evidência | Classificação | Impacto da separação |
|---|---|---|---|
| .gitmodules e gitlink VEREDAS-Edge | presente nas três branches protegidas do Hub | desenvolvimento; referência de compatibilidade | manter por ora; não é dependência de runtime central; remoção exige decisão futura |
| Checkout recursivo em homologacao.yml e validacao-main.yml | submodules: recursive nos workflows do Hub | desenvolvimento; CI | baixa o Edge mesmo construindo só o Core; revisar na TDG-04.04 para checkout mínimo ou justificativa explícita |
| deploy/core/Dockerfile | copia apenas VEREDAS-Core/apps/core-web | sem dependência do Edge | prova que o build central não precisa do Edge |
| deploy/core/compose.yaml | serviços core-web e db | sem dependência do Edge | instalação central já é independente no perfil de implantação |
| Makefile da raiz | up-all, down-all, status-all e logs-all incluem Edge | desenvolvimento; opcional | manter como conveniência integrada, mas documentar alvos centrais sem Edge |
| scripts/wsl-stacks.sh | opera Core e Edge; caminho /mnt/c/VEREDAS | desenvolvimento; parcialmente obsoleta | caminho não representa C:/SD/VEREDAS e exclui PWA; corrigir ou aposentar em etapa própria |
| Core docker-compose.yml | ollama, core-web, db, redis, mqtt, pgadmin; sem Edge | sem dependência obrigatória | Core de desenvolvimento sobe sem Edge, embora inclua serviços auxiliares a revisar |
| Core SyncController e sync_event | POST /api/v1/sync, idempotência por eventId | opcional; contrato de integração | manter como fronteira versionada; ausência de Edge não pode bloquear funções centrais |
| Core dispositivos-edge | cadastro/estrutura de dispositivos no admin | opcional; compatibilidade | deve funcionar vazio e não exigir dispositivo ativo para operação central |
| Core PwaContextController | strategy edge-first-web-fallback e URL localhost:9080 | opcional; compatibilidade; risco de configuração | parametrizar endpoints e testar fallback sem Edge |
| PWA context-resolver | tenta http://localhost:9080/api/v1/context e cai para Core | opcional | comportamento correto em princípio; endpoints fixos são de desenvolvimento e precisam configuração por ambiente |
| Edge docker-compose.yml | local-api, edge-admin, mqtt; CORE_SYNC_URL para host.docker.internal:8000/api/v1/sync | obrigatória para sincronização; opcional para operação offline | Edge depende do Core para reconciliação, não para executar localmente após carga válida |
| Contrato sync-event.schema.json | duplicado em Core e Edge, campos eventId, event, edgeId, occurredAt, payload | contrato; compatibilidade | definir dono, versão e fonte canônica; evitar divergência entre cópias |
| Testes Core PwaContextControllerTest | afirma edge-first, prioridade edge/web e localhost:9080 | testes; compatibilidade | atualizar para cobrir ausência de Edge e configuração, sem fixar localhost como regra de produção |
| Testes integrados e cenários | docs/cenarios-teste e matrizes assumem Core e Edge ativos | testes; documentação | separar cenários centrais, embarcados e integrados opcionais |
| Manuais e matriz de implantação | portas e subida conjunta Core/Edge/PWA | documentação | revisar para instalação central independente e instalação embarcada própria |
| AGENTS, copilot-instructions e skills de stack/sync | tratam três stacks e sincronização Edge-Core | desenvolvimento; documentação | atualizar fronteiras sem duplicar regras globais |
| SD-Knowledge products/repositories | registra apenas VEREDAS Hub | documentação institucional; lacuna | propor registro dos quatro repositórios e das duas frentes, sem edição remota nesta etapa |
| GPT_SOURCE e Source Pack | derivados em GPT_SOURCE_PACKS no Drive, conforme SD-Knowledge | documentação derivada; PENDING_SYNC | preparar sincronização após aprovação; nunca tratar como MASTER |
| Acervo Institucional | MASTER funcional/institucional no Drive | documentação institucional; PENDING_SYNC | preparar pacote de atualização respeitando estrutura existente |

Conclusão do inventário: não foi encontrada dependência obrigatória de runtime ou build do produto central em relação ao Edge. As dependências reais são de desenvolvimento, CI por checkout recursivo, contratos opcionais de integração, testes/documentação e referências de compatibilidade. A dependência forte é inversa e parcial: o Edge depende do Core para carga, sincronização e reconciliação, mas deve operar offline entre sincronizações.

## 3. Matriz de responsabilidades

| Repositório | Frente | Responsabilidades | Não deve assumir |
|---|---|---|---|
| VEREDAS Hub | central e governança compartilhada | decisões transversais, documentação, composição compatível, contratos, registro TDG, CI/CD central orquestrado | runtime embarcado, hardware, dependência obrigatória do Edge |
| VEREDAS-Core | central | API, admin, cadastros mestres, regras centrais, PostgreSQL, sincronização recebida, compatibilidade de dispositivos | execução offline em veículo, drivers de hardware, distribuição embarcada |
| VEREDAS-PWA | central | canais web/PWA, experiência do usuário, fallback central, consumo opcional de contexto Edge | ser a única interface do Edge ou exigir Edge local para funções centrais |
| VEREDAS-Edge | embarcada | local-api, SQLite/outbox, MQTT local, sensores, RFID/NFC/GPS, gateway, firmware, operação offline, sincronização cliente | cadastros mestres, regras centrais, deploy do Hub/Core/PWA |

## 4. Matriz CI/CD atual e alvo

| Frente | Estado atual observado | Alvo TDG-04 |
|---|---|---|
| Governança | workflow governanca-promocoes.yml nos quatro repositórios; Edge community tem implementação agregada e testes; demais branches/repos ainda usam legado inline | TDG-04.02 padroniza correção com Edge como piloto, sem mudar nomes de checks nem Rulesets sem autorização |
| CI componentes | Core e PWA sem workflow próprio de CI além de governança; Edge tem testes de governança, sem CI de produto completo | TDG-04.03 cria CI por componente com testes, build e contratos |
| CI central | Hub constrói e valida Core com PostgreSQL em homologação e validação da main; checkout recursivo baixa todos os submódulos | TDG-04.04 valida Hub/Core/PWA sem depender de artefatos do Edge e com checkout mínimo justificado |
| CD central | push em integration do Hub pode publicar Core no iContainer se habilitado; main é referência oficial e distribuição municipal é independente/manual | TDG-04.05 formaliza CD central, manifesto, rollback e distribuição municipal |
| CI/CD embarcado | sem pipeline próprio de build, instalação, homologação de hardware ou distribuição | TDG-04.06 cria build por arquitetura, pacote instalável, matriz de dispositivos, homologação e distribuição independente; OTA opcional |
| Certificação | bloqueadores P0 e GOV-04 abertos; sem certificação integral | TDG-04.07 certifica governança, produto central, produto embarcado e compatibilidade entre versões |

## 5. Roadmap reconciliado

| Etapa | Escopo | Observação de reconciliação |
|---|---|---|
| TDG-04.01 | inventário e diagnóstico | inclui diagnóstico GOV-04/TDG-04.01 anterior e este inventário da separação do Edge |
| TDG-04.02 | contenção e correção da governança | Edge é o primeiro piloto; fechamento de PRs experimentais e janela do Core exigem autorizações separadas |
| TDG-04.03 | CI dos componentes | Core, PWA e Edge com CI próprios e contratos testáveis |
| TDG-04.04 | CI do produto central | Hub/Core/PWA sem dependência de artefatos do Edge |
| TDG-04.05 | CD do produto central | homologação, manifesto, rollback e distribuição municipal independente |
| TDG-04.06 | CI/CD do produto embarcado | build, instalação, homologação por dispositivo/arquitetura e distribuição do Edge |
| TDG-04.07 | certificação e distribuição oficial | critérios de aceite, compatibilidade e liberação oficial das duas frentes |

Não foi localizado registro TDG-04 versionado anterior no código; a busca de issues retornou a issue central #45. Este arquivo passa a ser o registro local preparado para revisão.

## 6. Documentos a atualizar e destinos institucionais

Atualizações locais preparadas ou a preparar nesta etapa, sem publicação remota:

- VEREDAS-HUB-ADR-0003 da separação operacional do Edge.
- Este registro TDG-04.
- README do Hub: duas frentes, instalação central sem Edge e Edge como produto embarcado independente.
- docs/arquitetura-geral.md: fronteiras, contratos e compatibilidade.
- docs/operacao.md: operação central, embarcada e integrada opcional.
- docs/governanca-publicacao.md: distribuição central e embarcada independentes, preservando a modificação local pré-existente sobre MQ-10.
- docs/cenarios-teste.md e matrizes: separar cenários centrais, embarcados e integrados.
- Registrar evidências sanitizadas e PENDING_SYNC na issue de trabalho. Para notas locais, consultar [MEMORY.md](../MEMORY.md).

Destinos institucionais a atualizar após aprovação, sem escrita remota nesta etapa:

- Acervo Institucional no Drive: decisão, arquitetura, responsabilidades, roadmap e política de distribuição.
- GPT_SOURCE_VEREDAS e GPT_SOURCE_PACKS: resumo derivado da decisão, matrizes e roadmap, com referência aos MASTERs.
- SD-Knowledge: products.yaml, repositories.yaml, knowledge.yaml e Skill veredas, se aprovados pelo processo SDKA.
- Issue central VEREDAS#45: comentário de evidência TDG-04 somente com autorização de publicação.
- Issue VEREDAS#6: aprovação de ADRs e sincronização GPT_SOURCE/Acervo.

## 7. Impactos técnicos identificados

- CI central baixa o Edge sem necessidade funcional; isso aumenta tempo, superfície de falha e ambiguidade de composição.
- Gitlinks do Hub não representam uma única etapa dos componentes; compatibilidade precisa de manifesto explícito.
- Endpoints localhost fixos no PWA/Core são adequados ao desenvolvimento, não a ambientes municipais ou embarcados reais.
- Contrato de sincronização duplicado pode divergir; autenticação de dispositivo, payload divergente em reenvio, concorrência e reconciliação continuam lacunas conhecidas.
- Cadastro de dispositivos Edge no Core precisa ser opcional e não bloquear operação central vazia.
- Documentação e cenários que exigem Edge ativo podem reprovar indevidamente a instalação central.
- Edge ainda não tem CI/CD de produto, matriz de hardware, pacote instalável ou processo de distribuição próprio.
- Skill veredas existe no SD-Knowledge local, mas os AGENTS mandam resolver ativação pelo índice; tratar como lacuna até confirmação de ativação revisada.

## 8. Issues propostas

Não criar sem autorização. Propostas para triagem dos Guardiões:

1. TDG-04.02 — contenção dos PRs experimentais e correção da governança com piloto no Edge.
2. Contratos versionados Edge-Core e Edge-PWA, com schema canônico, simulador e fixtures.
3. CI central sem checkout ou artefatos do Edge e smoke test de instalação central independente.
4. Configuração de endpoints PWA/Core sem localhost fixo e testes de fallback sem Edge.
5. Core: dispositivos Edge opcionais, registro de versões compatíveis e segurança da sincronização.
6. Edge: CI de produto, pacote instalável, matriz Raspberry Pi/ESP32 e homologação de hardware.
7. Política futura de gitlinks: manter como compatibilidade ou remover com migração planejada.
8. SD-Knowledge, Acervo e GPT_SOURCE: sincronização institucional da decisão e das matrizes.
9. Manuais e cenários: separar operação central, embarcada e integrada opcional.

## 9. Riscos e critérios de aceite

Riscos principais: confundir compatibilidade com dependência; quebrar promoções ao mexer em gitlinks; publicar documentação antes da revisão; sincronizar GPT_SOURCE como se fosse MASTER; introduzir CI/CD embarcado sem matriz de hardware; manter endpoints de desenvolvimento em produção; e misturar esta preparação documental com o lote 85 ou com os bloqueadores P0.

Critérios de aceite desta etapa documental:

- ADR e registro TDG-04 revisados localmente.
- Inventário classificado sem remoção automática de submódulos ou gitlinks.
- Matrizes de responsabilidades e CI/CD aprovadas.
- Roadmap TDG-04.01 a TDG-04.07 reconciliado.
- Lista de documentos institucionais e PENDING_SYNC registrada.
- Nenhuma alteração funcional ou remota executada.
- Próxima ação autorizada separadamente antes de contenção, correção, publicação ou merge.

## 10. Revisão documental final

Foram revisados integralmente a VEREDAS-HUB-ADR-0003, este registro e os onze documentos alinhados: `README.md`, `deploy/core/README.md`, `docs/arquitetura-geral.md`, `docs/arquitetura/diretriz-plataforma-municipal.md`, `docs/cenarios-teste.md`, `docs/governanca-publicacao.md`, `docs/homologacao-icontainer.md`, `docs/manual-suporte-tecnico.md`, `docs/matriz-implantacao-tecnica.md`, `docs/matriz-teste-funcional.md` e `docs/operacao.md`.

Conclusões da revisão:

- Não há contradição com a decisão de separação operacional nem com as decisões anteriores preservadas, incluindo o gate pós-MQ-10.05C PARTIAL e a não implementação da MQ-10.05D.
- CI de componente, CI de produto central e CI/CD embarcado estão separados. O Edge é opcional na implantação central e o CI/CD embarcado é independente.
- A governança GitHub permanece comum aos quatro repositórios, com GitHub Free e repositórios públicos, sem aplicação paralela de governança.
- A autonomia municipal de implantação está preservada: cada instância autorizada escolhe versão aprovada, janela, credenciais, CI/CD e retorno; adotar o Edge é decisão separada.
- Capacidades previstas ou candidatas não são apresentadas como homologadas. Hardware, firmware, RFID, NFC, GPS, sensores e OTA exigem matriz de homologação com dispositivo, arquitetura, versão e evidências; OTA não é obrigatória no MVP embarcado.
- Duplicidades residuais são apenas referências cruzadas intencionais para a ADR e para este registro, sem repetir a decisão normativa em cada documento.
- Correções pontuais concluídas antes do patch final: referências textuais uniformizadas para `VEREDAS-HUB-ADR-0003`, itens legados das matrizes ajustados para não exigir health/status do Edge na frente central e texto de governança corrigido para não apresentar dispositivos previstos como homologados nem exigir checkout do Edge no CI do produto central.

## 11. Isolamento das alterações e preservação do lote #85

Inventário local da worktree `feat/lote-85-consolidacao-core`:

| Grupo | Itens | Tratamento |
|---|---|---|
| Modificados TDG-04.01 | 11 documentos listados na seção 10 | entram no patch documental isolado |
| Novos TDG-04.01 | `docs/arquitetura/adr-0003-separacao-operacional-veredas-edge.md` e `docs/tdg-04-registro-separacao-edge.md` | entram no patch documental isolado |
| Sobreposição | `docs/governanca-publicacao.md` contém hunks TDG-04.01 e a seção pré-existente `Governança GitHub, checks e Merge Queue` | somente os hunks TDG-04.01 entram no patch; a seção MQ-10 pré-existente fica fora e é preservada na worktree |
| Lote #85 commitado localmente | 3 commits ahead tocando gitlinks Core/Edge e `deploy/core/Dockerfile.dockerignore` | fora do patch; nenhuma operação destrutiva autorizada |
| Divergência upstream | behind 1, commit remoto tocando somente gitlink do Core | fora do patch; reconciliação do lote #85 é etapa própria |
| Não rastreados alheios | `.continue/`, `.memory/`, `.worktrees/`, `scripts/baixar-backup-marizopolis.ps1`, `tatus --short` e script temporário dentro do submódulo Core | fora do patch; não apagar, mover ou versionar nesta etapa |

Evidência de preservação: HEAD local 3e3a028379d1d6f0a13ead3713d38c9059e16e83; gitlinks locais Core 48dc5c4f, Edge 7972394b e PWA f82a2273; blob de `deploy/core/Dockerfile.dockerignore` em 1fc4ee224dad7bbb3df262ef17d626d7c4039b76. Os blobs-base dos onze documentos modificados conferem com a `community` remota do Hub, o que permite preparar patch aplicável sobre `community` 43b393fa sem carregar o lote #85.

Branch documental criada: `docs/tdg04-separacao-operacional-edge`, em worktree independente a partir da `community` remota `43b393fa4dca845c9ac76b562158cedc13a48c9d`. O patch `.memory/tdg-04-01-documental.patch`, com 82.791 bytes e SHA-256 `77B8851A5DF940080C67026E44A5057F1083ED7C3C7B50D5E77A7421CCDE569C`, foi recalculado, verificado com `git apply --check`, aplicado sem conflito e commitado como `2c19b59fba214ecf0d123f5659049d8a66d2d3ad`, com exatamente 13 arquivos documentais, 472 inserções e 78 deleções. A formalização GOV-04 e a atualização de status são commit documental separado. Não foi executado reset, stash, checkout destrutivo, clean ou rebase. Push da branch e abertura do PR para `community` estão autorizados; merge não está autorizado.

## 12. Matriz de sincronização institucional

A sincronização institucional está autorizada de forma condicionada e permanece em **PENDING_SYNC** enquanto o PR documental estiver aberto. Somente após aprovação e merge efetivo pelo responsável autorizado, sincronizar nesta ordem, respeitando a estrutura de cada destino. A autorização de sincronização não constitui autorização de merge:

| Destino | Natureza | Conteúdo a sincronizar | Observação |
|---|---|---|---|
| Acervo Institucional do Sertão Digital | referência documental institucional | decisão de separação, VEREDAS-HUB-ADR-0003, responsabilidades, roadmap TDG-04, política de distribuição e autonomia municipal | atualizar sem criar cópia concorrente; registrar baseline e data |
| GPT_SOURCE_VEREDAS | fonte derivada sincronizada | resumo da decisão, matrizes e ponteiros para ADR, registro TDG-04 e Acervo | nunca tratar como MASTER |
| GPT_SOURCE_PACKS | fonte derivada sincronizada | pacote derivado correspondente ao GPT_SOURCE_VEREDAS | sincronizar somente após o Acervo e o GPT_SOURCE |
| SD-Knowledge | conhecimento institucional | proposta para `products.yaml`, `repositories.yaml`, `knowledge.yaml` e Skill `veredas`: quatro repositórios, duas frentes e governança compartilhada | depende do processo SDKA; Skill permanece conforme índice vigente |
| Issue central VEREDAS#45 | evidência e rastreabilidade | comentário com decisão, ADR, inventário, isolamento, matriz GOV-04-T01–T14 formalizada e próximos gates | comentário autorizado nesta etapa; sincronização posterior somente após o merge documental |
| Issue VEREDAS#6 | aprovação de ADRs e sincronização | aprovação definitiva da VEREDAS-HUB-ADR-0003, padronização institucional de identificadores, sequência independente por repositório, referência ao PR documental e PENDING_SYNC de Acervo/GPT_SOURCE | comentário autorizado nesta etapa; sincronização posterior somente após o merge documental |

## 13. Preparação da TDG-04.02 e relatório P0 recuperado

O relatório de contenção e diagnóstico P0 recuperado é o registro GOV-04 na issue central #45. Síntese fiel: promoção legítima `integration` para `main` do Core foi bloqueada porque o workflow vigente na `main` usava REST 2026-03-10, versão que removeu `merge_commit_sha`; a correção mínima validada fixa REST 2022-11-28 somente na consulta de proveniência. A correção foi integrada em `community` e `integration` do Core, mas a `main` ainda executa o validador legado, criando dependência circular de adoção. Revalidação em leitura: Core `community` 91bc6828, `integration` 318c70b5 e `main` 43bdb2d0; a comparação da candidata anterior 776fea5b para 318c70b5 confirma diferença restrita a `.github/workflows/governanca-promocoes.yml`. O Core PR #48 consta MERGED em 2026-12-16T23:56:04Z, merge `c8c451c3350910817e6ee749ec94e2062f683448`, mas isso não encerra a dependência circular nem autoriza remoção temporária de checks obrigatórios, troca de contexto em Ruleset, bypass, merge ou promoção.

Arquitetura mínima preservada para a TDG-04.02:

- recursos nativos do GitHub;
- quatro cópias equivalentes da governança, uma em cada repositório oficial;
- Edge como primeiro piloto;
- validação agregada por SHA, sem reaproveitar check de outro PR ou contexto;
- proveniência determinística da promoção anterior e continuidade da issue de publicação;
- permissões mínimas e diagnóstico sanitizado, sem tokens ou segredos;
- testes positivos e negativos antes de qualquer adoção;
- sem workflow reutilizável, sem Merge Queue e sem publicador personalizado nesta rodada;
- sem aplicação paralela de governança e sem remoção temporária de checks obrigatórios.

Plano executável proposto, dependente de autorizações separadas por etapa:

1. Executar a matriz GOV-04-T01 a GOV-04-T14 formalizada abaixo, começando pelos testes locais do piloto no Edge; não declarar conformidade real no GitHub apenas por testes locais, simulações ou evidências de outro repositório.
2. Congelar inventário somente leitura dos quatro repositórios: branches, Rulesets, policies Actions, workflows vigentes por branch, PRs experimentais e checks obrigatórios.
3. Preparar no Edge, como piloto, a cópia equivalente da governança e sua suíte positiva/negativa, sem alterar Rulesets ou nomes de checks.
4. Validar localmente e em PR para `community` do Edge, com diagnóstico sanitizado e evidências por SHA.
5. Promover pelo fluxo nativo `community` para `integration` e `integration` para `main` somente com aprovações e autorizações próprias, revalidando árvore, checks e proveniência em cada etapa.
6. Replicar a cópia equivalente para Hub, Core e PWA em etapas separadas, sem reutilizar evidência de outro repositório como prova local.
7. Tratar a dependência circular do Core em Technical Decision Gate específico, separado da TDG-04.02 e da publicação documental.
8. Encerrar com relatório de contenção atualizado, riscos residuais e decisão explícita sobre PRs experimentais, sem fechamento automático.

### Matriz GOV-04-T01 a GOV-04-T14 — formalização aprovada

A matriz abaixo foi recuperada das discussões institucionais anteriores e formalmente aprovada por Wellington Carvalho em 16/12/2026 para incorporação a este registro. Todos os testes iniciam como **NOT EXECUTED**. Para cada execução, registrar obrigatoriamente: identificador, cenário, pré-condições, repositório, tipo de teste, branches, PRs envolvidos quando aplicável, SHA, resultado esperado, resultado observado, evidência, data, limitações e classificação. Classificações permitidas: NOT EXECUTED, PASS, FAIL, PARTIAL, BLOCKED e NOT APPLICABLE mediante justificativa. Distinguir testes unitários, simulações locais, integração e execução real no GitHub; um teste local aprovado não comprova automaticamente a eficácia do Ruleset remoto. Não declarar GOV-04 encerrado antes da validação real.

| ID | Cenário | Resultado esperado | Classificação inicial | Evidência e limitações |
|---|---|---|---|---|
| GOV-04-T01 | Promoção legítima com PR anterior mesclado e publicação correspondente. | PASS. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T02 | Promoção sem PR anterior correspondente. | Bloqueio. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T03 | PR anterior existente, porém não mesclado. | Bloqueio. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T04 | Issue de publicação divergente entre as promoções. | Bloqueio. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T05 | Origem ou destino incompatível com o fluxo institucional. | Bloqueio. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T06 | SHA da candidata divergente do merge anterior. | Bloqueio. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T07 | Múltiplos PRs associados ao SHA, porém somente um satisfaz integralmente os critérios de proveniência. | PASS. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T08 | Múltiplas promoções anteriores elegíveis, produzindo proveniência ambígua. | Bloqueio. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T09 | API indisponível, resposta inválida ou inconclusiva. | Bloqueio fail-closed, com diagnóstico sanitizado. | NOT EXECUTED | Evidência completa pendente, sem exposição de segredos. |
| GOV-04-T10 | Reexecução após inconsistência temporária da API. | Resultado coerente com o estado efetivamente validado, sem aceitar evidências obsoletas. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T11 | Alteração relevante do PR após validação. | Revalidação obrigatória. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T12 | Reutilização indevida de check de outro PR, destino ou contexto. | Impedir que o sucesso de um contexto autorize uma promoção inválida. | NOT EXECUTED | Evidência completa pendente. |
| GOV-04-T13 | Promoção legítima com ancestralidade divergente e sem conflitos. | Decisão conforme a política efetiva de integração, sem considerar a divergência isoladamente como violação de proveniência. A aprovação de proveniência não substitui a validação técnica da árvore resultante do merge. | NOT EXECUTED | Evidência completa pendente, incluindo validação da árvore resultante quando aplicável. |
| GOV-04-T14 | Promoção da própria correção de governança. | Processo seguro, rastreável e auditável, preservando as proteções institucionais. Este teste não autoriza bypass ou remoção de checks. | NOT EXECUTED | Evidência completa pendente; execução real depende de autorizações separadas. |

## 14. Autorizações utilizadas, pendentes e riscos residuais

Autorizações expressas de Wellington Carvalho em 16/12/2026 utilizadas nesta execução:

- aprovação definitiva da VEREDAS-HUB-ADR-0003 e padronização institucional dos identificadores das ADRs;
- formalização da matriz GOV-04-T01–T14;
- criação de branch documental independente, aplicação do patch isolado, commit, push e abertura de PR documental para `community`;
- atualização das issues VEREDAS#45 e VEREDAS#6;
- sincronização institucional somente após aprovação e merge documental;
- implementação local do piloto TDG-04.02 no Edge e execução dos testes locais correspondentes.

Autorizações ainda necessárias:

- merge do PR documental e qualquer promoção entre branches;
- alteração de Rulesets, Branch Protection, permissões, políticas de Actions, equipes ou checks obrigatórios;
- bypass administrativo ou remoção temporária de checks;
- publicação remota do piloto Edge, abertura de PR remoto do piloto ou adoção nas branches protegidas;
- decisão e execução, em Technical Decision Gate específico, da resolução da dependência circular do Core;
- deploy, acesso à VPS ou qualquer alteração funcional fora do escopo documental e do piloto local autorizado.

Riscos residuais: contaminar o lote #85 se a worktree documental não permanecer isolada; incluir a seção MQ-10 pré-existente no PR documental; declarar conformidade GOV-04 apenas por testes locais; confundir capacidade prevista com homologada; sincronizar fonte derivada como se fosse MASTER ou antes do merge documental; tratar o merge do Core PR #48 como autorização para alterar Ruleset, remover check obrigatório, promover branches ou encerrar a dependência circular; e reutilizar evidência ou check de outro PR, SHA, destino, contexto ou repositório como prova local.

## 15. Resultado GO / NO-GO

**GO** para publicação documental por branch e PR para `community`, sem merge nesta etapa. **GO** para implementação e testes locais do piloto TDG-04.02 no Edge, sem publicação remota. **NO-GO** para merge, promoção, alteração de Rulesets ou checks, bypass, publicação remota do piloto Edge, deploy, acesso à VPS e sincronização institucional antes do merge documental. A matriz GOV-04 está formalizada, mas permanece **NOT EXECUTED** até a produção das evidências correspondentes; GOV-04 não está encerrado.

## 16. Próxima ação recomendada

Commitar separadamente esta formalização GOV-04, publicar a branch documental, abrir o PR para `community`, atualizar as issues #45 e #6 sem duplicidade, reconciliar o Core somente em leitura, preparar a worktree local isolada do Edge para o piloto TDG-04.02, executar os testes locais, consolidar evidências e registrar a passagem de contexto conforme [MEMORY.md](../MEMORY.md). Manter PENDING_SYNC até confirmação do merge documental e aguardar nova autorização antes de merge, promoção, publicação remota do piloto ou modificação de proteções.
