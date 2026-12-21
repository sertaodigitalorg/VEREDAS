# Proposta de Pull Request — CD-05.2R

Destino: `community`
Origem: `fix/cd-05-02r-publicacao-transacional-v2`
Título: `fix(deploy): reconciliar publicação transacional com contrato de homologação v2`

## Corpo proposto

### Contexto

Reconcilia o publicador transacional histórico do PR #75, o contrato v2 dos PRs #115/#116/#117/#120 e a topologia inventariada na homologação. Não cria um terceiro publicador.

### Mudanças

- recupera Gateway, backup/clone, journal, ledger, fases e recuperação;
- preserva checksum, candidata exata, recibo, manifesto e artefatos por tentativa;
- evolui o protocolo para v3 com identidade determinística do conjunto operacional;
- fixa volumes/redes por configuração municipal e compara mounts ativos;
- representa quatro PWAs em composição independente e registra-os como preservados;
- mantém Hub independente do Edge e migrations históricas/gitlinks intactos;
- adiciona ADR-0004, documentação, testes e plano de transição.

### Critérios de aceite

Contrato/identidade fail-closed; banco novo e atualizado; backup/restauração/clone; recuperação; Gateway 503/liberação; quatro PWAs; recibo/manifesto schema 3; regressões GOV-04/gitlinks/candidata; nenhum recurso real afetado.

### Testes

Executados localmente: 63/63 testes Python; suítes shell rápidas de contrato, backup, Compose, Gateway, orquestração, transição, rollback, trava e migrations; sintaxe Bash; `actionlint`; conferência dos hashes protegidos e gitlinks. A prova Docker integrada executou migrations, backup, restauração, clone, ativação e health checks, mas permanece PARTIAL porque não foi repetida até a emissão do recibo após os ajustes finais. O ShellCheck conserva alertas históricos nos testes importados, sem bloqueio novo identificado.

### Riscos e transição

v2 e v3 são incompatíveis. Workflow e conjunto instalado exigem transição atômica, backup recente, cópia externa, restauração isolada, congelamento e autorização CD-05.2D. Não promover para `integration` antes disso.

Issues: #45, #68, #83, #109, #119

Não fecha #45, #85, #109 ou #119. Não altera Rulesets, não certifica GOV-04 integralmente e não autoriza deploy.
