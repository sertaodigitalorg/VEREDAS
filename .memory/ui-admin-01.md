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
