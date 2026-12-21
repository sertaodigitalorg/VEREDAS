# TDG-04 / CD-05.2R — Reconciliação arquitetural

Data: 2026-12-20
Branch: `fix/cd-05-02r-publicacao-transacional-v2`
Base: `community 0fd9cb4a4dcc5aea62c14694ddc4a84457cc0fed`

## Resultado executivo

Classificação final desta rodada: **PARTIAL**. A implementação local reconcilia o publicador transacional do PR #75 com a integridade do contrato v2, evoluído justificadamente para v3 pelo ADR-0004. As 63 regressões Python e as suítes shell rápidas passaram. A prova Docker integrada chegou à liberação do conjunto saudável, mas falhou ao serializar o recibo porque o WSL não dispunha de `jq`; os ajustes posteriores não foram reexecutados de ponta a ponta. Nenhuma operação remota, VPS, push, PR, merge, Ruleset, migration em ambiente real ou alteração de gitlink foi executada.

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
- CD-05.2R: implementação local concluída com classificação PARTIAL; resta repetir a prova Docker integrada completa.
- CD-05.2B: NO-GO sem autorização específica.
- CD-05.2D: NO-GO até revisão/publicação e backup/restauração autorizados.
- CD-06, CD-07, CD-08: NO-GO operacional; nenhuma promoção/Ruleset.
