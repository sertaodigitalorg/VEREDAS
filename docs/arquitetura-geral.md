# Arquitetura Geral do Workspace

## Objetivo

Definir a visao integrada do VEREDAS como ecossistema com duas frentes complementares e governanca compartilhada: a plataforma central (Hub, Core e PWA) e a plataforma embarcada (Edge). A decisao de separacao operacional de 16/12/2026 esta registrada em [arquitetura/adr-0003-separacao-operacional-veredas-edge.md](arquitetura/adr-0003-separacao-operacional-veredas-edge.md) e o inventario em [tdg-04-registro-separacao-edge.md](tdg-04-registro-separacao-edge.md).

## Blocos principais

Plataforma central:

- `VEREDAS`: Hub de governanca, documentacao transversal, contratos, composicao compativel e CI/CD do produto central;
- `VEREDAS-Core`: contexto central com API Symfony, admin Angular, banco PostgreSQL, Redis, MQTT e integracoes institucionais;
- `VEREDAS-PWA`: canais web/PWA independentes, com fallback web do Core e consumo opcional de contexto do Edge.

Plataforma embarcada:

- `VEREDAS-Edge`: contexto embarcado com `local-api`, SQLite local, MQTT, sensores e fluxo offline-first, com build, instalacao, homologacao, versionamento e distribuicao proprios.

## Relacao entre os componentes

1. O produto central deve poder ser instalado e executado sem o Edge; a ausencia de hardware embarcado nao deve impedir funcionalidades centrais.
2. O Core concentra cadastro mestre, configuracao institucional, filas e governanca operacional.
3. O VEREDAS-PWA publica os canais web e operacionais independentes para aluno, motorista, monitor e paciente, resolvendo contexto central sem Edge e usando contexto embarcado apenas quando configurado e disponivel.
4. O Edge recebe a carga operacional necessaria para execucao local no veiculo ou no no embarcado, persiste eventos localmente e reconcilia com o Core quando houver conectividade.
5. A integracao entre as frentes ocorre por APIs, protocolos e contratos versionados. O Hub pode registrar versoes compativeis do Edge sem exigir sua execucao local; os gitlinks atuais sao referencia de compatibilidade e desenvolvimento, nao dependencia operacional obrigatoria.
6. O workspace principal organiza a visao transversal, sem substituir a documentacao especifica de cada pacote.

## Onde documentar cada assunto

- temas gerais do ecossistema: no [README principal do workspace](../README.md);
- regras e fluxos especificos do Core: [VEREDAS-Core/docs/README.md](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/main/docs/README.md);
- regras e fluxos especificos do Edge: [VEREDAS-Edge/docs/README.md](https://github.com/sertaodigitalorg/VEREDAS-Edge/blob/main/docs/README.md);
- frontend Angular/PWA: [VEREDAS-PWA/README.md](../VEREDAS-PWA/README.md).
