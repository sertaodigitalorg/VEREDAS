# VEREDAS Workspace

Workspace operacional do VEREDAS, organizado em duas frentes complementares e com governanca compartilhada:

- Plataforma central: `VEREDAS` como Hub, `VEREDAS-Core` com Symfony, administração Twig/Bootstrap e PostgreSQL (Redis, MQTT, pgAdmin e IA no ambiente de desenvolvimento), e `VEREDAS-PWA` com os canais web/PWA independentes. O Compose de desenvolvimento inclui aluno, motorista, monitor, paciente e gestor; o perfil de homologação do Hub mantém aluno, motorista, supervisor e gestor. O produto central deve poder ser instalado e executado sem o Edge.
- Plataforma embarcada: `VEREDAS-Edge`, com `local-api`, MQTT, SQLite embarcado, operacao offline e sincronizacao por APIs, protocolos e contratos versionados. O Edge possui build, instalacao, homologacao, versionamento e distribuicao proprios.

A resolucao `edge-first` do PWA e opcional e deve manter fallback no Core web quando nao houver Edge disponivel.

## Modelo de repositorios

O workspace passa a trabalhar com quatro repositorios relacionados:

- `VEREDAS`: Hub de governanca, documentacao transversal, contratos, composicao compativel e CI/CD do produto central;
- `VEREDAS-Core`: repositorio independente do Core, clonavel sozinho para servidor, API e administracao central;
- `VEREDAS-PWA`: repositorio independente do frontend Angular/PWA central, em `https://github.com/sertaodigitalorg/VEREDAS-PWA.git`;
- `VEREDAS-Edge`: repositorio independente da plataforma embarcada, clonavel sozinho para dispositivo embarcado, operacao offline e testes de hardware.

O vinculo recomendado entre eles e por `git submodule`, nao por fork.

### Quando usar cada repositorio

- desenvolvimento integrado: clonar `VEREDAS` com seus submodulos;
- deploy ou teste apenas do Core: clonar somente `VEREDAS-Core`;
- deploy ou teste apenas do Edge: clonar somente `VEREDAS-Edge`;
- deploy ou teste apenas de frontend/PWA: clonar somente `VEREDAS-PWA`.

### Clonagem recomendada

- workspace completo: `git clone --recurse-submodules https://github.com/sertaodigitalorg/VEREDAS.git`
- baixar submodulos depois: `git submodule update --init --recursive`
- somente Core: `git clone https://github.com/sertaodigitalorg/VEREDAS-Core.git`
- somente Edge: `git clone https://github.com/sertaodigitalorg/VEREDAS-Edge.git`
- somente PWA: `git clone https://github.com/sertaodigitalorg/VEREDAS-PWA.git`

### Fluxo de manutencao

- evolucoes proprias do Core devem ser commitadas e publicadas em `VEREDAS-Core`;
- evolucoes proprias do Edge devem ser commitadas e publicadas em `VEREDAS-Edge`;
- evolucoes proprias do PWA devem ser commitadas e publicadas em `VEREDAS-PWA`;
- o repositorio `VEREDAS` registra a composicao compativel dos componentes, alem de scripts e documentacao compartilhada. Os gitlinks atuais sao referencia de compatibilidade e desenvolvimento, nao dependencia operacional obrigatoria do produto central em relacao ao Edge; qualquer remocao futura exige decisao e migracao proprias.

## Documentacao

