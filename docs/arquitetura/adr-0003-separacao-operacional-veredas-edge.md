# VEREDAS-HUB-ADR-0003 — Separação operacional do VEREDAS-Edge

- **Status da decisão:** APPROVED — aprovação definitiva por Wellington Carvalho em 16/12/2026
- **Status da implementação:** PENDING VALIDATION
- **Publicação:** branch documental `docs/tdg04-separacao-operacional-edge` para `community`, aguardando revisão e merge pelo fluxo institucional; merge não autorizado nesta etapa
- **Data:** 2026-12-16
- **Relacionados:** TDG-04, GOV-04, issue central sertaodigitalorg/VEREDAS#45, issue VEREDAS#6, VEREDAS-HUB-ADR-0002 e registro TDG-04.01
- **Identificação institucional aprovada:** `VEREDAS-HUB-ADR-XXXX`, `VEREDAS-CORE-ADR-XXXX`, `VEREDAS-PWA-ADR-XXXX` e `VEREDAS-EDGE-ADR-XXXX`. Cada repositório mantém sua própria sequência numérica. ADRs históricas não serão renumeradas; o prefixo institucional deve ser usado nas novas referências para evitar ambiguidade entre repositórios.
- **Disponibilidade confirmada em leitura:** não há VEREDAS-HUB-ADR-0003 nas árvores remotas `community`, `integration` ou `main` do Hub. Em `community` e `integration` consta apenas `docs/arquitetura/adr-0002-monitoramento-e-checklists.md`; na `main` não foi localizado arquivo ADR. Também não foi localizada ocorrência de `VEREDAS-HUB-ADR` na organização. Portanto, `VEREDAS-HUB-ADR-0003` é a identificação definitiva aprovada para esta decisão.

## Contexto

O VEREDAS evoluiu como workspace com quatro repositórios e três stacks Docker independentes: Hub, Core, PWA e Edge. O perfil central de implantação já entrega somente Core e PostgreSQL, sem serviço Edge. Ao mesmo tempo, gitlinks, Makefile da raiz, scripts de stacks, documentação, cenários integrados e o checkout recursivo dos workflows do Hub ainda tratam o Edge como parte da composição padrão. Core e PWA também possuem referências ao Edge: endpoint de sincronização, cadastro de dispositivos, estratégia edge-first com fallback web e textos operacionais.

Essa mistura cria risco de interpretar o Edge como dependência operacional obrigatória do produto central, embora a operação municipal central deva funcionar sem hardware embarcado. Também mistura ciclos de build, homologação e distribuição que têm ritmos, ambientes e riscos diferentes: servidor central, canais web/PWA e dispositivos embarcados.

## Decisão

O ecossistema passa a possuir duas frentes complementares.

### Plataforma central

- `VEREDAS` como Hub: governança, documentação transversal, composição aprovada, contratos e registro de versões compatíveis.
- `VEREDAS-Core`: API, administração, regras centrais, banco de dados e infraestrutura central.
- `VEREDAS-PWA`: canais web/PWA centrais e operacionais.
- CI/CD integrado do produto central.

### Plataforma embarcada

- `VEREDAS-Edge`: gateways, firmware, RFID, NFC, GPS, sensores, operação offline e sincronização. Raspberry Pi, ESP32 e demais dispositivos são capacidades previstas ou candidatas; só devem ser descritos como homologados quando constarem de matriz de homologação aprovada, com dispositivo, arquitetura, versão e evidências.
- Build, instalação, homologação, versionamento e distribuição próprios.
- CI/CD independente do produto central.

O Edge não é dependência operacional obrigatória do Hub, do Core ou do PWA. A integração ocorre por APIs, protocolos e contratos versionados. O Hub pode registrar versões compatíveis do Edge sem exigir sua execução local.

## Governança compartilhada

A separação operacional não separa a governança. Permanecem nos quatro repositórios:

- GitHub Free para organização com repositórios públicos;
- GitHub Native First, KISS e YAGNI;
- Rulesets e Guardiões Digitais;
- Pull Requests, issues vinculadas, proveniência das promoções e checks obrigatórios;
- fluxo feature/fix para community, integration e main;
- distribuição municipal independente;
- proibição de desenvolver aplicações paralelas de governança.

O Edge permanece como primeiro piloto da correção de governança da TDG-04.02, independentemente da separação operacional.

