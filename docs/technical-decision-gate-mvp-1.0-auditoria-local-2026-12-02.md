# VEREDAS — Auditoria local do Technical Decision Gate MVP 1.0

**Data da auditoria:** 2026-12-02  
**Escopo:** leitura estática, validação operacional local e testes não destrutivos  
**Parecer:** **BLOQUEADO** para aprovação do Technical Decision Gate e ativação da Skill VEREDAS  
**Alterações de produto:** nenhuma. Este arquivo é o relatório solicitado; nenhum código, banco, volume ou ponteiro de submódulo foi alterado durante a auditoria.

## 1. Resumo executivo

O workspace tem quatro repositórios/submódulos e três stacks Docker independentes. No ambiente auditado, Core, Edge e PWA estavam ativos; os probes HTTP básicos responderam 200, o Edge conseguiu consultar o health endpoint do Core pela rede interna, os Compose files validaram e os testes unitários isolados executados passaram.

Isso comprova **ambiente de desenvolvimento inicializado e conectividade básica**, não comprova os fluxos do MVP 1.0. O Core ainda tem perfis globais e campos textuais para veículo/motorista; não foram encontrados os modelos de organização, instalação compartilhada, frota, escala, sessão, identificação, dispositivo ou evidência propostos. A PWA apresenta contexto e ações estáticas; o Edge implementa armazenamento genérico de eventos, não reconciliação de operações de transporte.

Há bloqueadores independentes:

1. A especificação funcional MASTER no Drive não foi validada nesta sessão (**ACCESS_UNKNOWN**). O issue, o PR e a Skill inativa são referências técnicas, não substitutos dessa validação.
2. A idempotência atual não detecta o mesmo `eventId` com payload diferente e não foi demonstrada em corrida concorrente.
3. Autenticação de dispositivo, autorização por município/órgão e proteção de evidências não foram comprovadas.
4. O `.env` do Core e três arquivos SQLite do Core são rastreados pelo Git. O conteúdo dos bancos não foi aberto por privacidade; sua proveniência e sanitização precisam ser confirmadas antes de qualquer publicação.
5. O Compose do Core é de desenvolvimento e inclui defaults de desenvolvimento, dependência obrigatória do Ollama e pgAdmin publicado.
6. Foram reportadas **46 vulnerabilidades** durante o `npm ci` isolado do PWA, incluindo 4 críticas; não foi executado `npm audit` nem feita remediação.
7. `make` não está instalado no WSL; o wrapper WSL também aponta para `/mnt/c/VEREDAS`, enquanto este checkout está em `/mnt/c/SD/VEREDAS`.

O PR #5 está aberto e o documento de gate consultado está somente no commit do PR, não na branch local. O estado da Skill `veredas` continua `inactive` no índice SDKA mais recente consultado. Portanto, não há base para aprovar o gate, declarar funcionalidades do MVP implementadas ou ativar a Skill.

## 2. Governança e fontes consultadas

