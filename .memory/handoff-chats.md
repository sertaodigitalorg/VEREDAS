# Handoff local — CD-05.2R

Branch/worktree isoladas criadas a partir de `community 0fd9cb4`. Lote #85, piloto Edge, branches institucionais, gitlinks e GOV-04 não foram tocados. Implementação e validação local concluídas; consultar os relatórios CD-05.2R nesta pasta.

Validação direcionada final executada sem shim, em container descartável `docker:cli` com `jq-1.8.2` real (`/usr/bin/jq`), aprovando 3/3 cenários: recibo v3 estruturado e validado campo a campo, protocolo v2 rejeitado antes de qualquer chamada ao Docker e checksum divergente bloqueado antes do `docker load`. Identidade operacional final do conjunto real versionado: `sha256:16bfb0aec10f968cc8be2d5159f7990df06e546a09fe296d9e032f8e277db381`.

Parecer: GO técnico para push exclusivamente da branch `fix/cd-05-02r-publicacao-transacional-v2`, criação de PR para `community` com o título `fix(deploy): consolidar publicação transacional com contrato de homologação v3`, referências às issues #45, #68, #83, #109 e #119 e revisão dos Guardiões Digitais, condicionado aos checks nativos do GitHub. O push dessa branch não aciona workflow de deploy; no PR para `community`, o job `publicar` de `homologacao.yml` permanece inativo porque exige evento `push` em `integration`, além de `VEREDAS_HOMOLOGACAO_ENABLED=true`.

Continuam proibidos merge, SSH, alteração da VPS, backup real, migration real, deploy, promoção, alteração de Rulesets e bypass. CD-05.2B e CD-05.2D permanecem NO-GO operacional sem autorização específica.

PENDING_SYNC: Acervo Institucional, GPT_SOURCE_VEREDAS, GPT_SOURCE_PACKS e SD-Knowledge. A Skill VEREDAS permanece inactive.

## Atualização CD-05.2D.02C — issue #127

Branch corretiva `fix/cd-05-02d-v4-transacao-gestor`, baseada em `origin/community` `3f416f5b3974d11f33c168a6770f7ee01ef7ec4f`. As referências remotas de `integration` (`4859ac22e970c135bbd4fd0a6d507ddbc8fd2ba3`) e `main` (`b04d2487c4316021429b6bc3fe093f3747b66266`) foram reconfirmadas sem alteração. Workspace principal, lote #85, piloto Edge, submódulos e gitlinks foram preservados; Core e PWA foram inicializados na worktree corretiva somente nos commits já fixados para validação.

Correção implementada sem contrato v5: protocolo v4 de seis campos preservado; Portal do Gestor integrado ao journal e ativado/validado antes da liberação do Gateway; estados anterior e candidato registrados; `PWA_GESTOR_IMAGE` persistida atomicamente; `publicacao-state/current` passou a registrar `manager_image`; consistência entre `current`, ambiente persistente e container verificada; validação funcional por rota interna e marcador `data-portal="manager"`; rollback do Gestor verificável, com Gateway fechado, journal preservado e ausência de recibo de sucesso se a restauração não for confirmada; primeira adoção de `current` legado tratada sem valores presumidos; recibo e manifesto schema 4 representando o estado consolidado; teste de origens PWA integrado ao workflow CD-04/CD-05; ADR-0005, documentação operacional, procedimento de atualização da VPS existente, rollback da instalação e estratégia de adoção do gate confiável preparados.

Identidade operacional do conjunto corrigido: `sha256:6052c937ed685e749a3d42117ecba082a6a35e2cac187e90331f4cdce4d6fc33`.

Validações locais concluídas: ShellCheck sem avisos nos scripts alterados e no teste de origens; actionlint do workflow CD-04/CD-05; matriz HML-T01 a HML-T30 aprovada; teste de origens PWA aprovado; contrato do publicador aprovado em 10/10 cenários; teste do orquestrador aprovado; certificação transacional descartável completa aprovada, incluindo primeira adoção de `current` legado, publicação normal, falha de simulação, recuperação física, reexecução segura, publicações consecutivas com image IDs distintos de Core e Gestor, preservação de volume histórico e sequências PostgreSQL. Recursos descartáveis da certificação foram limpos. O marcador funcional foi confirmado no commit fixado do PWA `d950b632bdde6e117d80a2fad6cd7daeef503eb8`.

