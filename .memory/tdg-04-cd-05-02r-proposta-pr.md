# Proposta de Pull Request — CD-05.2R

Destino: `community`
Origem: `fix/cd-05-02r-publicacao-transacional-v2`
Título: `fix(deploy): consolidar publicação transacional com contrato de homologação v3`

## Corpo proposto

### Contexto

Reconcilia o publicador transacional histórico do PR #75, o contrato v2 dos PRs #115/#116/#117/#120 e a topologia inventariada na homologação. Não cria um terceiro publicador.

### Mudanças

- recupera Gateway, backup/clone, journal, ledger, fases e recuperação;
- preserva checksum, candidata exata, recibo, manifesto e artefatos por tentativa;
- evolui o protocolo para v3 com identidade determinística do conjunto operacional;
- fixa volumes/redes por configuração municipal, compara mounts ativos e sincroniza `homologacao.env` com os volumes resultantes após recuperação física;
- falha no preflight, antes de qualquer efeito operacional, quando dependência ou configuração obrigatória está ausente, inválida ou duplicada;
- não emite recibo parcial ou manifesto de sucesso se a serialização falhar após a ativação;
- representa quatro PWAs em composição independente e registra-os como preservados;
- mantém Hub independente do Edge e migrations históricas/gitlinks intactos;
- adiciona ADR-0004, documentação, testes e plano de transição.

### Critérios de aceite

Contrato/identidade fail-closed; banco novo e atualizado; backup/restauração/clone; recuperação; Gateway 503/liberação; quatro PWAs; recibo/manifesto schema 3; regressões GOV-04/gitlinks/candidata; nenhum recurso real afetado.

### Testes

Executados localmente: 63/63 testes Python; contrato do publicador em 10/10 cenários; suítes shell de backup, Compose, Gateway, orquestração, transição, rollback, trava, migrations e configuração do Hub; sintaxe Bash; ShellCheck dos scripts operacionais; `actionlint`; conferência dos hashes protegidos e gitlinks. A prova Docker integrada descartável foi repetida até o recibo v3 e aprovou banco novo, publicação normal, falha em simulação, recuperação física em novos volumes, sincronização de `homologacao.env`, publicação subsequente, volume histórico sentinela e sequências PostgreSQL. A prova integrada local usa um shim determinístico de `jq` porque o WSL não possui `jq`; complementarmente, a validação direcionada final foi executada sem shim, em container descartável `docker:cli` com `jq-1.8.2` real (`/usr/bin/jq`), aprovando 3/3 cenários: recibo v3 estruturado e validado campo a campo, protocolo v2 rejeitado antes de qualquer chamada ao Docker e checksum divergente bloqueado antes do `docker load`. A identidade operacional final do conjunto real versionado é `sha256:16bfb0aec10f968cc8be2d5159f7990df06e546a09fe296d9e032f8e277db381`. No host operacional, `jq` real continua sendo pré-requisito e sua ausência falha no preflight. A validação local não autoriza VPS, deploy ou migration real; CD-05.2B e CD-05.2D permanecem NO-GO sem autorização específica.

### Riscos e transição

v2 e v3 são incompatíveis. Workflow e conjunto instalado exigem transição atômica, backup recente, cópia externa, restauração isolada, congelamento e autorização CD-05.2D. Não promover para `integration` antes disso.

Issues: #45, #68, #83, #109, #119

Não fecha #45, #68, #83, #85, #109 ou #119. Não altera Rulesets, não certifica GOV-04 integralmente e não autoriza merge, SSH, alteração da VPS, backup real, migration real, deploy, promoção ou bypass. Parecer técnico: GO para revisão dos Guardiões Digitais, condicionado aos checks nativos do GitHub; NO-GO operacional para CD-05.2B/CD-05.2D sem autorização específica.