- a documentacao compartilhada do workspace fica centralizada diretamente em `docs/`, sem indices intermediarios
- arquitetura integrada do workspace: [docs/arquitetura-geral.md](docs/arquitetura-geral.md)
- operacao integrada das stacks: [docs/operacao.md](docs/operacao.md)
- manual do usuario geral: [docs/manual-usuario.md](docs/manual-usuario.md)
- papéis, escopos e backlog do portal do cidadão: [docs/papeis-escopos-portal-cidadao.md](docs/papeis-escopos-portal-cidadao.md)
- manual do operador funcional: [docs/manual-operador-funcional.md](docs/manual-operador-funcional.md)
- manual de suporte tecnico: [docs/manual-suporte-tecnico.md](docs/manual-suporte-tecnico.md)
- matriz de implantacao tecnica: [docs/matriz-implantacao-tecnica.md](docs/matriz-implantacao-tecnica.md)
- projeto VEREDAS-PWA: [VEREDAS-PWA/README.md](VEREDAS-PWA/README.md)
- cenarios de teste integrados: [docs/cenarios-teste.md](docs/cenarios-teste.md)
- Core: [VEREDAS-Core/docs/README.md](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/main/docs/README.md)
- Edge: [VEREDAS-Edge/docs/README.md](https://github.com/sertaodigitalorg/VEREDAS-Edge/blob/main/docs/README.md)

Esta documentacao compartilhada cobre o que vale para o ecossistema como um todo: arquitetura das plataformas central e embarcada, operacao independente de cada frente, manual do usuario em nivel de plataforma e cenarios integrados opcionais entre Core, PWA e Edge. A decisao esta registrada em [docs/arquitetura/adr-0003-separacao-operacional-veredas-edge.md](docs/arquitetura/adr-0003-separacao-operacional-veredas-edge.md) e o inventario em [docs/tdg-04-registro-separacao-edge.md](docs/tdg-04-registro-separacao-edge.md).

## Operacao padronizada

O fluxo padrao passa pelo WSL com Docker Compose. Os `docker compose` das tres stacks sao independentes e cada stack possui seu proprio `Makefile`. A descrição Twig/Angular registra o código observado; a decisão técnica TD-03 continua sujeita à revisão do [gate](docs/technical-decision-gate-mvp-1.0.md).

No Ubuntu do WSL, instale o Make se ainda nao estiver disponivel: `sudo apt-get update && sudo apt-get install make`. Instale e configure Git e Docker com suporte a `docker compose` conforme as instrucoes oficiais. Clone e inicialize os submodulos em um diretorio de sua escolha; prefira fazer o checkout pelo Git no WSL com finais de linha LF, inclusive nos submodulos. Confirme a configuracao de finais de linha existente antes de clonar; nao altere arquivos locais para normaliza-los sem revisar eventuais modificacoes.

### Makefiles

- raiz: `Makefile`
- Core: `VEREDAS-Core/Makefile`
- Edge: `VEREDAS-Edge/Makefile`
- PWA: `VEREDAS-PWA/Makefile`

### Alvos principais

- `make up-all`: sobe todos os servicos da stack atual;
- `make down-all`: derruba todos os servicos da stack atual;
- `make status`: mostra o estado dos containers da stack atual;
- `make logs`: mostra os logs recentes da stack atual.

Na raiz do workspace:

- `make up-all`: sobe Core, Edge e VEREDAS-PWA para desenvolvimento ou validacao integrada opcional;
- para operar somente o produto central, suba as stacks `VEREDAS-Core` e `VEREDAS-PWA` individualmente, sem exigir o Edge;
- `make down-all`: derruba VEREDAS-PWA, Edge e Core;
- `make status-all`: mostra o estado das tres stacks;
- `make logs-all`: mostra logs das tres stacks;
- `make up-pwa`: sobe apenas a stack VEREDAS-PWA;
- `make down-pwa`: derruba apenas a stack VEREDAS-PWA.

## Scripts WSL

Os wrappers descobrem o checkout a partir da propria localizacao e operam Core, Edge e PWA. No WSL, a partir da raiz:

```bash
bash scripts/wsl-stacks.sh status
```

No PowerShell, a partir da raiz: `.\scripts\wsl-stacks.ps1 status`. Se a politica local bloquear scripts e a politica da organizacao permitir, execute `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\scripts\wsl-stacks.ps1 status`; a opcao vale somente para esse processo e nao substitui politicas de grupo. O wrapper usa a distribuicao WSL `Ubuntu`; ajuste-a localmente se necessario. Troque `status` por `up`, `down`, `restart` ou `logs` conforme a necessidade. `up`, `down` e `restart` afetam containers reais: confirme o ambiente e obtenha autorizacao antes de usa-los.

### Referencia SDKA atualizada sem sobrescrever trabalho

Se ja houver um clone de SD-Knowledge com alteracoes ou outra branch em andamento, preserve-o e crie uma referencia separada em um caminho ainda inexistente:

```bash
git -C "<clone-sdka>" status --short --branch
git -C "<clone-sdka>" fetch origin main
git -C "<clone-sdka>" worktree add --detach "<novo-diretorio-sdka>" origin/main
```

O novo diretorio usa o `origin/main` obtido pelo fetch, sem trocar ou limpar a branch existente. Confira sua revisao com `git -C "<novo-diretorio-sdka>" rev-parse HEAD`. A Skill VEREDAS nao deve ser ativada enquanto seu indice indicar `inactive`.

## Customizacoes de agente

As padronizacoes compartilhadas do time ficam em `.github/`:

- `.github/copilot-instructions.md`
- `.github/agents/veredas-stack-operator.agent.md`
- `.github/skills/veredas-stack-ops/SKILL.md`
- `.github/skills/veredas-sync-diagnostics/SKILL.md`
