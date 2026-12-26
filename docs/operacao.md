# Operacao Geral do Workspace

## Objetivo

Centralizar a operacao das plataformas central e embarcada do VEREDAS. Hub, Core e PWA formam o produto central, instalavel e executavel sem o Edge; o VEREDAS-Edge e a plataforma embarcada, com build, instalacao, homologacao, versionamento e distribuicao proprios. A operacao conjunta das stacks e um cenario integrado opcional, nao pre-requisito do produto central. Veja a [VEREDAS-HUB-ADR-0003](arquitetura/adr-0003-separacao-operacional-veredas-edge.md) e o [registro TDG-04](tdg-04-registro-separacao-edge.md).

Para publicações remotas, consulte a [governança de publicação e ambientes](governanca-publicacao.md).
Para a primeira instalação do Core, siga o [perfil de produção](../deploy/core/README.md).

## Comandos da raiz

Use na raiz do checkout, em qualquer caminho:

- `make up-all`: sobe Core, Edge e VEREDAS-PWA para desenvolvimento ou validacao integrada opcional;
- produto central sem Edge: suba individualmente as stacks `VEREDAS-Core` e `VEREDAS-PWA` pelos respectivos Makefiles;
- plataforma embarcada: suba a stack `VEREDAS-Edge` pelo seu Makefile, sem exigir deploy central simultaneo;
- `make down-all`: derruba VEREDAS-PWA, Edge e Core;
- `make status-all`: mostra o estado das tres stacks;
- `make logs-all`: mostra logs consolidados das tres stacks;
- `make up-pwa`: sobe apenas a stack VEREDAS-PWA;
- `make down-pwa`: derruba apenas a stack VEREDAS-PWA;
- `make status-pwa`: mostra o estado da stack VEREDAS-PWA;
- `make logs-pwa`: mostra os logs da stack VEREDAS-PWA.

Os wrappers `bash scripts/wsl-stacks.sh status` no WSL e `.\scripts\wsl-stacks.ps1 status` no PowerShell usam o checkout onde estao instalados e verificam a presenca das tres stacks antes de executar. Consulte o [README](../README.md) para os pre-requisitos, instalacao do Make e atualizacao segura da referencia SDKA. Comandos de subida, parada ou reinicio alteram servicos reais e exigem confirmacao do ambiente e autorizacao.

## Quando operar pela raiz

- validacao integrada opcional entre Core, Edge e PWAs web;
- sincronizacao ponta a ponta e testes de contrato entre as frentes;
- revisao de documentacao geral, cenarios e scripts compartilhados;
- registro de composicao compativel entre versoes centrais e embarcadas, sem transformar compatibilidade em dependencia obrigatoria.

## Quando operar dentro de cada pacote

- instalacao, CI/CD e operacao do produto central (Core e PWA), sem Edge;
- manutencao especifica da API, admin, banco ou integracoes do Core;
- manutencao especifica do hub web e dos PWAs independentes em `VEREDAS-PWA`;
- build, instalacao, homologacao por dispositivo e arquitetura, distribuicao e manutencao do `local-api` e da operacao offline do Edge.

## Referencias especificas

- Core: [VEREDAS-Core/README.md](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/main/README.md)
- Edge: [VEREDAS-Edge/README.md](https://github.com/sertaodigitalorg/VEREDAS-Edge/blob/main/README.md)
- VEREDAS-PWA: [VEREDAS-PWA/README.md](../VEREDAS-PWA/README.md)
