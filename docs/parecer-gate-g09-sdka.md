# Parecer Formal do Gate ([G09] / #14) — Validação SDKA e Cross-Layer Impact Check

- **Atualização:** 2026-12-25 — CD-06.04, consolidação pós-publicação.
- **Issue central:** [#14](https://github.com/sertaodigitalorg/VEREDAS/issues/14); gate pai [#2](https://github.com/sertaodigitalorg/VEREDAS/issues/2).
- **Base avaliada do Hub (community):** `c9db65c16f3aaa20ad5c7b85deaaebc6b709f2f1`.
- **Veredito formal G09:** **HOLD / APROVAÇÃO CONDICIONADA**. A publicação automática em homologação já foi comprovada; não equivale à ativação final da Skill nem à homologação funcional integral.

## 1. Matriz consolidada — posição em 25/12/2026

Todas as issues G01–G09 e VER-00 continuam OPEN na consulta ao GitHub. O estado abaixo distingue trabalho entregue, candidato a merge e aceite do gate.

| Gate | Issue | Evidências | Parecer |
|---|---|---|---|
| VER-00 | #2 | Hub #97 atualizado, aberto para revisão (589508f); PWA #21 MERGED; #119 CLOSED; CD-06.03 PASS operacional | PARTIAL — aceite funcional CD-07 pendente |
| G01 | #6 | ADRs 0002–0005 versionados, 0004 histórico e 0005 v4; DoD #83 integrado nos quatro componentes | PARTIAL — auditoria, decisões remanescentes e sincronização |
| G02 | #7 | Core #33 aberto em draft | Pendente de revisão e proteção de arquivos locais |
| G03 | #8 | PWA #15 aberto em draft | Pendente de revisar dependências e riscos residuais |
| G04 | #9 | Hub #98 aberto em draft, check do gate falho no head anterior | Pendente de correção e validação incremental |
| G05 | #10 | Guarda Doctrine, CI e validação da candidata em PostgreSQL; CD-06.03 simulou em clone antes de publicar | Evidência operacional PASS para a candidata publicada; aceite formal G05 ainda pendente, novas migrations exigem checks próprios |
| G06 | #11 | Core #51 e Edge #11/#12 integrados; Edge #15 aberto, head f26a9d78 com três checks aprovados | Pendente de revisão/promoção independente e aceite do sync embarcado |
| G07 | #12 | CI e testes PWA existentes; PWA #21 incorporado | Pendente de testes comportamentais/offline e dispositivo físico |
| G08 | #13 | Hub #132 MERGED; backup frio/restauração isolada comprovados na CD-06.03 | PASS local para o ponto validado; PARTIAL consolidado (cópia externa, retenção e expurgo adiados) |
| G09 | #14 | Este parecer | HOLD para ativação final da Skill; GO para consolidação e preparação da homologação funcional, dentro das autorizações |

## 2. Evidência operacional e composição

A [Homologação VEREDAS, execução 51760256588, tentativa 2](https://github.com/sertaodigitalorg/VEREDAS/actions/runs/51760256588/attempts/2) aprovou a candidata `950b89e77a1bc2d60e21df294040ed4a8be1164d` em integration. O [job de publicação](https://github.com/sertaodigitalorg/VEREDAS/actions/runs/51760256588/job/160051120619) registra backup frio com checksums, restauração isolada, simulação, schema Doctrine válido, três migrations registradas, health/login/Gateway success e recibo/manifesto schema 4. Core e Gestor publicados; demais componentes preservados. Identidade operacional `sha256:aec2e76f54e9860933b4fb02daa7f6dacd46ef0692c9493e2ab9d4a45c7cdf5c`.

Heads community consultados nesta rodada (não equivalem a gitlinks publicados):

| Componente | SHA |
|---|---|
| Hub | `c9db65c16f3aaa20ad5c7b85deaaebc6b709f2f1` |
| Core | `dc9b4d858f9a836d6f239cde269abe70b9ba7fb9` |
| PWA | `9bf1b59212baf998db08d485cadca2f3ea9707b6` |
| Edge | `f26a9d7882b1d2d6f19b38e5e8a5368aa4440603` |

## 3. Cross-Layer Impact Check atualizado

| Camada | Entregas comprovadas e próximo passo |
|---|---|
| Hub | PRs #130, #131, #132 e #99 MERGED; #75 e PRs temporários de governança encerrados sem merge. #97 e #98 seguem abertos. Consolidar os gitlinks aprovados em PR próprio e somente promover para integration após autorização. |
| Core | PRs #64, #34, #44, #43 e #50 MERGED. #65 (frota) e #40 (organização/RBAC/sessões) precisam de correção de checks Doctrine/testes; #33 em revisão. Não extrapolar o PASS da candidata anterior para essas migrations. |
| PWA | #21 e #16 MERGED em community. #15 em revisão. O contrato v4 publica automaticamente Core e Gestor, não os três demais PWAs; verificar mecanismo de publicação aplicável antes de presumir atualização dos canais. |
| Edge | #10 (DoD #83) integrado; #15 promove a community atual à integration independente. #9 é proposta experimental de manifesto assinado, não requisito vigente do fluxo nativo. Não atrelar o aceite do Hub a promoção/piloto Edge. |
| Deploy/CI | Contrato v4 e checks nativos operacionais para a candidata publicada. Preservar GitHub Native First, GitHub Free público, KISS, YAGNI, GOV-04 PARTIAL e autonomia municipal; sem bypass, mudança de Rulesets ou promoção a main. |
| SDKA e fontes institucionais | Auditoria histórica de AGENTS, Copilot e skills preservada abaixo. A governança #83 já ingressou em community nos quatro repositórios. Skill ainda não autorizada para ativação; Acervo/Drive/GPT_SOURCE/Source Packs/SD-Knowledge PENDING_SYNC. |

## 4. Decisão e pendências

- Não emitir PR de ativação final G09 nem certificar MVP integral enquanto G01–G08 e os critérios da issue #14 não estiverem atendidos. Formalizar G05 e G07 sem repetir verificações históricas válidas.
- Concluir G02–G04, revisão dos PRs de funcionalidade e correções de migrations. CD-07 com dados sintéticos, incluindo HTTPS em celular físico e câmera, GPS/áudio quando aplicáveis. O Edge mantém seu próprio ciclo de homologação embarcada.
- Comprovar cópia externa protegida, retenção e expurgo em decisão separada; o backup/restauração local já foi comprovado. Sincronização institucional permanece pendente.
- A atualização deste parecer é documental. Não executa novos testes, ativa Skill, encerra issues, aprova merge, promove, publica ou altera a VPS.

---

## Registro histórico — posição de 24/12/2026

O texto a seguir preserva a fotografia anterior à CD-06.03 e às consolidações posteriores. Ações e estados daquela data não constituem instruções vigentes; prevalecem as seções acima.

### Parecer Formal do Gate (`[G09]` / `#14`) — Validação SDKA e Cross-Layer Impact Check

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
