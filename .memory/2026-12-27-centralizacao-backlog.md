# Centralização do backlog VEREDAS — 27/12/2026

## Decisão e execução autorizadas

Registro técnico complementar às issues [#83](https://github.com/sertaodigitalorg/VEREDAS/issues/83) e [#45](https://github.com/sertaodigitalorg/VEREDAS/issues/45). ORG-01/02/03/04 autorizados: transferir somente Core #74 e #75, classificar Todo, documentar e auditar os demais repositórios sem transferir outras issues. Não autoriza alterações de runtime, merge, deploy, rulesets ou configuração dos ambientes.

| Origem | Registro central | Status confirmado na interface GitHub |
| --- | --- | --- |
| VEREDAS-Core #74 | [VEREDAS #160](https://github.com/sertaodigitalorg/VEREDAS/issues/160) | Todo |
| VEREDAS-Core #75 | [VEREDAS #161](https://github.com/sertaodigitalorg/VEREDAS/issues/161) | Todo |

Transferência nativa, títulos, descrições, critérios e labels preservados. Ambas visíveis na lista central. Implementações e gates de software pendentes.

## Inventário de issues abertas nos satélites após a transferência

| Issue | Escopo | Rastreabilidade central | Ação |
| --- | --- | --- | --- |
| [Core #26](https://github.com/sertaodigitalorg/VEREDAS-Core/issues/26) | ADRs de sessão, RBAC e frota | #2, #6, #24, #25 | Manter; revisar vínculo/centralização em decisão separada |
| [PWA #14](https://github.com/sertaodigitalorg/VEREDAS-PWA/issues/14) | Origem HTTPS e aceite móvel Motorista | #2, #23 | Manter; revisar vínculo/centralização em decisão separada |
| [Edge #8](https://github.com/sertaodigitalorg/VEREDAS-Edge/issues/8) | Identidade e sincronização Edge | #2, #6, #24 | Manter; revisar vínculo/centralização em decisão separada |

Consulta GitHub REST de issues abertas excluindo PRs: uma issue por satélite. As três estão explicitamente referenciadas na issue central #2, encaminhadas pelo PR #97; nenhuma foi movida ou fechada. A presença em outras views/projetos não foi certificada. Nenhuma decisão sobre transferência adicional.

## Impacto cruzado / PENDING_SYNC

- Origem técnica: instruções e política #83 do Hub; base `a2e520c6df4df569df331d6012f353e30b8568ee`. Instruções atuais dos três componentes já referenciam issue central e política #83; nenhuma mudança de software ou de checks.
- Destinos: Acervo Institucional VEREDAS, GPT_SOURCE e Source Pack. PENDING_SYNC até revisão e confirmação da versão técnica; responsável: Guardiões Digitais / mantenedor documental (a designar). A Skill específica VEREDAS consta como inactive na SDKA; não ativá-la por esta atividade.
- Handoff: após aprovação do PR documental, localizar o registro canônico de governança do VEREDAS no Acervo, conciliar a regra de backlog único e as referências #160/#161; regenerar derivados somente após leitura/revisão dos MASTERS, devolver links e versão confirmada. Não alegar sincronização antes dessa evidência.
- Manuais do cidadão, instalação, operação de runtime, manutenção, ADR de arquitetura e notas de release de software: N/A; nenhuma alteração de comportamento, arquitetura, API, banco, deploy ou hardware. Testes unitários/funcionais de produto: N/A para este PR exclusivamente documental; validação documental exigida.
