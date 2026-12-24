# Papéis, escopos e portal do cidadão

O registro funcional “Papéis, escopos e acesso do cidadão”, de 11/12/2026, complementa a baseline no acervo VEREDAS, em `04_REQUISITOS_E_ESPECIFICACOES`. Este guia liga a decisão ao backlog técnico. A revisão de arquitetura, migração e contratos passa pelo [gate #2](https://github.com/sertaodigitalorg/VEREDAS/issues/2) e pela [revisão de ADRs #6](https://github.com/sertaodigitalorg/VEREDAS/issues/6).

## Papéis propostos para implementação

| Papel | Abrangência |
| --- | --- |
| `ROLE_USER` | Base de autenticação. Concessões explícitas habilitam o acesso funcional. |
| `ROLE_ADMIN` | Administração técnica. Suporte com acesso a dados identificáveis exige concessão temporária e auditoria. |
| `ROLE_GESTOR` | Gestão por escopo municipal, setorial ou de unidade. Transportes pode atuar transversalmente na mobilidade. Visão geral prioriza indicadores agregados. Detalhes identificáveis dependem de permissão específica. |
| `ROLE_SUPERVISOR` | Coordenação da operação no município ou nos órgãos concedidos. Supervisões setoriais podem se reportar à municipal. |
| `ROLE_MOTORISTA` | Execução das próprias atribuições. Lotação, autorização temporária e sessão operacional têm vigências e efeitos distintos. |
| `ROLE_AUDITOR` | Consulta conforme mandato, escopo e finalidade. Evidências privadas exigem acesso específico. |
| `ROLE_CIDADAO` | Área autenticada do portal. O vínculo verificado habilita consulta ou ação sobre cada pessoa e recurso autorizados. |

Cada ação protegida exige que uma concessão válida cubra os critérios de autorização aplicáveis. A checagem cabe ao servidor, inclusive para acesso direto à API. Uma garagem compartilhada reúne recursos fisicamente e preserva o escopo de cada órgão.

O acesso do cidadão contempla registros próprios e vínculos validados com pacientes ou alunos. Acompanhante é uma atribuição da viagem. A concessão a terceiro pode ser limitada a uma viagem e tem escopo, vigência e auditoria. Um paciente pode ser atendido sem conta. Na Educação, o aviso de ausência no transporte pertence à data e aos trechos escolhidos. A frequência continua sendo registrada pela escola. A localização escolar limita-se à viagem ativa autorizada.

## Entregas e dependências

| Entrega | Issue | Sequência |
| --- | --- | --- |
| Contas, concessões, gestão e supervisão por escopo | [#17](https://github.com/sertaodigitalorg/VEREDAS/issues/17) | Fundação de autorização. Validar a transição das contas do gestor, da supervisão e do motorista. |
| Cadastro, lotação e empréstimo de motoristas | [#20](https://github.com/sertaodigitalorg/VEREDAS/issues/20), [#22](https://github.com/sertaodigitalorg/VEREDAS/issues/22) | Integração com escalas e [sessões #24](https://github.com/sertaodigitalorg/VEREDAS/issues/24). |
| Conta de cidadão e validação de vínculos | [#76](https://github.com/sertaodigitalorg/VEREDAS/issues/76) | Depende da autorização. Alinhar métodos de login com [#34](https://github.com/sertaodigitalorg/VEREDAS/issues/34). |
| Transporte sanitário e acesso de terceiro | [#77](https://github.com/sertaodigitalorg/VEREDAS/issues/77) | Depende dos vínculos do portal e do fluxo de viagens e passageiros de Saúde. |
| Embarque escolar e aviso de ausência | [#78](https://github.com/sertaodigitalorg/VEREDAS/issues/78) | Depende dos vínculos do portal e dos eventos de viagem escolar. Pode evoluir em paralelo com Saúde. |
| Localização no trajeto escolar | [#79](https://github.com/sertaodigitalorg/VEREDAS/issues/79) | Depende da entrega escolar e da homologação da fonte de localização e das regras de exposição. |

## Impacto por componente

- **Core.** Inventariar autorização existente e transição de contas. Implementar escopos, concessões e revogação por recurso. Validar com testes sintéticos de isolamento entre órgãos, módulos e titulares.
- **PWA.** Evoluir os canais existentes e preservar o fluxo autorizado de motorista e supervisor. As telas do cidadão consomem as permissões e os dados autorizados pelo Core.
- **Edge.** Avaliar impacto no contrato de eventos escolares ou na origem da posição apenas nas entregas que dependem desses recursos. Validar estado offline e atrasos de sincronização nesses fluxos.
- **Acervo funcional.** Validar prazos, comprovantes, verificadores e campos de cada jornada antes da homologação. A sincronização do GPT_SOURCE derivado está registrada em [#6](https://github.com/sertaodigitalorg/VEREDAS/issues/6).

Os registros de 11/12/2026 planejam as entregas. A inspeção do Core fixado em `community` nessa data encontrou `ROLE_USER`, `ROLE_ADMIN` e `ROLE_SUPERVISOR` na entidade de conta e autenticação de motorista própria. Os contratos de migração e a aplicação das novas concessões serão validados nas respectivas issues.
