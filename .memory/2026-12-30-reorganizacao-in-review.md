# Reorganização do In review — VEREDAS — 30/12/2026

## Autorização e escopo
A01–A05 autorizadas por Wellington Carvalho para revalidar, reorganizar e registrar as 13 issues previamente identificadas (#83, #16, #17, #20, #18, #22, #24, #25, #26, #47, #61, #59, #84). Não inclui fechar/reabrir issues, merge, deploy, promoção, regras de branches, workflow, código ou alteração de requisitos. Preservar GitHub Native First/Free, backlog central, #45, #83, fluxo community → integration → main, revisão dos Guardiões e autonomia municipal. A execução de desenvolvimento e homologação requer autorização própria.

## Fotografia verificada
Consultados os metadados REST nativos das 13 issues, seus comentários, PRs vinculados e lista de PRs abertos de Hub, Core, PWA e Edge. Campo `status.name` real conferido antes e após os comentários; não confundir status com label/estado open/closed. A view não foi certificada pela interface gráfica nesta execução.
- Antes de qualquer escrita desta atividade, as nove issues de desenvolvimento já estavam em In progress. Os timestamps de atualização são sequenciais no GitHub, 30/12/2026 03:15–03:16 UTC.
- #47, #61 e #84 já estavam fechadas/Done. Timeline nativa confirmou encerramento por wellingtoncs às 03:19:03, 03:18:55 e 03:20:27 UTC, respectivamente. Preservados, sem reabertura ou aceite presumido.
- #59 permaneceu aberta/In review. Nenhuma mudança de status/estado realizada pelo agente; o conector de atualização de issue não expõe o campo Status. Não substituir por labels.
- 13/13 comentários de triagem publicados e reconsultados, mantendo os critérios históricos. As recomendações condicionais de Todo para #18/#25/#26 não sobrescrevem a classificação recente; confirmar execução com os titulares antes de eventual mudança real. #25/#26 não exibiam responsável atribuído.

| Issue | Estado real pós-triagem | Fase recomendada | Registro |
| --- | --- | --- | --- |
| #83 | In progress / open | 1 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/83#issuecomment-8208571329) |
| #16 | In progress / open | 2 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/16#issuecomment-8208573029) |
| #17 | In progress / open | 3 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/17#issuecomment-8208573301) |
| #20 | In progress / open | 4 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/20#issuecomment-8208575728) |
| #18 | In progress / open | 4 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/18#issuecomment-8208573844) |
| #22 | In progress / open | 5 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/22#issuecomment-8208573547) |
| #24 | In progress / open | 1 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/24#issuecomment-8208574343) |
| #25 | In progress / open | 6 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/25#issuecomment-8208574880) |
| #26 | In progress / open | 6 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/26#issuecomment-8208576806) |
| #47 | Done / closed | Auditoria residual | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/47#issuecomment-8208574621) |
| #61 | Done / closed | Auditoria residual | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/61#issuecomment-8208577112) |
| #59 | In review / open | 7 | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/59#issuecomment-8208574079) |
| #84 | Done / closed | Auditoria residual | [Comentário verificado](https://github.com/sertaodigitalorg/VEREDAS/issues/84#issuecomment-8208575986) |

## Ordem proposta de execução
1. Em paralelo: #83 (governança / teste do validador externo) e #24 (estabilização de regressão CNH/fuso e conciliação dos PRs Core #81 e #85). Não repetir correções já integradas, não alterar a regra de negócio. #24 permanece dependente de aceite completo.
2. #16: hierarquia organizacional e ADR #6.
3. #17: matriz de acesso e autorização backend, por perfil, órgão, módulo e ação.
4. #20 e #18: motorista e instalações após as fundações de hierarquia/RBAC; evitar ampliar escopo por instalação compartilhada.
5. #22: escalas, empréstimos e alocações; concluir cenários conjuntos com #24.
6. #25 e #26: evidências privadas, GPS restrito à sessão e histórico/dashboard setorial/municipal autorizado; validar cadeia ponta a ponta.
7. #59: homologação de candidata efetivamente implantada, API/build, aparelho físico HTTPS e aceite funcional. Aplicar GATE-01 e GATE-02 conforme #83. Não promover para main sem autorização.
Em paralelo, conciliar evidências residuais dos fechamentos #47/#61 com #45/#83 e #84 com #85; não reabrir automaticamente.

## Pendências e próximos passos por issue
### #83
**In progress — prioridade transversal, execução confirmada.**

4 dos 6 critérios principais do checklist estão marcados; ainda faltam sincronização e comunicação da política. Os PRs de institucionalização Hub #99/#162, Core #34, PWA #16 e Edge #10 foram integrados em `community`. O [Core PR #84](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/84) está aberto em rascunho: 3/3 testes Python locais PASS, mas PHPUnit da candidata registrou falha CNH (ver #24). Próximos passos: conciliar o teste do validador externo com #45, validar a base atual e CI, revisão independente, vincular Acervo/GPT_SOURCE/Source Pack e comunicar a política aos colaboradores. Não alegar gate global PASS.

### #16
**In progress — fundação integrada; aceite técnico pendente.**

[Core PR #40](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/40) merged em `community` (`1f098a1`), Hub #148 merged em `integration`; evidência histórica de 68 testes/915 asserções em PostgreSQL. O protótipo Core #28 encerrou sem merge; #97 integrou documentação, não substitui aprovação independente. Próximos passos: revalidar intervalos sem sobreposição, inativação com filhas, todos os caminhos de escrita, concorrência nos dois ordenamentos, rollback e migração; ratificar ADR via #6 e registrar evidência da candidata exata. Base para #17, #18 e #20.

### #17
**In progress — fundação integrada; matriz RBAC e testes de aceite pendentes.**

[Core PR #40](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/40) merged; não comprova todos os critérios de identidade e acesso. Próximos passos: inventariar papéis e perfis institucionais, elaborar matriz órgão/módulo/ação/recurso, validar concessão única ativa, delegação, expiração, revogação, API/menus/exportações e negativas Saúde↔Educação; testar contas sintéticas por perfil no Core e PWA quando aplicável. Coordenar #16, #20, #88 e política de gestores (#118/#136), preservando a administração institucional descentralizada. Não remover roles ou alterar a política nesta triagem.

### #20
**In progress — implementação parcial integrada; aceite composto pendente.**

Core [#27](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/27), [#31](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/31) e [#40](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/40) merged. Evidência histórica: 31 testes/527 asserções para a fatia incremental. Próximos passos: revalidar cadastro único CPF/CNH, lotação de origem e empréstimo, validade e categoria da CNH com relógio fixo, histórico, autorização de cadastro/consulta em ambos os canais e negativas entre órgãos. Coordenar #17/#22/#24, inclusive regressão de fuso; não alterar regras de negócio sem autorização própria.

### #18
**In progress observado — fila de desenvolvimento, execução específica não comprovada.**

O inventário #88 registrou Garagens/Pátios como estrutura prevista sem entidade persistente ou CRUD; não foi localizado PR aberto específico entre Hub/Core/PWA/Edge. #63 é publicação, não comprovação do domínio. Próximos passos: após #16/#17, implementar/validar Facility, associação N:N, órgão gestor, garagem de referência, geofence e segregação; testes de garagem compartilhada/exclusiva e negativas entre órgãos. Caso não exista execução ativa, a classificação de WIP recomendada é Todo; preservar o status recém-atualizado até conciliação com o responsável.

### #22
**In progress — alocação temporal integrada; escalas completas pendentes de aceite.**

[Core PR #40](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/40) merged; evidência histórica da fatia de alocação: 45 testes/883 asserções e suíte específica 6/30. Próximos passos: validar gerar/copiar escalas diária, semanal, quinzenal e mensal, ordem de chegada e substituições, conflitos motorista/veículo, empréstimo e vigência, auditoria, PWA motorista e interação com sessão em curso. Dependências #17/#20/#24; não duplicar alocação já integrada.

### #24
**In progress — prioridade imediata de estabilização do gate.**

[Core PR #81](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/81) já merged em `community` (`4eceee0`): suíte local 227 testes/2343 asserções PASS em UTC, porém 4 erros de concessão/alocação quando PHP America/Sao_Paulo e PostgreSQL UTC, também na base. [Core PR #85](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/85) permanece rascunho, reporta CI 226/2340 PASS, PHPUnit local NOT RUN. Próximos passos: comparar #81/#85 com a cabeça atual de `community` antes de decidir eventual sobreposição; reexecutar matriz de fusos com PostgreSQL descartável, preservar regra de CNH e validar concorrência, exclusividade, retirada/devolução/substituição e liberação. Coordenar #20/#22. Não considerar todos os gates aprovados.

### #25
**In progress observado — desenvolvimento/validação pendente; execução específica não comprovada.**

Decisão funcional de 28/12: fotos e odômetro obrigatórios na retirada e devolução; GPS somente durante sessão ativa. Próximos passos: em conjunto com #17/#24, verificar implementação atual, testes de captura/ausência/invalidez, acesso privado, vínculo etapa/veículo/sessão, retenção, consistência de km e GPS indisponível; validar dispositivo físico HTTPS e sincronizar MASTER/ADR via #6. #59 acompanha a homologação, sem duplicar a implementação. Sem PR aberto específico ou atribuição na fotografia atual; recomendar Todo caso não exista execução ativa, sem sobrescrever status recente.

### #26
**In progress observado — central parcial; aceite organizacional pendente.**

Evidência histórica: central e histórico do supervisor, 3 testes/127 asserções em SQLite e build PWA; Hub #54, Core #8 e PWA #3 merged, o que não comprova escopo municipal/setorial na candidata atual. Próximos passos: validar consultas autorizadas por órgão, consolidação municipal, presença/frota/retorno, histórico e acesso a fotos reais de sessões #24/#25, com #17 e publicação #59. Manter #89 (layouts/widgets/TV) separado. Sem PR aberto específico ou atribuição na fotografia atual; recomendar Todo caso não exista execução ativa, sem sobrescrever status recente.

### #47
**Done / closed — encerramento anterior à presente triagem, preservado.**

Confirmados Hub #46→community, #48→integration e #49→main merged. O checklist histórico ainda tem itens não marcados relativos à promoção, testes de referências válida/ausente/inexistente/a PR e decisão de check. Não presumir que os itens restantes foram provados: reconciliar evidências de validação, revisão e checks na issue de trabalho #45, que segue aberta, preservando a proteção vigente. Não reabrir automaticamente nem alterar checklist histórico.

### #61
**Done / closed — encerramento anterior à presente triagem, preservado.**

Confirmados Core [#13](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/13), PWA [#9](https://github.com/sertaodigitalorg/VEREDAS-PWA/pull/9) e Edge [#5](https://github.com/sertaodigitalorg/VEREDAS-Edge/pull/5) merged em `main`; a mensagem histórica de PRs abertos está desatualizada. Core #13 também incluiu candidata do gestor conforme seu título. Registrar como pendência documental a conciliação dos links/revisões/checks e da validação de token do Actions indicada no comentário anterior; não declarar a validação de runtime comprovada. Coordenar com #45/#83, sem reabrir ou promover automaticamente.

### #59
**In review — manter aberta, publicação dependente de aceite.**

Confirmados Hub #54/#55 merged para `community` e #58 merged para `integration`. Isso não comprova homologação física. Próximos passos após #25/#26 e dependências #17/#24: identificar a composição da candidata efetivamente implantada, testar supervisor com escopo, câmera/fotos/odômetro e GPS ativo no dispositivo HTTPS, dados sintéticos, negativas de acesso, GPS indisponível, API/build/regressão e evidência da versão/ambiente. Registrar aceite e documentação no Acervo. Não encerrar nem promover sem evidência.

### #84
**Done / closed — encerramento anterior à presente triagem, preservado.**

Confirmados Core [#39](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/39) e [#44](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/44) merged para `community`; evidências reportadas: 7 testes/146 asserções e regressão 21/510. Hub #100 integrou candidata da #85. Permanecem dois critérios históricos desmarcados (DoD integral e publicação); aceite HTTPS/promoção e PENDING_SYNC Acervo/GPT_SOURCE/Source Pack devem ser conciliados no acompanhamento da #85 com #82/#83. Não reabrir automaticamente nem presumir homologação concluída.

## Progresso e critérios de reporte
- A01: inventário e revalidação 13/13 (100% da triagem).
- A02: 9/9 issues de trabalho verificadas em desenvolvimento (100% da conferência); zero movimentos executados pelo agente, pois já estavam nessa coluna. Classificação fina de #18/#25/#26 condicionada a confirmar execução.
- A03: 9/9 registros de desenvolvimento publicados e relidos (100%).
- A04: 4/4 situações reconciliadas e comentadas (100% da conferência); #59 preservada In review, três Done previamente encerradas pelo responsável. Não significa aceite de todos os critérios.
- A05: memória nesta branch; PR exclusivamente documental e revisão/CI pendentes. Não confundir progresso da reorganização com percentual de implementação. Para cada issue de software, apurar percentual a partir de critérios aceitos por evidência, SHA e ambiente; evitar estimativa artificial. Nos relatórios de execução informar etapa, concluídos/total, percentual, bloqueios e próximo passo.

## Impacto cruzado e validação
- Base técnica Hub community: `718ca53fbe60bf0ca9293aecafbf9b13d005bbc9`. Consultados AGENTS/CONTRIBUTING, política #83 e roteamento SDKA; Skill VEREDAS inactive (não ativada). A fonte funcional permanece o MASTER do Drive; decisões registradas nas issues não implicam alteração dessa fonte.
- Alteração exclusivamente documental e de acompanhamento das issues, sem mudança de software, arquitetura, segurança, permissões, configuração, API, schema, CI, hardware/Edge ou gitlinks. Não há dados reais de pacientes ou evidências privadas. N/A: testes de software unitários/funcionais, regressão, integração, migração, build, offline, hardware e segurança de runtime; N/A: manuais de usuário/instalação/operação/manutenção, ADR e release notes de software, pois não altera comportamento. Validação documental: referências das 13 issues/comentários e PRs pela API, consistência dos estados e exemplos positivos/negativos do validador de governança, distinguir evidência histórica de candidata exata.
- Acervo, GPT_SOURCE e Source Pack: PENDING_SYNC, sem escrita confirmada nesta atividade; responsável pelo handoff: mantenedor documental/Guardiões (a designar). Após revisão do PR, conciliar registro técnico com o MASTER autorizado e registrar links/versões; não alegar sincronização já realizada.

- Gate documental em snapshot parcial de oito arquivos do SHA base, sem checkout completo: `make validate-governance` PASS, seis documentos e exemplos positivos/negativos conferidos. O validador não testa a memória nova diretamente; estados/comentários e referências foram conferidos separadamente pela API. A candidata deve ser verificada após commit; CI e revisão humana não são substituídos.