- [sertaodigitalorg/VEREDAS#2](https://github.com/sertaodigitalorg/VEREDAS/issues/2): aberto; registra o baseline municipal e os critérios pendentes de aceite.
- [sertaodigitalorg/VEREDAS#5](https://github.com/sertaodigitalorg/VEREDAS/pull/5): aberto, não merged; o documento avaliado está em [`docs/technical-decision-gate-mvp-1.0.md`](https://github.com/sertaodigitalorg/VEREDAS/blob/7bc4a9fbdd550c63404a6e54a51bedcab765fcc2/docs/technical-decision-gate-mvp-1.0.md), no SHA `7bc4a9fbdd550c63404a6e54a51bedcab765fcc2`.
- SDKA: `AGENTS.md`, `skills/sertaodigital-core/SKILL.md`, workflow de roteamento, `knowledge.yaml`, `products.yaml`, `repositories.yaml`, `docs/SOURCE_OF_TRUTH.md` e governança técnica foram consultados. A cópia local de SD-Knowledge estava em `f0875caeaca0f1124b2aef14abc63f430a3ee953`; a branch remota `main` avançara para `95bc992da9df9879888c1146a14ae03884feb1d6` em 2026-12-02. O manifesto e a Skill foram conferidos também no conteúdo remoto atual.
- O catálogo registra o produto VEREDAS como `active`, mas a entrada da Skill específica permanece `inactive`. Produto ativo no catálogo **não** significa Skill ativa.
- O documento de governança MASTER está em [SD-Knowledge `TECHNICAL_DECISION_GOVERNANCE.md`](https://github.com/sertaodigitalorg/SD-Knowledge/blob/main/docs/TECHNICAL_DECISION_GOVERNANCE.md); não há cópia desse arquivo no diretório `docs/` do workspace VEREDAS.
- A baseline funcional do Drive é referenciada no issue/PR e na Skill inativa, mas não foi lida diretamente nesta sessão. Estado de acesso: **ACCESS_UNKNOWN**, não `NOT_FOUND`.

Os quatro `AGENTS.md` de VEREDAS (workspace, Core, Edge e PWA) foram lidos. As instruções comuns exigem consultar a MASTER do domínio, distinguir requisito de implementação, usar dados sintéticos e preservar contratos.

## 3. Branches, commits e worktree

| Repositório | Branch/estado observado | HEAD |
|---|---|---|
| VEREDAS | `main`, alinhado a `origin/main` | `416f5a086af3e449a0cc6b08afe6a185d58d23e6` |
| VEREDAS-Core | detached no ponteiro do submódulo | `439cba6e4b48a17778a0f89de4ccfde5c07f19de` |
| VEREDAS-Edge | detached no ponteiro do submódulo | `3d6d11adce49df7842fdf8128188de35015e695a` |
| VEREDAS-PWA | detached no ponteiro do submódulo | `2d24a66da5d74d5fe107ba8622739bb18b9a610d` |
| SD-Knowledge local | `main` | `f0875caeaca0f1124b2aef14abc63f430a3ee953` |
| SD-Knowledge remoto consultado | `main` | `95bc992da9df9879888c1146a14ae03884feb1d6` |

Os três ponteiros locais dos submódulos coincidem com os commits registrados pelo workspace; não foram movidos. O único desvio de worktree pré-existente à auditoria foi [`.env`](../VEREDAS-Core/.env), dentro do Core: `POSTGRES_PORT` local está em `5432`, enquanto o valor versionado era `55432`. Essa alteração ocorreu na inicialização local anterior e não foi feita nesta auditoria. Ela aparece como `m VEREDAS-Core` no status do workspace. Edge e PWA estavam limpos.

O PR #5 não está checked out localmente; sua proposta foi lida pelo SHA remoto. Nenhuma branch foi criada para esta auditoria.

## 4. Inventário técnico verificado

### Workspace e operação

- O workspace referencia quatro repositórios: VEREDAS, Core, Edge e PWA. Os três componentes são submódulos com Compose independentes.
- Há Makefiles na raiz e nos três componentes, com targets `up-all`, `status`, `logs` e equivalentes.
- `make` não existe no Ubuntu WSL deste ambiente. Assim, os Make targets não puderam ser executados.
- Os arquivos de operação documentam `/mnt/c/VEREDAS`; o checkout efetivo está em `/mnt/c/SD/VEREDAS`. `scripts/wsl-stacks.sh` usa caminho absoluto `/mnt/c/VEREDAS` e opera apenas Core e Edge, não PWA. Esses caminhos não representam este checkout.

### Core

- Symfony 8/PHP >=8.4, Doctrine ORM 3.5, PostgreSQL 16, Redis, MQTT, pgAdmin e Ollama; administração real observada usa Twig/Bootstrap. Consulte [composer.json](../VEREDAS-Core/apps/core-web/composer.json), [docker-compose.yml](../VEREDAS-Core/docker-compose.yml) e [README do Core](../VEREDAS-Core/README.md).
- O README raiz descreve “Angular admin”, divergindo do código e README do Core: o admin observado é Twig; Angular está no repositório PWA.
- Há entidades de Educação e Saúde. `SchoolLine` mantém `defaultVehicle` e `primaryDriver` como texto; `SanitaryTransport` mantém `vehicle` como texto. `User` armazena roles sem escopo organizacional. Referências: [SchoolLine](../VEREDAS-Core/apps/core-web/src/Entity/Education/SchoolLine.php), [SanitaryTransport](../VEREDAS-Core/apps/core-web/src/Entity/Health/SanitaryTransport.php) e [User](../VEREDAS-Core/apps/core-web/src/Entity/User.php).
- A API expõe health, contexto PWA e ingestão inicial de sync. O `SyncController` persiste o envelope em `sync_event`; não foi observado processamento do evento para atualizar um agregado de negócio.
- Não foram encontrados ADRs de produto nem migrações versionadas nos caminhos de aplicação inspecionados. O `composer.json` não declara Doctrine Migrations. O Makefile oferece `schema-update` com `doctrine:schema:update --force`; esse target não foi executado.

### Edge

- Node >=22.17, API local e MQTT; SQLite embutido com `journal_mode=WAL`, `foreign_keys=ON`, tabela `sync_outbox`, telemetria e `event_id` único. Consulte [local-store.js](../VEREDAS-Edge/apps/local-api/src/local-store.js), [server.js](../VEREDAS-Edge/apps/local-api/src/server.js) e [docker-compose.yml](../VEREDAS-Edge/docker-compose.yml).
- A API oferece health/context, ingestão de envelope, queue/stats e flush. Não existe script de teste no `package.json`; ele declara apenas `start`.
- A implementação é uma fila genérica de envelopes. Não prova operação de viagem/sessão, reconciliação com regras de domínio ou comportamento offline de usuário.

### PWA

- Angular 20, cinco aplicações servidas por Nginx (hub, aluno, motorista, monitor e paciente), mais a biblioteca `pwa-shell`; consulte [package.json](../VEREDAS-PWA/package.json), [docker-compose.yml](../VEREDAS-PWA/docker-compose.yml) e [context-resolver.ts](../VEREDAS-PWA/projects/pwa-shell/src/lib/context-resolver.ts).
- O resolver tenta contexto Edge antes do fallback web e fornece ações em texto. Isso não comprova transações, autenticação, autorização ou captura de evidências.
- Foi encontrada uma especificação unitária, [`pwa-shell.spec.ts`](../VEREDAS-PWA/projects/pwa-shell/src/lib/pwa-shell.spec.ts), que testa apenas criação do componente.

### Persistência local rastreada

O Core rastreia `.env` e os arquivos `apps/core-web/data/database.sqlite`, `database_test.sqlite` e `database.backup-before-refresh.sqlite`. O conteúdo não foi lido nem testado nesta auditoria. A origem, dados contidos e sanitização precisam ser verificados antes de distribuir repositórios ou artefatos. Os arquivos SQLite do Edge ficam ignorados pelo Git e também não foram abertos.

## 5. Comandos e validações executados

### Ambiente

- `wsl.exe -d Ubuntu -- bash -lc 'cat /etc/os-release'`: Ubuntu 26.04.
- `docker --version`: Docker 29.6.1; `docker compose version`: Compose v5.3.0.
- `command -v make`: ausente (`make-missing`).
- `git status`, `git log -1` e `git submodule status` nos repositórios: branches, commits e divergências registrados acima.
- Busca nos arquivos/histórico acessível por caminhos de ADR/migrations: nenhum ADR ou migration de produto encontrado nos caminhos de aplicação; referências a diretórios `migrations` de dependências JavaScript não são migrações VEREDAS.

### Docker e testes

- `docker compose config -q` em Core, Edge e PWA: **passou nos três**.
- `docker compose up -d --build` por stack: Core, Edge e PWA terminaram ativos. O primeiro Core falhou ao publicar `55432`; após a configuração local mudar para `5432`, subiu com healthchecks healthy. O primeiro build PWA foi interrompido por `ECONNRESET` no npm; a repetição terminou com sucesso.
- Core: `docker compose exec -T core-web php bin/phpunit tests/Utils/ValidatorTest.php` — **11 testes, 18 assertions, OK**.
- Core: `docker compose exec -T core-web php bin/phpunit tests/Form/DataTransformer/TagArrayToStringTransformerTest.php` — **6 testes, 10 assertions, OK**. Transformações usam dados genéricos e repositório mockado, sem gravação no banco.
- Edge: `docker compose exec -T local-api node --check src/server.js` e `node --check src/local-store.js` — **passaram**.
- PWA, em cópia temporária isolada: `npx ng test pwa-shell --watch=false --browsers=ChromeHeadless --progress=false` — **1 teste passou**. A cópia temporária e seus `node_modules` foram removidos; o repositório não foi alterado.
- Durante o `npm ci` dessa cópia temporária, npm reportou **46 vulnerabilidades** (2 low, 14 moderate, 26 high, 4 critical). Não foi executado `npm audit`, não foram identificados pacotes específicos e nenhuma dependência foi atualizada.

### Smoke tests somente de leitura

- HTTP 200: `Core /health`, `/api/v1/health`, `/api/v1/pwa/hub`, `/api/v1/pwa/context/motorista`.
- HTTP 200: `Edge /health` e `/api/v1/context`.
- HTTP 200 na raiz de cada serviço PWA (`4400`–`4404`).
- Dentro do container Edge, GET para `http://host.docker.internal:8000/health`: **200**.
- `/api/v1/sync/stats` do Edge mostrou **0 eventos na outbox** no momento da verificação.
- `docker compose ps -a`: Core app/PostgreSQL/Ollama/pgAdmin healthy; Edge local-api/admin healthy; serviços PWA ativos. Redis e MQTT estavam ativos, sem healthcheck reportado.

Não houve POST de evento: isso alteraria o SQLite persistente do Edge e o `sync_event` do PostgreSQL. Também não foram executados fixtures, schema update, flush manual, operações de limpeza, remoção de containers/volumes ou leitura do conteúdo dos bancos.

## 6. Testes não executados e lacunas de evidência

| Área | Estado | Motivo / evidência que falta |
|---|---|---|
| Suite completa PHPUnit do Core | Não executada | Inclui testes de controller que leem/escrevem o `database_test.sqlite` rastreado e dependem de estado de banco. Foi preferido executar apenas testes isolados sem DB. |
| Testes comportamentais Edge | Não disponíveis no pacote atual | `package.json` tem apenas `start`; só foi feita checagem de sintaxe. |
| Testes de integração PWA/Core/Edge | Não executados | Um teste PWA de criação e os probes HTTP não exercitam fluxos operacionais, navegador com modo offline nem sincronização. |
| POST Edge → Core e persistência | Não executado | Seria escrita em bancos locais existentes; não foi criado nem removido evento de teste. |
| Idempotência com payload divergente/concorrência | Não executada | Requer testes dedicados com banco PostgreSQL isolado e casos sintéticos. |
| Autorização por órgão/município e autenticação de dispositivo | Não executada | Não há modelo/fluxo suficiente no código atual para provar esses requisitos. |
| Perda de rede, retry/reconciliação e restauração de backup | Não executados | Necessitam ambiente isolado, dados sintéticos e procedimento de recuperação aprovado. |
| NFC/RFID, QR físico, fotos/GPS e retenção | Não executados | Não há fluxo de evidência homologado nem hardware/fixtures sintéticos definidos. |
| Homologação funcional Saúde/Educação | Não executada | Requer baseline Drive confirmado e cenários aprovados; smoke tests não equivalem a homologação. |

## 7. ADRs, conflitos e riscos arquiteturais

1. **Angular admin versus Twig:** README do workspace declara Angular admin, enquanto o Core real e seu README mostram Twig/Bootstrap. O gate TD-03 favorece o código atual; atualizar a arquitetura compartilhada somente depois de revisão.
2. **Instância municipal versus hierarquia/RBAC:** os documentos propõem instalação independente por município, dados unificados e autorização organizacional. O Core usa roles globais; não existe evidência de isolamento organizacional. A escolha de tenant, escopo de acesso e compartilhamento de instalações depende de validação funcional.
3. **Edge-first versus autoridade de alocação:** PWA tenta Edge primeiro e documentação chama a operação de offline-first; TD-09 propõe Core como autoridade de alocação e Edge opcional. Não há implementação transacional que resolva reserva offline, conflito de veículo/motorista ou quando liberar um recurso.
4. **Idempotência incompleta:** o Edge usa `INSERT OR IGNORE` e retorna a linha previamente armazenada para qualquer colisão de `eventId`. O Core também responde `duplicate` se encontrar o ID, sem comparar payload/evento/edge/context. Isso diverge do requisito proposto no PR #5 de rejeitar repetição com payload divergente. No Core, a verificação de existência antecede `flush`; a corrida entre requisições não foi tratada/testada apesar da restrição única.
5. **Segurança:** `security.yaml` mostra form login e hierarquia global de roles, sem regra `access_control` configurada. O handler de sync não mostra autenticação de Edge; o Edge publica CORS `*` e escuta em `0.0.0.0`. Isso não é evidência de implantação pública, mas é insuficiente para aceitar exposição de rede ou dados sensíveis.
6. **Evidências e dados sensíveis:** não foi localizada entidade/API de evidência, upload privado, política de retenção ou autorização por recurso. Fotos de motorista/veículo e geolocalização não podem ser inferidas a partir de telemetria genérica.
7. **Produção:** Core Compose define `APP_ENV=dev`, publica serviços no host, usa valores/defaults de desenvolvimento, expõe pgAdmin e exige Ollama healthy para iniciar o Core. A proposta de perfil de produção enxuto ainda não existe.
8. **Dados locais e configuração:** arquivos SQLite do Core e `.env` rastreados são risco de proveniência/sanitização. Não se conclui que contenham PII ou secrets reais; não foram inspecionados. O README também contém credenciais demonstrativas; os valores não são reproduzidos neste relatório.
9. **Operação:** o Make ausente e o caminho WSL fixo impedem usar os entrypoints documentados neste checkout sem correção operacional; os Compose foram usados diretamente, sem juntar projetos.
10. **Dependências PWA:** npm reportou quatro vulnerabilidades críticas no grafo instalado. Severidades, pacotes afetados, exposição no artefato final e remediação precisam de auditoria detalhada antes de gate de release.

Não foi encontrado ADR de produto que resolva esses conflitos. Os números ADR-008 a ADR-011 no documento do PR são propostas, não registros aprovados. Nenhuma migration de banco da aplicação foi encontrada; o schema atual depende do Doctrine e do target de atualização forçada do Makefile.

## 8. Avaliação das decisões TD-01 a TD-12

“Compatível” significa que a direção não contradiz a implementação observada; **não** significa aprovação formal nem implementação.

| TD | Parecer | Evidência e condição |
|---|---|---|
| **TD-01 — quatro repositórios e monólito modular Core** | **Compatível, sujeito a ADR/revisão** | Os quatro repos e stacks existem. A estrutura Symfony concentra Core; não há razão técnica observada para reescrita. Confirmar ownership, contratos e responsabilidades. |
| **TD-02 — PHP 8.4+, Symfony 8, Doctrine, PostgreSQL 16** | **Compatível** | Corresponde a `composer.json` e Compose. Falta baseline de migrações e teste de banco isolado. |
| **TD-03 — admin Twig/Bootstrap; Angular para PWA** | **Compatível; documentação conflita** | Confirmado no código Core e no repo PWA. Corrigir documentação só após revisão técnica da fonte apropriada. |
| **TD-04 — API JSON versionada; não adotar API Platform obrigatoriamente** | **Compatível, escopo parcial** | Existem `/api/v1/health`, `/api/v1/pwa/...` e `/api/v1/sync`; API Platform não aparece como dependência. O contrato de sync persiste envelope, sem fluxo de domínio demonstrado. |
| **TD-05 — organização hierárquica e RBAC por escopo no backend** | **Pendente de decisão e implementação** | Hoje há roles globais no `User`; não foi encontrado escopo por organização. Exige MASTER funcional confirmado, modelo, autorização server-side e testes negativos/isolamento. |
| **TD-06 — cadastros municipais unificados e Facility N:N Organization** | **Pendente de validação funcional e modelagem** | Organização/Facility/associação não foram encontradas. O PR declara requisitos aprovados, mas Drive MASTER não foi acessado; não tratar a declaração como confirmação independente. |
| **TD-07 — sessão distinta de escala e exclusividade transacional** | **Pendente; risco alto** | Não foram encontrados modelos de sessão/escala operacional nem constraints. Índices únicos parciais e testes reais de concorrência ainda precisam ser projetados e comprovados no PostgreSQL. |
| **TD-08 — identificadores múltiplos e revogáveis, não autenticação** | **Direção compatível, implementação ausente** | Nenhum modelo de identificação QR/NFC/RFID foi localizado. Manter a separação entre identificador físico e autenticação; validar revogação, clonagem e operação/hardware. |
| **TD-09 — Core autoritativo para alocação; Edge opcional** | **Pendente; tensão com Edge-first/offline** | Contextos PWA priorizam Edge; sync atual só registra envelopes. Formalizar autoridade, reservas offline, conflitos e liberação antes de aceitar. |
| **TD-10 — imagens versionadas e Compose de produção** | **Necessário, ainda não atendido** | Compose observado é de desenvolvimento, com defaults e dependência obrigatória de Ollama. Não existe perfil de produção/backup restore demonstrado; não publicar credenciais. |
| **TD-11 — manter autenticação Symfony inicialmente; avaliar OIDC depois** | **Condicional** | Form login existe no Core, mas autorização das APIs e autenticação individual/dispositivo não estão comprovadas. Definir o boundary entre sessão de usuário, Edge e endpoints de ingestão. |
| **TD-12 — evidências privadas e geolocalização por evento** | **Pendente; alto risco de privacidade** | Não foi localizado armazenamento privado/API de evidências, autorização, validação de uploads, retenção ou auditoria. Requer decisão funcional, minimização, consentimento/base legal e testes sintéticos. |

## 9. Lacunas frente ao MVP 1.0

Tomando o escopo do issue #2 e a proposta no PR #5 como requisitos **declarados, ainda sujeitos à confirmação da MASTER funcional**, o código atual comprova apenas componentes parciais:

- **Instância municipal independente / Saúde e Educação:** existem módulos/entidades dos dois domínios; não há evidência de isolamento municipal ou modelo unificado de organização.
- **Órgãos e instalações compartilhadas:** não foram encontrados Organization, Facility ou relação N:N com autorização por instalação.
- **Frota e motoristas:** referências textuais em linha/transportes; não existe cadastro relacional de Vehicle/Driver evidenciado.
- **Escalas e sessões:** não foram encontrados modelos de escala, sessão de veículo/motorista, abertura/fechamento, exclusividade ou concorrência.
- **QR/NFC/RFID:** nenhum fluxo de cadastro, validade, revogação, leitura ou vínculo a pessoa autorizado foi localizado.
- **Retirada/devolução e evidências:** nenhuma sessão transacional, foto/GPS protegida, upload ou política de evidências foi comprovada.
- **Offline e sincronização:** há SQLite WAL, outbox e envio periódico genérico. Não há reconciliação de domínio, conflito de alocação, idempotência por conteúdo ou teste de transição online/offline.
- **Segurança/auditoria:** roles globais e login de formulário não demonstram RBAC por organização, identidade de dispositivo, autorização por evidência ou trilha auditável das operações do MVP.
- **Produção:** não há perfil de produção validado, backup/restauração, hardening/HTTPS ou política de segredo demonstrados.

Não declarar as capacidades acima como implementadas com base em README, telas de contexto, esquema genérico ou roteiro de teste.

## 10. Skill VEREDAS — critérios de ativação

O índice remoto mais recente consultado mantém `skills.veredas.status: inactive`; o arquivo da Skill também se identifica como “contexto inicial (não ativado)” e veda seu uso como autoridade de produto. A versão remota acrescenta referência à baseline MVP, mas continua explicitamente inativa. Portanto:

**Atendido parcialmente**

- Skill institucional `sertaodigital-core` ativa e carregada segundo o bootstrap.
- AGENTS dos quatro repositórios consultados.
- Produto e repositórios resolvidos nos manifestos.
- Branches, SHAs, código atual, serviços, testes limitados e documentos técnicos inspecionados.
- Limitações e evidências classificadas sem declarar roteiros como resultados.

**Pendente antes de propor ativação**

- Validação autorizada da baseline e dos requisitos no Drive MASTER (`ACCESS_UNKNOWN` nesta sessão).
- Revisão humana das TD-01–TD-12; aprovação de modelo municipal, permissões e operação offline.
- Testes Core/Edge/PWA completos em banco/ambiente descartável e integração com eventos sintéticos.
- Testes de idempotência (incluindo mesmo ID com payload divergente), concorrência, retry/reconciliação, segregação e autorização.
- Segurança e privacidade demonstradas para autenticação, dispositivos, QR/NFC/RFID, fotos, GPS, retenção e auditoria.
- Plano/migrations de schema, perfil de produção e backup/restauração validados.
- ADRs aprovados e documentação técnica mínima revisada por PR.
- Cross-Layer Impact Check concluído e fontes funcionais/GPT_SOURCE sincronizadas ou handoff/PENDING_SYNC formalizados, conforme governança.

**Decisão:** não alterar `knowledge.yaml`; não ativar/carregar a Skill de produto como autoridade até satisfazer os critérios e obter revisão dos responsáveis.

## 11. Recomendações, sem implementação

1. Confirmar o conteúdo e a autoridade da baseline no Drive; registrar o resultado de acesso corretamente e resolver divergências com issue/PR #2/#5.
2. Aprovar decisões de município/organização/instalação e autorização antes de modelar dados; documentar decisões técnicas em ADRs revisados.
3. Desenhar entidades e migrations versionadas para frota, motoristas, escalas, sessões, identificadores, evidências e auditoria; planejar migração segura das referências textuais existentes.
4. Definir contrato de sync: identidade confiável do Edge, igualdade do payload em reenvio, conflito explícito, concorrência, ordem, retry/backoff, idempotência e reconciliação autoritativa.
5. Implementar e testar autorização por recurso/órgão, autenticação individual/de dispositivo e armazenamento privado de evidências antes de usar fotos/GPS.
6. Criar uma stack de teste isolada com PostgreSQL/SQLite descartáveis e fixtures exclusivamente sintéticas. Executar cenários de concorrência, falha/reconexão, recuperação e Saúde/Educação sem tocar nos bancos atuais.
7. Auditar os artefatos SQLite e `.env` rastreados sob procedimento aprovado, sem divulgar conteúdo; impedir que bancos/dados locais e credenciais sejam distribuídos.
8. Revisar os 46 advisories do PWA e gerar SBOM/relatório de dependências; não aplicar `npm audit fix` automaticamente.
9. Preparar Compose de produção: imagens versionadas, configuração segura, segredos externos, HTTPS, backup/restore, pgAdmin não público e dependências opcionais de IA/MQTT conforme necessidade aprovada.
10. Corrigir o ambiente operacional documentado (`/mnt/c/VEREDAS` versus `/mnt/c/SD/VEREDAS`) e incluir PWA no wrapper integrado somente após revisão; não é bloqueio funcional do produto, mas impede reprodutibilidade do fluxo atual.

## 12. Parecer final

### **BLOQUEADO**

O Technical Decision Gate MVP 1.0 **não está aprovado**. O que foi validado é a inicialização e o smoke test básico do ambiente local, mais um conjunto pequeno de testes unitários/sintáticos. A implementação não evidencia os fluxos centrais de frota, escalas, sessões, identificação, evidências, autorização organizacional ou reconciliação offline exigidos/propostos.

Não foram executadas operações destrutivas, fixtures, alterações de schema, gravações de evento de teste, merge, push ou deploy. O bloqueio deve ser removido por validação da MASTER funcional, decisão/revisão humana, testes seguros em bancos isolados e fechamento dos riscos de segurança e idempotência. A Skill VEREDAS permanece inativa.
