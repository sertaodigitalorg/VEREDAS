# Handoff local — CD-05.2R

Branch/worktree isoladas criadas a partir de `community 0fd9cb4`. Lote #85, piloto Edge, branches institucionais, gitlinks e GOV-04 não foram tocados. Implementação e validação local concluídas; consultar os relatórios CD-05.2R nesta pasta.

Validação direcionada final executada sem shim, em container descartável `docker:cli` com `jq-1.8.2` real (`/usr/bin/jq`), aprovando 3/3 cenários: recibo v3 estruturado e validado campo a campo, protocolo v2 rejeitado antes de qualquer chamada ao Docker e checksum divergente bloqueado antes do `docker load`. Identidade operacional final do conjunto real versionado: `sha256:16bfb0aec10f968cc8be2d5159f7990df06e546a09fe296d9e032f8e277db381`.

Parecer: GO técnico para push exclusivamente da branch `fix/cd-05-02r-publicacao-transacional-v2`, criação de PR para `community` com o título `fix(deploy): consolidar publicação transacional com contrato de homologação v3`, referências às issues #45, #68, #83, #109 e #119 e revisão dos Guardiões Digitais, condicionado aos checks nativos do GitHub. O push dessa branch não aciona workflow de deploy; no PR para `community`, o job `publicar` de `homologacao.yml` permanece inativo porque exige evento `push` em `integration`, além de `VEREDAS_HOMOLOGACAO_ENABLED=true`.

Continuam proibidos merge, SSH, alteração da VPS, backup real, migration real, deploy, promoção, alteração de Rulesets e bypass. CD-05.2B e CD-05.2D permanecem NO-GO operacional sem autorização específica.

PENDING_SYNC: Acervo Institucional, GPT_SOURCE_VEREDAS, GPT_SOURCE_PACKS e SD-Knowledge. A Skill VEREDAS permanece inactive.
