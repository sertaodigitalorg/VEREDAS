# Cenarios de Teste do Workspace

## Objetivo

Organizar cenarios de teste das plataformas central e embarcada, sem duplicar a especificacao interna de cada pacote. A plataforma central (Hub, Core e PWA) deve ser testavel sem o Edge; a plataforma embarcada (VEREDAS-Edge) possui cenarios proprios de operacao offline, sincronizacao e homologacao por dispositivo e arquitetura. Cenarios que atravessam Core, PWA e Edge sao integrados e opcionais. Veja a [VEREDAS-HUB-ADR-0003](arquitetura/adr-0003-separacao-operacional-veredas-edge.md) e o [registro TDG-04](tdg-04-registro-separacao-edge.md).

## Cenarios gerais e integrados

Os roteiros abaixo incluem cenarios integrados Core-Edge. Eles nao substituem os smoke tests da instalacao central sem Edge nem a homologacao embarcada por dispositivo.

- educacao ponta a ponta desde ambiente zero ate o uso das telas: [cenarios-teste/educacao-core-edge.md](cenarios-teste/educacao-core-edge.md)
- saude ponta a ponta desde ambiente zero ate o uso das telas: [cenarios-teste/saude-e-modulos.md](cenarios-teste/saude-e-modulos.md)
- login e fluxo do gestor ate gestao de rota: [cenarios-teste/gestor-login-cadastros-rota.md](cenarios-teste/gestor-login-cadastros-rota.md)
- home e paginas publicas navegaveis: [cenarios-teste/home-e-paginas-publicas.md](cenarios-teste/home-e-paginas-publicas.md)

## Primeiro uso recomendado

1. Ler o manual de primeira operacao: [manual-usuario.md](manual-usuario.md)
2. Subir somente a frente a validar e trocar as credenciais demo: Core e PWA para o produto central; Edge apenas para cenario embarcado ou integrado.
3. Executar o roteiro de Educacao.
4. Executar o roteiro de Saude.
5. Registrar a execucao na planilha Markdown: [matriz-teste-funcional.md](matriz-teste-funcional.md), identificando se o cenario e central, embarcado ou integrado.

## Matriz de execucao

- planilha padrao para registrar passo, resultado esperado, evidencia e status: [matriz-teste-funcional.md](matriz-teste-funcional.md)

## Cenarios especificos por frente

- Plataforma central — Core: [VEREDAS-Core/docs/modulos/cenarios-reais-teste.md](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/main/docs/modulos/cenarios-reais-teste.md)
- Plataforma embarcada — Edge: [VEREDAS-Edge/docs/operacao/cenarios-reais-teste.md](https://github.com/sertaodigitalorg/VEREDAS-Edge/blob/main/docs/operacao/cenarios-reais-teste.md)
- Contratos entre frentes: validar com simuladores, mocks e fixtures; hardware fisico exige matriz especifica por dispositivo e arquitetura.
