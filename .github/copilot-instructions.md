# VEREDAS Workspace Guidelines

## Workspace Model

- Treat `VEREDAS-Core`, `VEREDAS-Edge`, and `VEREDAS-PWA` as separate WSL Docker stacks.
- Use each stack's `Makefile` for routine operations before inventing ad-hoc commands.
- Use the root `Makefile` or `scripts/wsl-stacks.ps1` when a task spans multiple stacks.

## Architecture

- `VEREDAS-Core` is the central platform: Symfony API e administração Twig/Bootstrap com PostgreSQL. O ambiente de desenvolvimento oferece Redis, MQTT, pgAdmin e IA. O registro da arquitetura observada não substitui a revisão de TD-03.
- `VEREDAS-Edge` is the embedded stack: Node local API, SQLite with WAL, MQTT.
- `VEREDAS-PWA` is the web PWA hub: independent Angular PWAs for aluno, motorista, monitor e paciente with Edge-first and Core-web fallback.
- Edge-to-Core sync must use the Core HTTP endpoint exposed by the Core stack.

## Build And Validation

- Validate focused slices first: `make status`, targeted service logs, narrow builds, then wider stack checks.
- Prefer WSL-native execution for Docker and `make` commands.
- Keep documentation synchronized whenever stack topology, ports, operational commands, or custom workflows change.

## Conventions

- Core main database is PostgreSQL in Docker.
- Edge embedded database is SQLite in the local API container.
- VEREDAS-PWA is maintained in its own repository (`https://github.com/sertaodigitalorg/VEREDAS-PWA.git`) and linked from the workspace.
- Keep shared operational knowledge in `.github/agents` and `.github/skills` so future work stays consistent.

## Shared Rules Governance

- Any rule, convention, or workflow that should apply to all developers must be added first to `.github/copilot-instructions.md`.
- Custom agents in `.github/agents` and skills in `.github/skills` must keep only their task-specific guidance and inherit common product rules from this shared file.
- When a new common rule is introduced, update the relevant agent or skill only if its description, workflow, or constraints must explicitly reflect that shared rule for discovery or execution.
- Avoid duplicating the same global rule in multiple files unless the repetition is necessary to prevent operational mistakes in a specialized workflow.

## Backlog central e visibilidade da equipe

- O repositório `sertaodigitalorg/VEREDAS` é o registro canônico das issues operacionais de Workspace, Core, PWA e Edge; os painéis de acompanhamento do time se concentram nele. Pesquise/reutilize a issue central antes de abrir outra.
- Identifique os componentes por labels `component:workspace`, `component:core`, `component:pwa` e/ou `component:edge`. Preencha o campo de status real do GitHub: `Todo` quando a atividade estiver pronta para iniciar, não apenas na descrição. Mantenha pendências em Backlog conforme planejamento.
- O código e os PRs continuam nos repositórios responsáveis, com referência qualificada à issue central conforme os checks locais. Não crie um segundo backlog paralelo; issues satélites preexistentes devem ser conciliadas por transferência nativa autorizada ou vínculo explícito, sem perder histórico nem duplicar controle.
- Não feche a issue de software automaticamente por merge: aplique a [política de DoD](../docs/definition-of-done-gate-local.md), com evidência local e aceite da homologação aplicável. Para Core/PWA integrados, teste a candidata consolidada em `community` localmente e a versão de `integration` no servidor; publique somente com autorização. Edge mantém a própria homologação independente.
- Vulnerabilidades e dados sensíveis seguem o canal de reporte apropriado, sem exposição no backlog público. GitHub Native First/Free, autonomia municipal e proteções existentes permanecem inalterados.

## Rastreabilidade de contribuições e publicações

Antes de aprovar um PR para `community`, confirme que a descrição tem uma linha `Issues: #12, #34` com uma ou mais issues de trabalho do VEREDAS relacionadas à mudança. Para `integration` e `main`, use uma linha `Publicação: #56` com uma issue do VEREDAS cujo título comece com `Publicação:`. Reutilize a mesma issue nas duas etapas da candidata. Confira se as referências apontam para issues e se a descrição da publicação contém as evidências aplicáveis à etapa.

Veja o registro por etapa em [Governança de publicação](../docs/governanca-publicacao.md).

## Alinhamento e distribuição

- Na promoção do workspace, confira os commits fixados de Core, Edge e PWA contra as respectivas branches `community`, `integration` ou `main`; registre a composição aprovada antes de avançar.
- A homologação da Sertão Digital permanece vinculada à `integration` oficial. A `main` oficial é a origem da versão aprovada; o CI/CD de cada prefeitura, com credenciais e aprovação próprios, é independente.
- Preserve as regras de origem das promoções e não interprete o alinhamento de gitlinks como autorização para alterá-las ou publicar em um ambiente municipal.

## SDKA bootstrap

Read and apply [AGENTS.md](../AGENTS.md) before work; preserve the local operational rules above. Resolve product Skill activation through the SDKA index.

## Definition of Done e gate local (#83)

Toda entrega em desenvolvimento deve observar [DoD e gate local](../docs/definition-of-done-gate-local.md): branch `<tipo>/issue-<numero>-<descricao>` partindo de `community`, PR com número e título da issue central, linha `Issues: #<numero>` para destino `community` e cobertura de testes/documentação aplicável. Evidencie o SHA exato. Testes falhos, pulados ou não executados bloqueiam aprovação; não exigir smoke HTTPS antes do deploy autorizado. Preservar checks, revisões, #45 e o MASTER de cada fonte.
