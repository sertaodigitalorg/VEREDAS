# Índice Oficial de ADRs e Consolidação da Auditoria (`[G01]` / `#6`)

- **Data da consolidação:** 2026-12-26
- **Issue central:** `sertaodigitalorg/VEREDAS#6` (`[G01] Governança: registrar auditoria e aprovar ADRs`)
- **Gate pai:** `#2` (`[VER-00] MVP 1.0 — Technical Decision Gate e plano integrado`)
- **Base avaliada (`VEREDAS/community`):** `47f1382`
- **Status da Skill VEREDAS no SDKA:** **INATIVA** *(preservada sem alteração unilateral do SDKA, conforme restrição da issue `#6`)*.

---

## 1. Catálogo de ADRs versionados (Padrão Institucional)

Padrão institucional aprovado em 16/12/2026: `VEREDAS-HUB-ADR-XXXX`, `VEREDAS-CORE-ADR-XXXX`, `VEREDAS-PWA-ADR-XXXX` e `VEREDAS-EDGE-ADR-XXXX` (ADRs históricas não são renumeradas).

| Identificador | Arquivo | Escopo resumido | Status formal | PR / Referência |
|---|---|---|---|---|
| `VEREDAS-CORE-ADR-0001` | `VEREDAS-Core/docs/arquitetura/0001-presenca-online-motoristas.md` | Presença online da sessão de autenticação do motorista (heartbeat 30s / janela 2 min) | **Proposto** *(aguarda aprovação formal)* | `VEREDAS-Core #2`, `VEREDAS-PWA #2` (**MERGED**) |
| `VEREDAS-HUB-ADR-0002` | `docs/arquitetura/adr-0002-monitoramento-e-checklists.md` | Central de Monitoramento, checklists de saída/retorno e GPS operacional | **Proposto / Integrado em código** | `VEREDAS #54`, `#55`, `#59` |
| `VEREDAS-HUB-ADR-0003` | `docs/arquitetura/adr-0003-separacao-operacional-veredas-edge.md` | Separação operacional e ciclo de vida independente do `VEREDAS-Edge` | **APPROVED** *(16/12/2026)* | `VEREDAS #104` (**MERGED**) |
| `VEREDAS-HUB-ADR-0004` | `docs/arquitetura/adr-0004-publicador-transacional-contrato-v3.md` | Publicador transacional de homologação (contrato v3 — histórico) | **Histórico / Superado por ADR-0005** | `VEREDAS #122` (**MERGED**) |
| `VEREDAS-HUB-ADR-0005` | `docs/arquitetura/adr-0005-publicador-transacional-contrato-v4-gestor.md` | Publicador transacional v4 integrando Core + Portal do Gestor na mesma transação | **Proposto / Integrado em homologação** | `VEREDAS #125`, `#130` (**MERGED**) |
| Propostas TDG-MVP | `docs/arquitetura/propostas-adr-gate-mvp.md` | Hierarquia organizacional, vigências semiabertas, delegação e decisões do Gate MVP | **Proposto** *(implementação fundacional integrada em `Core #40`)* | `VEREDAS #97` (**MERGED**), `VEREDAS-Core #40` (**MERGED** `1f098a1a`) |

---

## 2. Gates A / B / C (Proposta de governança sem alterar SDKA)

- **Gate A (Decisão Arquitetural e Governança):** ADRs versionados sob prefixo institucional, rastreabilidade obrigatória por `Issues:`/`Publicação:` (`GOV-04`) e separação operacional do Edge (`ADR-0003`) formalizada. *Pendência:* aprovação formal dos ADRs ainda em estado **Proposto** (`Core-0001`, `HUB-0002`, `HUB-0005`, `propostas-adr-gate-mvp.md`).
- **Gate B (Qualidade, Segurança e Migrações):** CI automatizado nos 3 componentes (`#106`), auditoria PWA (`#8`/`PWA #15`), segurança de APIs/sync (`#11`, encerrada), cabeçalhos HTTP (`#105`), login público sem credenciais (`#86`/`#87`), perfil enxuto e recuperação (`#13`/`#132`) e guardas Doctrine/gitlinks ativas.
- **Gate C (Homologação Funcional e Aceite Municipal):** frente diagnóstica `#139` (`HML-00*`) e piloto Saúde Marizópolis-PB (`#138`), com validação em celular/TV físicos HTTPS e treinamento (`HML-13`) antes da ativação final do Gate (`G09` / `#14`).

---

## 3. Cross-Layer Impact Check

| Camada | Situação consolidada em 26/12/2026 |
|---|---|
| **Workspace (`VEREDAS`)** | `community=47f1382`, `integration=950b89e`; governança `Issues vinculadas`, `Origem e autoria`, guarda de gitlinks e guarda Doctrine operantes. |
| **Core (`VEREDAS-Core`)** | `community=1f098a1a` (inclui `#40`, `#50`, `#64`, `#65`), promoção `Core #67` (`4/4` verde) aberta para `integration`; `Core #33` (`#7`, `4/4` verde) e `Core #66` (`#21`) abertos em `community`. |
| **PWA (`VEREDAS-PWA`)** | `community=c2d7a3c` (inclui `#15`, `#16`, `#21`, `#22`, `#23`), promoção `PWA #24` aberta para `integration`. |
| **Edge (`VEREDAS-Edge`)** | `Edge #11`, `#12` e `#15` integrados em `integration`; autonomia e ciclo independente preservados conforme `ADR-0003`. |
| **SDKA / Skills** | Skill `veredas` permanece **inativa** até conclusão integral de `G09` (`#14`); nenhuma alteração unilateral no SDKA. |

---

## 4. Matriz de sincronização institucional (`PENDING_SYNC`)

| Destino | Estado | Pendência registrada |
|---|---|---|
| Acervo Institucional (Drive MASTER) | `PENDING_SYNC` | Aguarda aprovação formal dos ADRs propostos e janela de atualização autorizada. |
| `GPT_SOURCE_VEREDAS.md` (`2026-12-11-VEREDAS-PAPEIS-GPT-SOURCE`) | `PENDING_SYNC` | Conta atual com acesso somente visualização no Google Docs; requer permissão de edição ao responsável autorizado. |
| `GPT_SOURCE_PACKS` | `PENDING_SYNC` | Depende da atualização prévia de `GPT_SOURCE_VEREDAS.md`. |
| `SD-Knowledge` (`products.yaml`, `repositories.yaml`, `knowledge.yaml`, Skill `veredas`) | `PENDING_SYNC` | Somente após fechamento dos gates e autorização explícita da coordenação. |

## 5. Riscos residuais
- A ausência de aprovação formal explícita nos ADRs ainda marcados como **Proposto** mantém aberto o critério de aprovação integral de `G01`.
- A pendência de acesso de edição no `GPT_SOURCE_VEREDAS.md` mantém divergência entre o repositório GitHub e o derivado no Google Drive até execução da sincronização autorizada.