Não deve ser criada aplicação paralela de governança. A arquitetura mínima preservada para a TDG-04.02 usa recursos nativos do GitHub, quatro cópias equivalentes da governança nos repositórios oficiais, validação agregada por SHA, proveniência determinística, permissões mínimas, diagnóstico sanitizado e testes positivos e negativos. Workflow reutilizável, Merge Queue e publicador personalizado não fazem parte desta rodada documental nem devem ser introduzidos na TDG-04.02 sem decisão arquitetural própria.

## CI de componente e CI de produto

- **CI de componente** valida um repositório isoladamente: testes, build, lint, contratos e artefatos próprios de Core, PWA ou Edge.
- **CI de produto central** valida a composição aprovada Hub/Core/PWA, incluindo compatibilidade entre Core e PWA e smoke test de instalação central sem Edge. Não deve depender de artefatos do Edge.
- **CI/CD embarcado** valida e distribui o Edge por arquitetura e dispositivo, sem depender de deploy central simultâneo.
- Testes integrados Core/PWA/Edge e testes de contrato são complementares e opcionais para a liberação central, salvo incompatibilidade de contrato explicitamente registrada.

## Autonomia municipal e capacidades

Cada município ou instância autorizada mantém autonomia para escolher a versão aprovada da plataforma central, administrar seu CI/CD, credenciais, ambiente, janela de atualização e retorno, conforme a governança de publicação. A adoção do Edge é decisão separada, vinculada ao parque de dispositivos e à homologação embarcada; sua ausência não bloqueia a implantação central.

Capacidades previstas, documentadas ou em desenvolvimento não equivalem a capacidades efetivamente homologadas. Homologação exige versão identificada, ambiente ou dispositivo definidos, critérios de aceite, evidências e registro de limitações. Em especial, hardware, firmware, RFID, NFC, GPS, sensores e OTA só devem ser apresentados como homologados quando houver matriz e evidências correspondentes; OTA não é obrigatória no MVP embarcado.

## Consequências

- O produto central deve poder ser instalado e executado sem o Edge.
- A ausência do Edge não deve impedir funcionalidades centrais que não dependam de hardware embarcado.
- Referências ao Edge no Core e no PWA devem ser opcionais, configuráveis e com fallback central quando aplicável.
- Contratos Edge-Core e Edge-PWA precisam de versão, dono, schema, exemplos, simuladores, mocks e fixtures.
- Testes de contrato podem usar simuladores; homologação de hardware físico exige matriz específica por dispositivo e arquitetura.
- Atualizações OTA não são obrigatórias no MVP embarcado.
- Gitlinks e submódulos não são removidos por esta ADR. Qualquer remoção futura exige decisão separada, inventário atualizado e plano de migração.
- A composição registrada pelo Hub passa a ser referência de compatibilidade e governança, não prova de dependência de runtime.

## Limites desta decisão

Esta ADR não autoriza, por si só:

- remoção de gitlinks ou submódulos;
- alteração funcional, de Docker Compose ou de workflows;
- alteração de Rulesets, permissões ou checks obrigatórios;
- fechamento de PRs, merge, push, deploy ou acesso à VPS;
- bypass administrativo ou remoção temporária de checks;
- merge ou promoção desta publicação documental.

Os bloqueadores e PRs experimentais existentes permanecem preservados, incluindo Core PR #45 (BLOCKED) e VEREDAS PRs #91, #92, #93, #95 e #96. Revalidação em leitura em 16/12/2026: o Core PR #48 consta MERGED às 23:56:04 UTC, merge `c8c451c3350910817e6ee749ec94e2062f683448`, divergindo do snapshot anterior em que estava aberto e BLOCKED. Esta ADR não autoriza fechamento de PRs, merge, remoção temporária de checks obrigatórios, bypass administrativo ou qualquer transição de Ruleset. A dependência circular de adoção da correção no Core deve ser tratada em Technical Decision Gate específico, separado da publicação documental e da TDG-04.02.

## Critérios de conformidade

1. Instalação central sobe e passa smoke tests sem checkout, build ou execução do Edge.
2. PWA resolve contexto central sem Edge e só usa contexto embarcado quando configurado e disponível.
3. Core aceita operação central sem dispositivos Edge cadastrados ou sincronizando.
4. Edge opera offline após carga válida e sincroniza por contrato versionado quando houver conectividade.
5. CI de componente valida cada repositório; CI de produto central valida Hub/Core/PWA sem depender de artefatos do Edge; CI/CD embarcado não depende de deploy central.
6. Matriz de compatibilidade Hub/Core/PWA/Edge é registrada por versão ou commit, sem transformar compatibilidade em dependência obrigatória.
7. Documentação, manuais e cenários distinguem operação central, operação embarcada e cenários integrados opcionais.