Estado: correção pronta para commit e push exclusivamente da branch corretiva e abertura de PR para `community`, com avaliação dos checks nativos. O validador schema 4 ainda não está adotado em `integration` e `main`; a candidata não aprova a si mesma. Merge, promoção para `integration` ou `main`, instalação v4 na VPS, deploy, migration real e alterações de Rulesets, variáveis remotas, secrets, credenciais, `authorized_keys` ou sudoers permanecem pendentes de autorização institucional específica.

PENDING_SYNC: Acervo Institucional, GPT_SOURCE_VEREDAS, GPT_SOURCE_PACKS e SD-Knowledge.

## Atualização de auditoria — issue #127 (2026-12-24)

Esta atualização substitui, para o estado atual, o parágrafo “Estado” acima; os registros anteriores foram preservados como histórico.

- O PR #128 foi mesclado em `community` em 2026-12-23T03:25:31Z, com head `ce5ef0ebc5f0f3d30634d5ac39fec4e15a189ccb` e merge commit `ba74b73afdeb90ae0e8c567b5ec8617a4bfa27df`. Todos os checks nativos registrados no PR passaram; `Publicar no iContainer` permaneceu `skipping` no contexto do PR.
- Referências auditadas: `community` em `910c3de04b7b194ed2e6687073af3d409df8a61f`, `integration` em `e8efd54911caadb5c54aca1a08ac0a1e85c22898` e `main` em `b04d2487c4316021429b6bc3fe093f3747b66266`.
- Depois do PR #128, os PRs #129, #121 e #114 também foram mesclados em `community`. O PR #130, de `community` para `integration`, permanece aberto e `BLOCKED` aguardando revisão, embora seus checks tenham passado; ele não foi aprovado nem mesclado nesta auditoria.
- O validador schema 4 e os workflows do gate já estão presentes em `community` e `integration`, com os mesmos blobs nas duas branches. Eles ainda não estão adotados em `main`, onde esses arquivos não existem e o publicador permanece na versão anterior ao contrato v4. A candidata, portanto, ainda não pode aprovar a si mesma para promoção a `main`.
- A identidade operacional histórica do conjunto corrigido no PR #128 permanece `sha256:6052c937ed685e749a3d42117ecba082a6a35e2cac187e90331f4cdce4d6fc33`. Após a alteração do Gateway no PR #129, a identidade recalculada dos blobs atuais de `community` e `integration` é `sha256:aec2e76f54e9860933b4fb02daa7f6dacd46ef0692c9493e2ab9d4a45c7cdf5c`.
- Na verificação local desta auditoria, o Docker estava disponível (cliente e servidor 29.9.3), mas `jq`, ShellCheck e actionlint continuavam ausentes no PATH local. Isso não invalida as validações anteriormente registradas, mas deve continuar registrado como limitação local, sem declaração indevida de PASS para ferramentas não executadas nesta rodada.
- Permanecem pendentes: adoção revisada do gate schema 4 em `main`; eventual inclusão autorizada de `Homologação da candidata exata` em `required_status_checks`; homologação real e instalação/atualização coordenada do conjunto v4 na VPS; deploy e migration reais; e qualquer alteração de Rulesets, variáveis remotas, secrets, credenciais, `authorized_keys` ou sudoers. Essas ações continuam dependentes de autorização institucional específica.
- A issue #127 permanece aberta. Esta atualização documental não fecha a issue, não aprova nem mescla o PR #130, não promove branches e não executa deploy ou alteração na VPS.

PENDING_SYNC: Acervo Institucional, GPT_SOURCE_VEREDAS, GPT_SOURCE_PACKS e SD-Knowledge.
