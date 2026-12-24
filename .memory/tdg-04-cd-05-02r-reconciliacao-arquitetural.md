# TDG-04 / CD-05.2R — Reconciliação arquitetural

Data: 2026-12-20
Branch: `fix/cd-05-02r-publicacao-transacional-v2`
Base: `community 0fd9cb4a4dcc5aea62c14694ddc4a84457cc0fed`

## Resultado executivo

Classificação final desta rodada: **PASS local; NO-GO operacional**. A implementação local reconcilia o publicador transacional do PR #75 com a integridade do contrato v2, evoluído justificadamente para v3 pelo ADR-0004. As 63 regressões Python, o contrato do publicador em 10/10 cenários e as suítes shell de backup, Compose, Gateway, orquestração, transição, rollback, trava, migrations e configuração do Hub passaram, assim como ShellCheck dos scripts operacionais e `actionlint`. A prova Docker integrada descartável foi repetida até o recibo v3 e aprovou banco novo, publicação normal, falha em simulação, recuperação física em novos volumes, sincronização de `homologacao.env`, publicação subsequente, volume histórico sentinela e sequências PostgreSQL. A prova integrada local usa um shim determinístico de `jq` porque o WSL não possui `jq`; complementarmente, a validação direcionada final foi executada sem shim, em container descartável `docker:cli` com `jq-1.8.2` real (`/usr/bin/jq`), aprovando 3/3 cenários: recibo v3 estruturado e validado campo a campo, protocolo v2 rejeitado antes de qualquer chamada ao Docker e checksum divergente bloqueado antes do `docker load`. Nessa fixture direcionada o orquestrador é simulado; a identidade operacional final do conjunto real versionado é `sha256:16bfb0aec10f968cc8be2d5159f7990df06e546a09fe296d9e032f8e277db381`. No host operacional, `jq` real continua sendo pré-requisito e sua ausência falha no preflight. Nenhuma operação remota, VPS, push, PR, merge, Ruleset, migration em ambiente real ou alteração de gitlink foi executada.

A Skill `veredas` permanece `inactive` em SD-Knowledge e não foi usada como autoridade. O relatório solicitado `.memory/tdg-04-cd-05-02c-validacao-doctrine.md` não foi localizado; os fatos de CD-05.2C foram limitados à solicitação, Core e hashes verificáveis.

## Matriz de capacidades

| Capacidade | Fonte histórica | Estado em community | Implementação escolhida | Classificação | Teste |
|---|---|---|---|---|---|
| Gateway e 503 | PR #75 | ausente | overlay + Nginx + marcador atômico | REUTILIZAR | gateway/compose |
| Fases transacionais | PR #75 | ausente | orquestrador histórico | REUTILIZAR | orquestrador/integrado |
| Backup/restauração | PR #75 | ausente | backup frio e clone | REUTILIZAR | backup/integrado |
| Journal/ledger | PR #75 | parcial no v2 | estado persistente + hashes | CONSOLIDAR | migrations/integrado |
| Recuperação por fase | PR #75 | retorno simples de imagem | recuperação histórica | REUTILIZAR | orquestrador/integrado |
| Checksum do pacote | PR #120 | presente | validar antes do load | PRESERVAR | contrato v3 |
| Recibo/manifesto | PR #120 | schema 2 | schema 3 derivado do recibo | ADAPTAR | HML-T01–T30 |
| Identidade operacional | inventário | hash de um script | manifesto determinístico do conjunto | ADAPTAR | HML-T27/contrato |
| Volumes ativos | inventário | nomes Compose | nomes explícitos + comparação dos mounts | ADAPTAR | compose/integrado |
| Redes segregadas | inventário/PR #75 | ausentes | frontend + backend interna | REUTILIZAR | compose/integrado |
| Quatro PWAs | inventário | não representados | composição independente, observada | CONSOLIDAR | HML-T28/T30/integrado |
| Core-only deploy | contrato/inventário | v2 recria Core/db | PWAs não recriados | PRESERVAR | integrado |
| Adoção de baseline | histórico | separada | bloqueada no publicador | DESCONTINUAR no fluxo | operação negativa |
| Edge | ADR-0003 | independente | nenhuma dependência runtime | PRESERVAR | inspeção/gitlinks |

## Decisões

1. Um único publicador oficial, baseado em `orquestrar-homologacao.sh` e `operacoes-homologacao.sh`.
2. Protocolo v3 fail-closed com cinco identidades; não há downgrade silencioso.
3. Composição PWA separada e rede frontend compartilhada por nome explícito.
4. Só Gateway publica loopback; banco permanece backend interna.
5. Banco novo usa migrations reais. Banco existente sem registro/ledger válido bloqueia. Migrations históricas e gitlink Core permanecem intactos.

## Cross-Layer Impact Check

Não há mudança funcional, API ou fluxo de usuário. Há atualização de operação técnica. Sem acesso/autorização de escrita às fontes derivadas/institucionais, ficam `PENDING_SYNC`: Acervo Institucional, GPT_SOURCE_VEREDAS, GPT_SOURCE_PACKS e SD-Knowledge.

## Roadmap

- CD-05.2A e CD-05.2C: evidências de entrada; sem nova intervenção.
- CD-05.2R: implementação e validação local concluídas, incluindo `jq-1.8.2` real sem shim (3/3); GO técnico para push exclusivamente da branch `fix/cd-05-02r-publicacao-transacional-v2`, abertura de PR para `community` e revisão dos Guardiões Digitais, condicionado aos checks nativos do GitHub. O push dessa branch não aciona workflow de deploy; no PR para `community`, o job `publicar` de `homologacao.yml` permanece inativo porque exige evento `push` em `integration` (além de `VEREDAS_HOMOLOGACAO_ENABLED=true`). A transição real continua NO-GO e dependente das janelas CD-05.2B/CD-05.2D autorizadas.
- CD-05.2B: NO-GO sem autorização específica.
- CD-05.2D: NO-GO até revisão/publicação e backup/restauração autorizados.
- CD-06, CD-07, CD-08: NO-GO operacional; nenhuma promoção/Ruleset.
