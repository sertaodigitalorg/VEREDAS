# UI-NAV-01 e UI-CARDS-01 — Memória de continuidade
Data: 01/01/2027 | Produto: VEREDAS Core Admin | UI-NAV-01 implementada em PR em rascunho; UI-CARDS-01 somente em backlog, sem implementação.

## 1. Autorizações e decisões
- A01 auditoria de duplicidade; A02 complementar UI-NAV-01; A03 complementar UI-CARDS-01 em backlog; A04 memória; A05 prompt único para Codex. A06 implementação dos cards não autorizada.
- Diretriz AID: pessoas com atribuições administrativas usam o Core Admin (desktop), com uma navegação única; PWA é canal móvel complementar. Usuários finais não recebem acesso administrativo. A árvore de referência em #88 é Dashboard, Gestão, Operacional, Módulos, Comunicados, IA, Configurações, conta. Ordem e tratamento visual comuns; cada destino depende de autorização efetiva.
- Gestor setorial Saúde do piloto Marizópolis: menu Saúde direto em vez de Módulos, sem Educação. Um módulo = link direto com nome; dois ou mais = dropdown Módulos, somente concedidos; nenhum = item ausente. Não confundir módulo do sistema com link de canal PWA (#161).
- Não codificar nome/conta/cargo, nem presumir que todo ROLE_MANAGER seja Saúde. Modelo de perfis, cargos, vínculos, escopos e concessões editáveis segue #17/#16. Manter as roles atuais. Menu não concede autorização nem altera cards; não apresentar destinos que o backend recusa; se falta política segura, sinalizar bloqueio e solicitar decisão.
- Primeiro menu, depois cards e suas ações. UI-CARDS-01 fica em backlog até autorização específica (sem implementação já autorizada por este documento).
- Registro técnico usa GitHub como MASTER técnico; documentação funcional MASTER Drive a conciliar; Skill veredas consta inactive no knowledge.yaml, contexto institucional SDKA aplicado. PENDING_SYNC a Acervo, GPT_SOURCE e Source Pack; não declarar sincronização.

## 2. Deduplicação — concluída
Inventário realizado pelas coleções GitHub REST issues/pulls com state=all, paginadas até a última página, e busca por termos/variantes menu/navegação/navbar/navigation/sidebar/módulos, dashboard/cards/widgets/customização/layout/full-width/container-fluid, RBAC/permissões/roles/gestor, Saúde/Educação/frota/veículos/motoristas, cadastros prioritários/mapa/acesso rápido/i18n/acentuação. Inspecionados títulos/descritivos, comentários #88/#89, PRs relacionados e código da baseline.
| Repositório | Issues abertas | Issues fechadas | PRs abertos | PRs fechados | Total |
|---|---:|---:|---:|---:|---:|
| VEREDAS (Hub) | 79 | 13 | 5 | 80 | 177 |
| VEREDAS-Core | 1 | 1 | 11 | 68 | 81 |
Total 258 registros únicos (94 issues, 164 PRs). Não havia identificadores UI-NAV-01/UI-CARDS-01 nas issues antes da atualização. Auditoria de duplicidade documental, não de runtime.

| Registro (links) | Título/escopo | Estado no levantamento | Sobreposição | Decisão |
|---|---|---|---|---|
| [Hub #88](https://github.com/sertaodigitalorg/VEREDAS/issues/88) | Administração técnica — reorganizar menu, centralizar cadastros e configurações | open | Em conjunto — navegação | Complementada com UI-NAV-01; sem duplicata |
| [Hub #89](https://github.com/sertaodigitalorg/VEREDAS/issues/89) | Dashboard e painel de monitoramento — catálogo de indicadores e layouts configuráveis | open | Em conjunto — cards/visibilidade | Complementada com UI-CARDS-01; sem duplicata e sem implementação |
| [Hub #17](https://github.com/sertaodigitalorg/VEREDAS/issues/17) / [#16](https://github.com/sertaodigitalorg/VEREDAS/issues/16) | Identidade/autorização e hierarquia | open/open | Parcial — política/matriz/vínculos | Dependências; não implementar aqui |
| [Hub #118](https://github.com/sertaodigitalorg/VEREDAS/issues/118) / [#136](https://github.com/sertaodigitalorg/VEREDAS/issues/136) | Painel de Gestores e política de provisionamento | open/open | Parcial — gestor/CRUD/onboarding | Preservar, não refazer; encaminhar lacunas |
| [Hub #26](https://github.com/sertaodigitalorg/VEREDAS/issues/26) | Dashboard e histórico operacional | open | Parcial — dados/indicadores | Reutilizar consultas e escopo |
| [Hub #168](https://github.com/sertaodigitalorg/VEREDAS/issues/168) / [#169](https://github.com/sertaodigitalorg/VEREDAS/issues/169) / [#171](https://github.com/sertaodigitalorg/VEREDAS/issues/171) | Full Width, shell e grids de dashboard | open/open/open | Parcial — layout, não RBAC | Alinhar sem implementar esses escopos |
| [Hub #161](https://github.com/sertaodigitalorg/VEREDAS/issues/161) | Acessos PWA Hub/Paciente na tela Módulos | open | Independente | Não confundir canais com módulos |
| [Hub #138](https://github.com/sertaodigitalorg/VEREDAS/issues/138) / [#137](https://github.com/sertaodigitalorg/VEREDAS/issues/137) | Piloto Saúde, painel TV básico | open/open | Parcial — homologação | Integrar evidências, não antecipar escopo TV |
| [Hub #141](https://github.com/sertaodigitalorg/VEREDAS/issues/141) / [#146](https://github.com/sertaodigitalorg/VEREDAS/issues/146) | Diagnósticos acesso e dashboards | closed/closed | Parcial — diagnóstico | Não reabrir, não confundir com aceite |
| [Hub #164](https://github.com/sertaodigitalorg/VEREDAS/issues/164) | Publicação hubs #88 e locale #151 | open | Parcial — candidata anterior | Não misturar alteração nova |
| [Core PR #62](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/62) | Aba Gestor, autonomia operacional | closed/merged | Em conjunto — origem menu alternativo | Reutilizar acessos legítimos, não reimplementar CRUD |
| [Core PR #63](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/63) | Correção de escopo dos cadastros do gestor | closed/merged | Parcial — regressão | Preservar |
| [Core PR #32](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/32) / [#79](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/79) | Navegação administrativa, hubs Gestão/Configurações e módulos Admin | closed/closed (#79 merged) | Em conjunto — referência | Reutilizar shell e rotas |
| [Core PR #80](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/80) | Promoção #164 para integration | open | Parcial — candidata anterior | Não alterar |
| [Core PR #37](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/37) / [#43](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/43) | Catálogo/widgets e proteção de escopo | closed/merged | Em conjunto — implementação existente | Reutilizar depois |
| [Core PR #83](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/83) / [Hub PR #176](https://github.com/sertaodigitalorg/VEREDAS/pull/176) | Documentação Full Width | open/open | Parcial — shell | Não alterar |
| [Hub #151](https://github.com/sertaodigitalorg/VEREDAS/issues/151) / [#155](https://github.com/sertaodigitalorg/VEREDAS/issues/155) | Locale raiz / acentuação docs PWA | open/open | Sem relação funcional direta | Manter separadas |

## 3. Baseline e achado técnico inicial
Hub/community: `718ca53fbe60bf0ca9293aecafbf9b13d005bbc9`; Core/community: `9467eda17852ded42538ab85efdd430ff746adc2`. GitHub MASTER técnico, leitura estática no SHA de referência, sem ambiente executado.
- [apps/core-web/templates/admin/layout.html.twig, L17–86](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/9467eda17852ded42538ab85efdd430ff746adc2/apps/core-web/templates/admin/layout.html.twig#L17-L86): bifurcação dos menus; #62 introduziu aba Gestor, #79 padronizou Admin. Configurações tem verificação própria.
- [RegistryController.php, L52–117](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/9467eda17852ded42538ab85efdd430ff746adc2/apps/core-web/src/Controller/Admin/RegistryController.php#L52-L117): hubs de Educação, Operacional e Saúde protegidos como Admin, hub Gestor com verificação específica. [L665–688](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/9467eda17852ded42538ab85efdd430ff746adc2/apps/core-web/src/Controller/Admin/RegistryController.php#L665-L688): encaminhamento e acesso dos cadastros compartilhados.
- [DashboardController.php, L38–50](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/9467eda17852ded42538ab85efdd430ff746adc2/apps/core-web/src/Controller/Admin/DashboardController.php#L38-L50): não Admin é redirecionado. Não basta trocar label, nem é seguro remover guard de Admin. Confirmar rotas, concessões existentes, escopos, dados e redirecionamentos em local. Não alterar cards nem abrir funcionalidade protegida para cumprir aparência.
- Não presumir que a conta real do gestor já possui concessão de módulo nem usar a conta real em testes. Usar fixture análoga. Se não existir concessão/endpoint compatível, registrar bloqueio #17 e pedir autorização específica (não introduzir nova matriz/grant, bypass, role, nem acesso global). Se a navegação parcial não puder cumprir aceite, não declarar concluída.

## 4. Acompanhamento ponderado
O percentual é exclusivo do recorte, não da macro issue nem da implementação histórica. Só concluir uma subatividade com evidência; parcial/blocked/NOT RUN não conta como completa.
| ID | Peso | Estado | Entrega |
|---|---:|---|---|
| NAV-A01 | 10% | DONE | Deduplicação documentada Hub/Core |
| NAV-A02 | 15% | PARTIAL | Inventário completo de navegação, rotas, guard, grants e compatibilidade |
| NAV-A03 | 25% | NOT RUN | Componente/menu comum e destinos existentes |
| NAV-A04 | 20% | NOT RUN | Módulos autorizados 0/1/2+ e links corretos |
| NAV-A05 | 20% | NOT RUN | Testes locais funcionais/unitários, segurança e regressão visual |
| NAV-A06 | 10% | NOT RUN | Registro verificável e evidências |
UI-NAV-01 10% do plano; implementação nova 0%. Sem teste local ou HML executado.

| ID | Peso | Estado | Entrega |
|---|---:|---|---|
| CARDS-B01 | 10% | DONE | Deduplicação e recorte #89 |
| CARDS-B02 | 15% | NOT AUTHORIZED | Inventário cards (dashboard e hubs) |
| CARDS-B03 | 20% | NOT AUTHORIZED | Matriz por ação/recurso/escopo |
| CARDS-B04 | 25% | NOT AUTHORIZED | Visibilidade dinâmica |
| CARDS-B05 | 10% | NOT AUTHORIZED | Backend e proteção de dados |
| CARDS-B06 | 15% | NOT AUTHORIZED | Testes por persona |
| CARDS-B07 | 5% | NOT AUTHORIZED | Evidências e aceite |
UI-CARDS-01 10% de planejamento, 0% nova implementação. A06 não autorizada. Não iniciar B02–B07. Acompanhamento: reportar tabela, percentual acumulado, delta, status, SHA, arquivo/linha, teste, próximo passo e bloqueio em cada marco; não usar % estimado.

## 5. Matriz mínima de aceitação futura (UI-NAV-01)
Todos NOT RUN. Usar dados e contas sintéticos.
| Caso | Persona | Esperado |
|---|---|---|
| N01 | Admin autorizado Saúde+Educação | árvore de referência intacta, dropdown ambos, links existentes e estado ativo |
| N02 | gestor setorial com concessão Saúde | mesma estrutura/ordem, Saúde direto, sem aba Gestor alternativa, somente links e ações do escopo já autorizado; acesso direto Educação negado |
| N03 | gestor setorial Educação | Educação direto, Saúde negada |
| N04 | gestor multivínculo com dois módulos | dropdown só módulos ativos autorizados; escopo não se combina para ampliar autorização |
| N05 | gestor zero módulo ou revogado | item ausente, acesso direto negado, sem dados ou elevação |
| N06 | gestor Saúde | destinos legítimos de veículos/motoristas/supervisão/operacional e Configurações preservados; rotas técnicas não autorizadas negadas |
| N07 | usuário final/anônimo | Core Admin negado conforme política; login/portal não regressam |
| N08 | todas personas autorizadas | conferir 1366/1920 e mobile/responsivo, keyboard/aria, locale, ícones, nenhum 302 indevido/403 em link exibido |
| N09 | todas | preservar rotas anteriores, remember-me/login, PWA público e cards/indicadores existentes; diff não altera cards, role, DB, API ou shell |
Teste local não implica homologação; GATE-01 teste integrado e GATE-02 HTTPS na integration após autorizações independentes. #83/#45. Se falha de autorização ou segregação, status BLOCKED/FAIL.

## 6. Handoff técnico único
Repositório de implementação VEREDAS-Core. O trabalho deve partir de community limpa e atual depois de ler AGENTS, README, SDKA, MASTER funcional e #88/#89/#17/#118/#136/#168/#138. Preservar mudanças alheias e candidata #164. Revalidar deduplicação, aproveitar o que existe. Se execução de código for autorizada na sessão com Codex, somente UI-NAV-01 em branch proposta `fix/issue-88-ui-nav-01` (não criada nesta etapa), PR para community após gate local conforme #83, título com número e título real da issue, corpo Issues e Refs qualificados. Guardas e concessões jamais alterados para ampliar acesso; necessidade de autorização adicional = bloquear e relatar. Não alterar cards, CRUD, roles, escopos institucionais, PWA/Edge, banco, infraestrutura, workflows, gitlinks, produção ou homologação sem autorização própria. Não fazer merge ou promoção; não fechar #88/#89 automaticamente.
Entregáveis: inventário e matriz, diff restrito, testes positivos/negativos, comando/ambiente/contagem/SHA, evidências sanitizadas, riscos/bloqueios, percentuais e atualização desta memória no Hub por processo versionado. Documentação de produto e Acervo após validação, PENDING_SYNC enquanto não conciliados. GitHub Native First/Free; community → integration → main; Guardiões Digitais/proteções vigentes. PR em rascunho se houver bloqueio e autorização de abertura. Adoção institucional e alterações em produção não são autorizadas neste recorte.

## 7. Execução da UI-NAV-01 — atualização em 01/01/2027

### Decisão de autorização

- A liberação de módulos será dinâmica por concessão ativa vinculada à organização, sem regra específica por nome, e-mail ou cargo.
- Inicialmente, a Secretaria de Saúde de Marizópolis deverá receber a concessão do módulo Saúde em sua organização; o administrador do sistema mantém acesso integral. Educação e outros municípios usarão o mesmo mecanismo conforme sua estrutura.
- Nenhuma conta real foi modificada nesta execução. O provisionamento efetivo da concessão inicial permanece pendente de execução autorizada no ambiente correspondente.
- A concessão definida é ação `module_access`, recurso `module`, módulo `health` ou `education`, vinculada a organização ativa, com vigência e revogação respeitadas. Concessões são avaliadas individualmente e nunca combinadas para ampliar acesso.
- A filtragem fina dos registros por órgão continua dependente da issue #17 e não deve ser presumida a partir da exibição do menu.

### Implementação

- Repositório técnico: `sertaodigitalorg/VEREDAS-Core`.
- Branch: `fix/issue-88-ui-nav-01`, criada a partir de `community` em `ec981eb6a60dd01e74d43afa7c882af9c05d5783`.
- Commit candidato: `49ea134c135aea41f1392c4cdce2d2fb567dc6f7`.
- PR em rascunho para `community`: https://github.com/sertaodigitalorg/VEREDAS-Core/pull/90
- Menu administrativo unificado na ordem de referência, filtrado pelas permissões efetivas. O menu legado Gestor foi removido da navegação principal, preservando Painel do Gestor, Gestores, Supervisores, Motoristas, Veículos e solicitações nos destinos permitidos.
- Resolução dinâmica de módulos: nenhum autorizado oculta o item; um autorizado exibe diretamente Saúde ou Educação; dois ou mais exibem o dropdown Módulos somente com os concedidos.
- A mesma autorização é aplicada no backend aos hubs e cadastros de Saúde e Educação, sem conceder `ROLE_ADMIN` aos gestores. Comunicados e IA permanecem restritos a administradores.
- Arquivos alterados ou criados: `README.md`, `docs/modulos/administracao.md`, `RegistryController.php`, `ModuleAccessResolver.php`, `AppExtension.php`, `admin/layout.html.twig`, `admin/_modules_menu.html.twig`, `ModuleNavigationTest.php`, `BlogPublicContentTest.php` e `AppExtensionTest.php`.
- A alteração local preexistente em `apps/core-web/config/reference.php` foi preservada e mantida fora do commit e do PR.

### Testes e evidências

- Nova matriz `ModuleNavigationTest`: 8 testes e 50 asserções aprovados, cobrindo administrador, gestor somente Saúde, gestor somente Educação, gestor com ambos os módulos, gestor sem módulos, concessão revogada, usuário final e visitante, incluindo menu, acesso direto por URL e isolamento entre módulos.
- Suíte PHPUnit completa local em PostgreSQL de testes isolado: 238 testes e 2.446 asserções, sem falhas; 4 testes de `AddUserCommandTest` foram ignorados no Windows por ausência de `stty`, sem relação com o menu, e não foram contabilizados como PASS local.
- Lint Twig: 68 arquivos válidos. Sintaxe PHP validada nos arquivos alterados ou criados.
- CI do PR #90 aprovada no SHA `49ea134c135aea41f1392c4cdce2d2fb567dc6f7`: PHP Lint, Twig Lint e PHPUnit; Migrações Doctrine em PostgreSQL 16; Origem e autoria da promoção; e Issues vinculadas.
- Evidência visual sanitizada desktop/mobile ainda não foi anexada; portanto, não declarar aceite visual completo apenas com os testes automatizados.

### Progresso e gates

| ID | Peso | Estado |
|---|---:|---|
| NAV-A01 | 10% | DONE |
| NAV-A02 | 15% | DONE |
| NAV-A03 | 25% | DONE |
| NAV-A04 | 20% | DONE |
| NAV-A05 | 20% | DONE |
| NAV-A06 | 10% | EM EXECUÇÃO |

- Progresso acumulado da UI-NAV-01: 90%.
- UI-CARDS-01: 0% de implementação, sem subtarefas iniciadas.
- GATE-01: testes automatizados e CI aprovados no SHA candidato; fechamento documental ainda depende desta memória, da atualização do PR com o resultado da CI e da evidência visual sanitizada.
- GATE-02: pendente de autorização específica e implantação da candidata exata.
- Issues #88 e #89 permanecem abertas. Sem merge, promoção, deploy ou alteração em homologação e produção.
