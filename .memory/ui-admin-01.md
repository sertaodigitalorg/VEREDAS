# UI-ADMIN-01 — Memória de execução (29/12/2026, America/Fortaleza)

## Autorização e escopo
- Responsável pela decisão: Wellington Carvalho. Diretriz inicialmente Admin fluido, ampliada expressamente pelo responsável em 29/12/2026: **Full Width em todo o VEREDAS Core Web, inclusive páginas públicas, login, conta e erros**. A ampliação do escopo foi inicialmente documental; a continuidade A03.1/A03.2/A04/A05 foi autorizada na mesma data.
- A01, A02, A03, A03.1, A03.2, A04 (implementação de UI) e A05 (testes) autorizadas. Não autorizados: alterações de negócio, RBAC, banco/API, PWA, Edge, gitlink, CI/CD, merges, promoções ou deploy. A05 de homologação condicionado à autorização de publicação/implantação.
- Registro de trabalho [VEREDAS#168](https://github.com/sertaodigitalorg/VEREDAS/issues/168). Backlog único #83; issue de publicação futura #45. Não confundir atividade macro com issue de publicação.

## Baseline e referências
| Repositório | Revisão auditada |
|---|---|
| VEREDAS/community | `718ca53fbe60bf0ca9293aecafbf9b13d005bbc9` |
| VEREDAS-Core/community | `9467eda17852ded42538ab85efdd430ff746adc2` |
| Gitlink Core no Hub/community | `5dc11480c7eb05314b75ad5714e685457272605c` |
Diferença de referência explicitada; candidata em #164/Core #80 não alterada. Ambiente publicado não consultado; sem certificar versão instalada. GitHub MASTER técnico; SDKA READ (AGENTS, Skill institucional, workflow roteamento, knowledge/products/repositories, SOURCE_OF_TRUTH e TDG); skill veredas inactive. MASTER funcional não validado; PENDING_SYNC.

## A01 — deduplicação PASS
Inventário REST paginado com `state=all`: Hub 167 itens (83 issues, 84 PRs); Core 80 itens (2 issues, 78 PRs); PRs diretamente listados, busca adicional por full-width, fluid-layout, container-fluid, max-width, container, layout, responsive/responsividade, sidebar, grid, dashboard, widgets, largura, padronização visual, cadastros, tabelas, admin e UI-ADMIN-01. Sem demanda equivalente para shell global; matriz no ADR. Relações: #88 (menus/hubs/CRUD), #89 (dashboard/widgets), #118 (gestores) são parciais; #82/#84/#87/#160/#161/#163 tratam conteúdo/funcionalidades públicas específicas que devem ser preservadas; #26/#137/#138/#146 coordenam regressão; #164/PR Core #80 independente. #83/#45 regem DoD/publicação. Nenhuma issue existente fechada/reaberta, regra funcional de #136 intocada.

## A02 — auditoria estática PASS
Árvores recursivas de ambos repositórios não truncadas; 30 templates admin, dos quais 25 páginas estendem admin/layout. Bootstrap 5.3.8 (composer.lock/importmap). `apps/core-web/templates/base.html.twig` L33,104,128 contém container-xl no navbar, corpo e rodapé; L107/L113 define col-lg-8/col-xl-9 e col-lg-4/col-xl-3; fallback sidebar público L114–120 e reserva estrutural de coluna até quando vazia. `admin/layout.html.twig` L8–15 apenas herda base e carrega entrypoints; navbar personalizada, não wrappers. `app.scss` L1084–1091 esconde lateral do dashboard, mas não afeta limite container-xl. `RegistryController.php` L217–250, L123–151, L323–351 renderiza registry/index para gestores/operacional, educação e saúde; `registry/index.html.twig` L159–181 explicita painéis Campos principais e Cadastros relacionados. Demais telas, limites intencionais, assets, responsividade e riscos: matriz completa no ADR da proposta. A causa estrutural é confirmada por código; nenhuma afirmação de medição computada ou homologação.
Recomendação: shell global em `base.html.twig` com `container-fluid` (ou equivalente), wrappers responsivos, main sem reservar coluna quando painel ausente/vazio, avaliar componente recolhível, gutter de referência 12–16px, preservar limites locais de inputs/modais/legibilidade e overflow de tabelas local. Público/home/login/conta/erros devem usar shell fluido; conservar limites internos de legibilidade/formulários e conteúdo editorial útil. TV standalone: verificar sem novo shell; PWA e Edge independentes e fora desta mudança. Inspecionados adicionalmente 29 templates públicos/compartilhados: home e public_layout, módulos/hub, blog, login, perfil/troca de senha e erros compartilham a base. Preservar blocos omitidos intencionalmente e comportamentos existentes. A decisão técnica detalhada está PROPOSTA, sem implementação.

## A03 — documentação e backlog
- [Core PR #83](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/83), draft `docs/issue-168-layout-admin-full-width → community`; head `3733f406ac40ca850c12e0475b7d279a256d1cb5`; exclusivamente `docs/arquitetura/0003-layout-administrativo-fluido.md` (VEREDAS-CORE-ADR-0003) e `docs/README.md`.
- [ADR proposto no commit documental](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/3733f406ac40ca850c12e0475b7d279a256d1cb5/docs/arquitetura/0003-layout-administrativo-fluido.md).
- Este arquivo de memória no Hub, em branch documental homônima, sem alterar gitlinks. PR destinado a community; revisão pendente.
- Oito issues filhas, todas abertas e explicitamente bloqueadas por A04/A05. A ampliação adicionou #177 para páginas públicas/compartilhadas e adequou #169/#172/#173/#174/#175. Status nativo **Backlog** confirmado anteriormente na interface GitHub para #168 e #169–175 (lista Mentioned in da macro); #177 criada com classificação de backlog, status nativo a verificar. A macro exibe No projects no campo Projects; não foi alterada ou declarada associação a um quadro específico. Não atribuir responsáveis sem decisão. UI-01.01/02/09 tratadas documentalmente na macro, evitando duplicidade.

| ID | Issue | Dependência / autorização |
|---|---|---|
| UI-01.01/02 | #168 | Auditoria estática A01/A02, concluída (Admin e público) |
| UI-01.03 | [#169](https://github.com/sertaodigitalorg/VEREDAS/issues/169) | A04, shell global Admin/público, P0 |
| UI-01.04 | [#170](https://github.com/sertaodigitalorg/VEREDAS/issues/170) | A04, cadastros, após #169 |
| UI-01.05 | [#171](https://github.com/sertaodigitalorg/VEREDAS/issues/171) | A04, dashboard, após #169 e coordenação #89 |
| UI-01.06 | [#172](https://github.com/sertaodigitalorg/VEREDAS/issues/172) | A04, laterais, após #169 |
| UI-01.07 | [#173](https://github.com/sertaodigitalorg/VEREDAS/issues/173) | A04, formulários, após #169/coordenar #170 e #172 |
| UI-01.08 | [#174](https://github.com/sertaodigitalorg/VEREDAS/issues/174) | A05, regressão local após #169–173 e #177 |
| UI-01.09 | #168 | A03, este registro e Core ADR/índice |
| UI-01.10 | [#175](https://github.com/sertaodigitalorg/VEREDAS/issues/175) | A05, integração implantada após #174 e autorização de publicação |

| UI-01.11 | [#177](https://github.com/sertaodigitalorg/VEREDAS/issues/177) | A04, páginas públicas/compartilhadas, após #169; requisito para #174 |

## Evidências e lacunas de validação
Snapshot parcial local de arquivos das revisões imutáveis (não checkout integral, não execução runtime). Resultados de validação abaixo pertencem à primeira versão documental; revisão ampliada auditada estaticamente; CI da nova revisão pendente.
- Hub: `make validate-governance` PASS, 6 documentos e casos positivos/negativos.
- Core: `python3 scripts/validate_governance_docs.py --self-test` PASS; 29 referências de código validadas contra arquivos lidos, sete links de issues confirmados; conteúdo dos dois arquivos no commit do Core conferido.
- **Core: ERROR preexistente 3/3** em `python3 -m unittest discover -s tests -p test_governanca_promocoes.py`. Arquivo `tests/test_governanca_promocoes.py` L17–33 busca bloco inline e mensagem no workflow; a versão atual de `.github/workflows/governanca-promocoes.yml` chama `.github/scripts/governanca_promocoes.py` externamente. Erro StopIteration antes da lógica testada. Não é causado pelo diff documental; não declarar gate Core aprovado, não corrigir fora do escopo. Revisão separada de governança necessária. PR Core draft; sem merge.
- Unitários/funcionais do produto, build, migrações, segurança, hardware/offline e integração real: N/A neste diff exclusivamente documental (sem código); testes da futura implementação e comportamento em navegador/ambiente: NOT RUN. Matriz 1024/1366/1920/2560/3440/3840 px e reflow 375/320, zoom, teclado, RBAC, público/TV/PWA definida no ADR.

## Impacto cruzado / PENDING_SYNC
Core: arquitetura visual proposta, sem execução. Hub: memória/backlog, sem alterar composição. PWA/Edge: sem impacto técnico direto; independência preservada. Infra, APIs, schema e dados: N/A. Documentação funcional/manuais: atualizar após implementação/aceite. Instalação/operação/manutenção/nota release de software N/A na fase documental. Acervo, GPT_SOURCE e Source Pack: ACCESS_UNKNOWN/PENDING_SYNC; fonte ADR e #168 após revisão, destino MASTER funcional/derivados, responsáveis Guardiões Digitais/mantenedor do Acervo (a designar). Handoff: reconciliar diretriz visual aprovada, não afirmar telas disponíveis; atualizar manual só após evidência e autorização; links/versões de sincronização obrigatórios. Não ativar Skill nem alterar SDKA.

## Estado histórico anterior à continuidade
A01 PASS (inventário e deduplicação); A02 PASS (auditoria estática e causa de código; sem browser); A03 PARTIAL (documentação/backlog revisados para Full Width global e PRs documentais, revisão/gate Core pendentes; status nativo Backlog confirmado anteriormente para #168–175); A04 NOT_AUTHORIZED; A05 NOT_AUTHORIZED. Próximo gate: resolver/conciliar testes de governança separadamente, revisar ADR e PRs, obter autorização específica A04 e depois A05. Nenhum fechamento de issue ou promoção automática.

## Continuidade autorizada — A03.1 / A03.2 / A04 / A05
- A03.1: [Core PR #84](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/84), head `21c1f2bcedfcb56db576eb878d7fc9c0ea267272`. Somente teste Python; reproduzidos 3 ERROR/StopIteration no snapshot imutável, correção executa o script externo real com API mockada, 3/3 PASS. CI separada falha na CNH antiga; sem alteração de workflow ou políticas.
- A03.2: [Core PR #85](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/85), head `8ffca8311db3d0db1712bb96edd776d96ca20380`. Apenas teste CNH com instante/fuso operacional explícitos, validade no dia local e no dia anterior. PHP/Twig, migração PostgreSQL 16 e PHPUnit [CI PASS: 226 testes, 2340 asserções](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52665527151/job/162984052047); sem alteração na regra de vencimento. Local PHPUnit NOT RUN.
- A04: [Core PR #86](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/86), head `39fd2a5d72864f6773fd62f7214c71cafa31286c`. Candidata inicial #169, diff de cinco arquivos confirmado contra base e conteúdo remoto: Twig base/admin, app.scss, DefaultControllerTest e HubControllerTest. Shell fluido e reserva lateral somente se conteúdo; preservação ESI e painéis explícitos. CI da candidata: PHP/Twig lint e migração PostgreSQL PASS; PHPUnit 227 testes, 2366 asserções e uma única falha CNH antiga ([job](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52665912250/job/162985339547)); novos testes de shell sem falha. Pendentes revisão, CI consolidada após #85, #170/#171/#172/#173/#177 e validação de UX/responsividade. Nenhum merge.
- A05: autorizada. NOT RUN de teste runtime/visual local: ambiente atual sem PHP, Composer, PostgreSQL, Docker e sem checkout integral (falha TLS no Git); não confundir a CI com gate local. #174 e #175 dependem da candidata exata e gates. HML/publicação exigem autorização separada.
- Progresso conservador: 2/11 subtarefas UI-01.01–11 integralmente concluídas (18%); #169 em andamento, #168/UI-01.09 documentação em revisão, outros itens aguardam dependências. Atualizar percentual, critério e SHAs a cada entrega.
- Consolidar apenas em `community` após revisão e autorização; verificar coexistência UI-NAV-01/UI-CARDS-01 e RBAC. Não fechar issues. PENDING_SYNC Acervo/GPT_SOURCE/Source Pack.

## 30/12/2026 — A03.1/A03.2, A04 e A05 local

**18% pelo aceite integral (2/11).** UI-01.01 e 02 concluídas. #169–173 e #177 implementadas em candidata, #174 parcial, UI-01.09 em revisão (#168), #175 preparada e bloqueada. Este registro substitui a fotografia anterior quanto a ambiente, CI, CNH e autorizações. Nenhuma publicação solicitada.

### Revisões e isolamento

- SDKA main `4b77547fd325d1dbb8545bf1770652307252b6ee`, Skill veredas inactive. GitHub técnico READ/WRITE nas branches existentes. Hub community `bb21f88adb8f78f9ec5b2194fcfc31c0f545b5de`, gitlink Core `5dc11480c7eb05314b75ad5714e685457272605c` preservado. Memória #176 partiu de `68611a761750b3f6fd15062c1f5a0d2a32a6e41f` (um check SKIPPED). Nenhum review encontrado nos cinco PRs consultados.
- Core #83 `3733f406ac40ca850c12e0475b7d279a256d1cb5` aberto, ADR proposto, check PHP FAIL. Core #84 `f95f180052c12247435f26db1485f8821cd27117` aberto, CI verde, 11 casos únicos PASS por ambos os caminhos (`python -m unittest discover -s .github/tests -p test_governanca_promocoes.py` e `-s tests`), `python scripts/validate_governance_docs.py --self-test` PASS, PHPUnit 228/2354 PASS.
- Core #85 `8ffca8311db3d0db1712bb96edd776d96ca20380` fechado sem merge, PHPUnit local 226/2340 PASS, CI verde. Correção já integrada por Core #81. Não reabrir nem copiar o teste para #86.
- [Core #86](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/86) → community, head `639ede2547266a311e71ee1a2b7828e2862bfdbd`. Escopo de 11 arquivos, apenas apresentação e testes. #170 `80cbbf8e` filtros flexíveis, tabelas e menu compacto abaixo de 1200 px. #171 `d3d6006a` limita spans à grade do dashboard e da prévia. #172 `d04b725f` UX aprovada pelo solicitante. Nas listagens, “Painel auxiliar” começa aberto, alterna por toque, Espaço ou Enter, mantém o foco e não persiste. Sem JS o conteúdo permanece visível. Formulários com ações e painéis editoriais ficam acessíveis. #173 `af20f121` limites locais dos campos e tratamento de blocos ausentes no modal de código. #177 `639ede25` mídia, reflow e leitura. Home mantém omissões intencionais.

### Evidências de #174

Docker isolado com PHP 8.4.29, PHPUnit 11.5.55, PostgreSQL 16 descartável por revisão, fixtures sintéticas, Chrome 159.0.8154.113 via Playwright. Exportação por git archive, dependências da imagem local, APP_ENV=test, doctrine:schema:create e doctrine:fixtures:load somente no laboratório, php bin/phpunit. Nenhum banco existente acessado. O Symfony regenera config/reference.php no runtime descartável, sem mudança versionada.

| Objeto | Resultado |
|---|---|
| #86 inicial `39fd2a5d72864f6773fd62f7214c71cafa31286c` | FAIL 227 testes/2366 asserções, apenas CNH. A 1024 px, menu e filtros de gestores extrapolavam a área interna. Erro JS do modal de código na 404. |
| #86 head `639ede25` isolado | FAIL 227/2371 somente OperationalDriverSessionManagerTest::testCnhCategoryAndDateBlockOpening. PASS lint:twig templates (67), sass:build, asset-map:compile, diff --check e validador documental Core. |
| community `6fa4ff1697c5774763f7c66ab05ce35d9b65c7e9` + 11 arquivos do head em cópia temporária | PASS 229/2386 local. [CI #86](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52886910676) PASS 229/2386, lint e migrações. Referência virtual do GitHub `c962be0eacb126e8defbd888569152bed5d32a35`. Sem merge na branch e sem GATE-01. |
| [Matriz local](ui-admin-01-639ede25.csv) | PASS 279 medições, 31 rotas × 9 tamanhos. 320×640, 375×812 e 640×480 emulados, 1024×768, 1366×768, 1920×1080, 2560×1440, 3440×1440 e 3840×2160. scrollWidth = clientWidth em todas. Cabeçalho e rodapé quando presentes e shell com a largura do viewport. Rolagem local de tabela em 27 medições. |
| Interação | PASS menu a 1024, modal 404 abre/fecha com Escape, painel por teclado/toque, filtro sem resultados, texto sintético longo, prévia de 11 indicadores com spans 1–4 ajustados às colunas. Em gestores a 1366 px o main passa de 1024,5 a 1366 px, a 3840 de 2880 a 3840 px. A 375 px a tabela de 527 px rola na região de 301 px. |
| Acesso e fronteiras | PASS visitante redirecionado ao login, Admin 200, ROLE_USER 403 em gestores e painéis e 200 na conta. Templates 403, 500, TV e macro de idioma renderizados isoladamente pelo Twig nas nove larguras, sem overflow externo. Modal de idioma abriu e fechou no ensaio isolado. Não há chamada da macro nas páginas inspecionadas. Sem alterar TV, permissões ou navegação funcional. |
| Negativo de #173 | **FAIL pré-existente**. Admin → gestores/new → enviar vazio com validação HTML desativada gera HTTP 500, InvalidTypeException em fullName (null para string). KernelBrowser com formulário vazio reproduziu em community, #86 inicial e head. Encaminhar para tratamento funcional separado com #118, sem mudar validação nesta entrega. |
| Lacunas | NOT RUN zoom nativo 200/400%, dispositivos físicos, PWA em runtime e matriz exaustiva por papel, dados e paginação. Reflow emulado não certifica zoom real. Revisão independente e revalidação de todos os cenários críticos pendentes. |

### Preparação de #175 e impacto cruzado

- BLOCKED. Coordenar #88/UI-NAV-01 nos breakpoints e dropdown do menu, #89/UI-CARDS-01 nos spans do dashboard e da prévia, #118/#136 e RBAC nos cenários permitido/negado. Sem mudanças de catálogo, rotas, segurança, dados, APIs, Edge, PWA ou gitlinks. Conferir sobreposição novamente antes da integração. Nenhuma nova issue, branch remota ou PR.
- Resolver os FAIL, obter revisão e autorização de integração. Reexecutar #174 na community consolidada, guardar SHA, matriz antes/depois e evidências sanitizadas para GATE-01. Somente depois seguir #45 com autorização específica. Em integration implantada confirmar SHA, digest e gitlinks, repetir matriz e perfis, smoke HTTPS e fronteiras TV/PWA, registrar aceite de GATE-02 e piloto #138. Em regressão interromper aceite, solicitar restauração da versão anterior identificada e autorizada, repetir testes. Sem rollback de dados.
- Manual proposto e nota de versão após aceite: o Core usa a largura útil da janela. Listagens permitem recolher o painel informativo. Para tabelas largas, role dentro da tabela. Sem alteração de instalação, hardware, offline ou migração por este diff visual. No Hub documentação e evidência somente, testes de software N/A para esse diff. Validar com `python scripts/validate-governance-docs.py` (receita Makefile no Windows).
- PENDING_SYNC Acervo, GPT_SOURCE e Source Pack. MASTER funcional sem confirmação de escrita. Handoff ao mantenedor do Acervo após revisão: reconciliar #168, ADR proposto e evidências do #86, atualizar manual e nota somente para a versão aprovada, regenerar derivados, devolver links e versões. Não anunciar disponibilidade em produção.

## 30–31/12/2026 — correção do HTTP 500 realizada na UI-ADMIN-01 (#168/#173)

**O responsável autorizou nesta mesma atividade a correção funcional identificada durante o teste negativo de #173.** Este registro atualiza o FAIL anterior de cadastro vazio. A mudança está no [Core PR #87](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/87), commit [39912318](https://github.com/sertaodigitalorg/VEREDAS-Core/commit/39912318770908ca529b3be83280b393337160d8), branch `fix/issue-173-validacao-gestor-vazio` criada a partir de community `6fa4ff1697c5774763f7c66ab05ce35d9b65c7e9`. A implementação visual #86 permaneceu em `639ede2547266a311e71ee1a2b7828e2862bfdbd`. Nenhuma issue nova.

- **Antes** — o teste novo contra community retornou 500 em vez de 422. O Symfony tentava gravar null em fullName antes da validação. O mesmo risco existia para outros campos obrigatórios de gestores.
- **Agora** — EducationEntityType rejeita valores nulos dos campos já obrigatórios de gestores antes de chamar os setters. O formulário exibe o erro traduzido no campo e permite corrigir o envio. Campos opcionais, permissões, políticas de provisionamento, entidades e demais cadastros preservados.
- **PASS local no SHA 39912318770908ca529b3be83280b393337160d8** — Docker isolado, PHP 8.4.29, PHPUnit 11.5.55 e PostgreSQL 16 descartável com fixtures sintéticas. `php bin/phpunit` 229 testes/2368 asserções. ManagerAdminPanelTest 6/67 no mesmo código, incluindo POST vazio, espaços, campos opcionais, edição com nome e status vazios, ausência de criação indevida, preservação da conta e reenvio válido. PHP lint dos dois arquivos, Twig lint (67), Sass e diff --check PASS.
- **PASS conjunto local** — cópia descartável de #87 com os 11 arquivos de #86, sem merge. PHPUnit 230 testes/2400 asserções. Chrome com validação HTML desativada, POST vazio em gestores/new retornou 422, seis campos destacados e mensagem “Este valor não deve ser vazio.” em Nome completo. Sem overflow externo em 320, 375, 1024, 1366, 1920, 2560, 3440 e 3840 px. [CI Core #87](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52890343632) e revisão independentes.
- **Escopo e handoff** — para manual/nota após aceite, o formulário aponta campos obrigatórios ausentes e permite novo envio. Sem alteração em API, esquema, migração, instalação, operação, offline, hardware, PWA, Edge ou gitlinks. PENDING_SYNC Acervo/GPT_SOURCE/Source Pack com #168, #173 e #87. Hub documental, software N/A nesse diff. A correção está em candidata e requer integração autorizada para chegar a community. Permanecem 2/11 aceitas (18%), revisão e demais gates pendentes, sem homologação, publicação ou deploy.

## 31/12/2026 — governança integrada e ADR pronto para revisão

- [Core #84](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/84) aprovado e integrado a community em `678621dbf6199afef2e6eeabb9e59b5ccc59a56c`. A árvore coincide com `f95f1800`.
- [Core #83](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/83) saiu de rascunho em `6f338a9de079b7a7854d9f1553b03f356548eb51`. Apenas ADR 0003 e índice. Atualizados escopo autorizado, UX do painel, histórico de validação e referência ao admin.css. PASS na conferência do índice, 29 trechos de código, 40 referências a issues/PRs, diff --check e validador documental.
- A referência temporária do GitHub `25d1414c6662de36fc2d000108ae552f3f5beed8` combinou o head documental com a base acima. PASS em Docker local com PHP 8.4.29, PostgreSQL 16 descartável, fixtures sintéticas, Sass, lint de 67 templates e php bin/phpunit (228 testes/2.354 asserções). Python PASS nos 11 casos únicos pelos dois caminhos. [CI do Core](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52892421150) PASS. A falha de CNH no head histórico `3733f406` não se repetiu nessa combinação.
- UI-01.09 aguarda revisão independente. Progresso integral 2/11 (18%). Sem merge do #83 ou liberação do produto. N/A para software no diff documental do Hub. PENDING_SYNC Acervo/GPT_SOURCE/Source Pack após revisão.

## 31/12/2026 — ADR integrado na community do Core

O [Core #83](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/83) recebeu aprovação independente e foi integrado em [7b72f6a7](https://github.com/sertaodigitalorg/VEREDAS-Core/commit/7b72f6a7fd05a1916626cb8357bb6d36b68443cd) às 00h22 de Fortaleza. Todos os checks consultados passaram. O merge e a referência testada `25d1414c` têm a mesma árvore Git `b22c329fc9102891031f92b37e312b159567b47b`. Conferência de conteúdo PASS. A suíte não foi repetida após o merge documental.

O ADR está integrado. A memória do Hub #176 segue em revisão pendente, mantendo UI-01.09 parcial e 2/11 aceites integrais (18%). Core #87 e #86 continuam em rascunho, sem conflitos com a nova base na consulta, com checks verdes nas revisões existentes. Próxima etapa prevista: revalidar #87 para revisão independente, depois #86. GATE-01 e GATE-02 pendentes. PENDING_SYNC Acervo, GPT_SOURCE e Source Pack.
