# Parecer Formal do Gate (`[G09]` / `#14`) — Validação SDKA e Cross-Layer Impact Check

- **Data da revisão:** 2026-12-24
- **Issue central:** `#14` (`[G09] Validação final do Gate e Skill VEREDAS`)
- **Gate pai:** `#2` (`[VER-00] MVP 1.0 — Technical Decision Gate e plano integrado`)
- **Base avaliada (`VEREDAS/community`):** `910c3de`
- **Veredito formal atual:** **HOLD / APROVAÇÃO CONDICIONADA** *(não emitir PR de ativação final enquanto os bloqueios da Seção 4 permanecerem abertos)*.

---

## 1. Matriz consolidada dos Gates (`G01`–`G09`)

| Gate | Issue | Status da issue | Evidências / PRs vinculados | Situação atual |
|---|---|---|---|---|
| **VER-00** | `#2` | `OPEN` | `VEREDAS #97` (aberto, verde), `VEREDAS-PWA #21` (aberto, 3/3 verdes), `#119` (**FECHADA** via `#120`/`#122`/`#125`) | Parcial — aguarda revisão humana dos PRs abertos |
| **G01** | `#6` | `OPEN` | ADRs `0002`–`0005` versionados em `docs/arquitetura/` | **Pendente** — falta aprovação formal dos ADRs e encerramento da auditoria |
| **G02** | `#7` | `OPEN` | `VEREDAS-Core #33` (aberto, verde) | Aguardando revisão humana e merge |
| **G03** | `#8` | `OPEN` | `VEREDAS-PWA #15` (aberto, verde) | Aguardando revisão humana e merge |
| **G04** | `#9` | `OPEN` | `VEREDAS #98` (aberto, `7f81ac9`, conflitos resolvidos) | Aguardando revisão humana e merge |
| **G05** | `#10` | `OPEN` | Workflows CI de PRs (`#106`) integrados; guarda Doctrine ativa em `VEREDAS` | **Pendente** — falta formalizar o encerramento dos critérios de G05 |
| **G06** | `#11` | `OPEN` | `VEREDAS-Core #51` (**MERGED**, promovido em `9090efd6`), `VEREDAS-Edge #11` (**MERGED**), `VEREDAS-Edge #15` (promoção aberta, verde) | Código integrado em `community`; aguarda aprovação de `Edge #15` e validação embarcada |
| **G07** | `#12` | `OPEN` | Testes unitários PWA (`#107`) e CI (`#106`) integrados | **Pendente** — falta concluir testes comportamentais e integração offline completa |
| **G08** | `#13` | `OPEN` | `VEREDAS #132` (`a985b01`, perfil enxuto + procedimento de recuperação) | Aguardando revisão humana e merge |
| **G09** | `#14` | `OPEN` | Este parecer formal (`docs/parecer-gate-g09-sdka.md`) | **HOLD** — condicionado ao fechamento dos gates anteriores |

---

## 2. Auditoria das Skills SDKA versionadas

Foram conferidos os arquivos de governança e skills existentes na revisão `910c3de` de `VEREDAS/community`:

- `AGENTS.md` e `.github/copilot-instructions.md`: presentes e alinhados ao fluxo `community` → `integration` → `main` e rastreabilidade por issue.
- `.github/skills/veredas-stack-ops/SKILL.md` (+ `references/stack-map.md`, `scripts/wsl-stacks.sh`): presente; depende do merge de `VEREDAS #98` (`G04`) para consolidar a reprodutibilidade WSL sem caminhos fixos.
- `.github/skills/veredas-sync-diagnostics/SKILL.md` (+ `references/sync-checklist.md`): presente; deve ser revalidada após a promoção de `VEREDAS-Edge #15` (`G06`) para refletir o contrato v1 autenticado e o tratamento de colisão `409`/dead-letter.

---

## 3. Cross-Layer Impact Check

| Camada | Impacto observado na revisão atual | Ação requerida |
|---|---|---|
| **Workspace / Hub (`VEREDAS`)** | Publicador transacional v4 (`#120`/`#122`/`#125`), guardas Doctrine e gitlinks ativas; `VEREDAS #130` pronto para promoção (`community` → `integration`). | Aprovar e mergear `#130`, `#97`, `#98`, `#99`, `#132`; avaliar fechamento do rascunho obsoleto `#75`. |
| **Core (`VEREDAS-Core`)** | Segurança de APIs/sync (`#51`), painel/aba Gestor (`#60`/`#62`) e validação CPF/CNH (`#27`) já integrados; `#61` promovido para `integration`. | Aprovar PRs pendentes (`#33`, `#34`, `#40`, `#43`, `#44`, `#50`) conforme prioridade do gate. |
| **PWA (`VEREDAS-PWA`)** | Sessão e atalhos do Portal do Gestor (`#22`) integrados; `#21` (mesma origem HTTPS) 3/3 verde. | Aprovar `#15`, `#16` e `#21`; homologar instalação, câmera, GPS e áudio em celular físico HTTPS. |
| **Edge (`VEREDAS-Edge`)** | Segurança `local-api` (`#11`) e CI (`#12`) integrados em `community`; promoção `#15` aberta para `integration`. | Aprovar `Edge #15` e validar fluxo offline/sync em dispositivo embarcado (G07). |
| **Deploy / CI / Governança** | Checks `Issues vinculadas`, `Origem e autoria da promoção`, `Validar regressão de gitlinks` e `Testes da guarda Doctrine` operantes. | Manter proteção de branch sem bypass (`--admin` proibido). |
| **Fontes externas (Acervo / Drive / GPT_SOURCE)** | `PENDING_SYNC` — sem escrita automatizada confirmada no manual oficial do Google Drive. | Executar sincronização institucional autorizada antes da ativação final do Gate. |

---

## 4. Critérios bloqueantes para ativação final (`G09`)

Conforme o critério de aceite da issue `#14` (*"Parecer formal e PR de ativação somente se todos os critérios forem satisfeitos"*), a emissão do PR de ativação final fica **bloqueada** até o cumprimento integral de:

1. Encerramento formal de **G01 (`#6`)**, **G05 (`#10`)** e **G07 (`#12`)**.
2. Revisão humana e merge dos PRs abertos de **G02 (`Core #33`)**, **G03 (`PWA #15`)**, **G04 (`VEREDAS #98`)**, **G06 (`Edge #15`)**, **G08 (`VEREDAS #132`)** e **VER-00 (`VEREDAS #97`, `PWA #21`)**.
3. Homologação em celular físico com HTTPS (instalação PWA, câmera, GPS e áudio) e validação de restauração isolada em janela coordenada.
4. Sincronização das fontes institucionais (Acervo / Google Drive / `GPT_SOURCE`).

## 5. Riscos residuais
- Ativar o Gate ou promover para `main` antes da conclusão de G01, G05 e G07 comprometeria a rastreabilidade de ADRs e a cobertura de integração offline do Edge.
- A ausência de sincronização do manual oficial no Google Drive mantém divergência documental entre o repositório e o acervo institucional.
