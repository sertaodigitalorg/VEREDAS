# Technical Decision Gate — MVP 1.0

Data: 2026-12-02. Estado: proposta técnica para revisão; gate de execução pendente.

## Autoridade e evidências

- [Baseline funcional no Drive](https://drive.google.com/file/d/1RGDMFhMf6TBoMBVWtAKZZ9P30JDIVxUv/view).
- [Issue de acompanhamento](https://github.com/sertaodigitalorg/VEREDAS/issues/2).
- [Governança SDKA](https://github.com/sertaodigitalorg/SD-Knowledge/blob/main/docs/TECHNICAL_DECISION_GOVERNANCE.md).
- Workspace main 416f5a0; Core 439cba6; Edge 3d6d11a; PWA 2d24a66. PR de sincronização #4 merged.
- AGENTS dos quatro repos, Skill institucional e contexto VEREDAS inactive consultados. Não localizado ADR versionado na árvore inspecionada; não equivale a inexistência histórica.
- Core composer.json: PHP >=8.4, Symfony 8, Doctrine ORM 3.5, Twig/Bootstrap; API Platform e migrations bundle não declarados. Templates admin confirmam Twig.
- Core security.yaml: login de formulário, CSRF, roles globais; autorização por órgão e autenticação de dispositivos não comprovadas.
- Core SyncController e SyncEvent: envelope, consulta por eventId e restrição única; tratamento de corrida e aplicação de eventos ao domínio não comprovados.
- Core compose: APP_ENV dev, defaults de desenvolvimento, portas publicadas e dependência obrigatória de Ollama. Não apto a produção sem revisão.
- PWA context-resolver.ts: localhost e edge-first, fallback Core; ações de contexto não comprovam operação transacional.
- Edge SQLite WAL/outbox documentados e inspecionados preliminarmente; reconciliação e segurança pendentes.
- Roteiros de teste e testes PHPUnit existentes; nenhuma execução nesta sessão.

## Decisões propostas para aprovação

| ID | Diretriz | Justificativa |
| --- | --- | --- |
| TD-01 | Preservar quatro repos e monólito modular Core | Evitar reescrita |
| TD-02 | PHP 8.4+, Symfony 8, Doctrine, PostgreSQL 16 | Stack existente |
| TD-03 | Admin Twig/Bootstrap; Angular para PWA | Código existente prevalece sobre README |
| TD-04 | API JSON versionada existente; sem adoção obrigatória de API Platform | Preservar contratos |
| TD-05 | Organização hierárquica e RBAC por escopo no backend | ADR-008/009 propostos |
| TD-06 | Cadastros municipais unificados, Facility N:N Organization | ADR-010 proposto e requisitos aprovados |
| TD-07 | Sessão distinta de escala; exclusividade transacional | Evitar dupla alocação |
| TD-08 | Identificadores múltiplos revogáveis; não autenticação | QR/NFC/RFID |
| TD-09 | Core autoritativo para alocação; Edge opcional | Evitar dependência de hardware |
| TD-10 | Imagens versionadas e compose de produção | ADR-011 proposto |
| TD-11 | Manter autenticação Symfony inicialmente; avaliar OIDC depois | Reduzir dependências |
| TD-12 | Evidências privadas e geolocalização por evento | Minimização de dados |

## Contratos e implementação

- Configuração municipal única; sem tenant_id. Organization, Facility, OrganizationFacility, Vehicle, Driver, Identification, Schedule, VehicleSession, Evidence, Device e Audit são nomes conceituais.
- Lotação, órgão operador e instalação física independentes. Compartilhamento de garagem não implica autorização sobre frota.
- PostgreSQL: transação e índices únicos parciais para sessões abertas por veículo e motorista; testar concorrência real. Substituição auditada; horários UTC e fuso municipal.
- Introduzir migrações versionadas após inventário de schema; preservar referência textual de transporte sanitário até migração validada; sem schema-update destrutivo em produção.
- API: manter /api/v1/sync e contexto existentes; novos endpoints autenticados com DTOs, validação e idempotência. Repetição com payload divergente deve gerar conflito. Não confiar em edgeId fornecido pelo cliente.
- PWA: configuração de endpoints por ambiente, HTTPS, modo motorista e dispositivo vinculado; autenticação individual em ambos. Foto motorista no início, foto veículo no modo motorista, GPS início/fim. Foto final e odômetro são propostas.
- Offline: ordem de chegada online; reserva offline provisória e devolução pendente são propostas sujeitas a homologação; não liberar veículo antes de reconciliação autoritativa. Não declarar embarque escolar offline entregue.
- Evidências: armazenamento privado persistente, autorização por recurso, limites de upload, validação de conteúdo, retenção municipal, backups e auditoria. Sem reconhecimento facial obrigatório.
- Produção: Nginx HTTPS, Core, PostgreSQL e PWA. Redis/MQTT conforme dependências validadas. Perfil MVP sem dependência obrigatória de Ollama, com pgAdmin fora da rede pública, APP_ENV prod, segredos externos e sem fixtures demo. Marizópolis usará a Brasil Cloud. A separação do e-SUS segue em validação. Consulte a [governança de publicação](governanca-publicacao.md) para os gatilhos por ambiente.

## Gate de execução obrigatório

- [ ] Build e testes baseline Core/PWA/Edge; registrar comandos, SHAs e resultados.
- [ ] Inventário histórico de ADRs e migrações; revisar contratos e dependências reais.
- [ ] Testes PostgreSQL de concorrência, autorização por órgão, idempotência e migração.
- [ ] Testes de fotos/GPS, QR e dispositivos NFC/RFID homologados.
- [ ] Testes de perda de conexão, reconciliação e rejeição de conflitos.
- [ ] Cenários Saúde/Educação com dados sintéticos, backup/restauração e perfil de produção.
- [ ] Revisão humana das decisões e Cross-Layer Impact Check.

## Cross-Layer Impact Check

Propostas de autorização, offline, dispositivo e geofencing podem afetar comportamento funcional. Após revisão, sincronizar Drive, manuais e GPT_SOURCE conforme a autoridade de escrita ou registrar PENDING_SYNC. A Skill permanece inactive até as evidências e a revisão exigidas. A autorização para CD automático se limita à homologação conforme a [governança de publicação](governanca-publicacao.md). O merge continua sujeito ao fluxo de revisão.

## Sequência

Fundação institucional e autorização; instalações; frota/motoristas; identificação; escalas; sessões e PWA; evidências/auditoria; deploy e homologação. Solicitações, passageiros, SETE/PNATE e embarque escolar são evolução. Gate documental não equivale a aprovação de produção.
