# Gate técnico do MVP municipal — validação de 13/12/2026

Proposta para revisão na [issue #2](https://github.com/sertaodigitalorg/VEREDAS/issues/2). Complementa o [gate técnico](technical-decision-gate-mvp-1.0.md).

## Evidências locais

| Verificação | Resultado |
| --- | --- |
| Perfil de produção | `docker compose -f deploy/core/compose.yaml config --services` devolveu somente `db` e `core-web`, com valores descartáveis. O Core publica no loopback e o PostgreSQL fica na rede privada. |
| Motorista autenticado | Core `ea7d4276`, PHP 8.4, PHPUnit 11.5 e SQLite descartável. `php vendor/bin/phpunit tests/Api/Controller/DriverAuthControllerTest.php` passou com 6 testes e 121 asserções em container sem rede. A suíte cobre login, reserva, saída e devolução com quilometragem e fotos sintéticas. |
| Administração | Reexecução em container descartável com PostgreSQL substituído por SQLite sintético, rede Docker bridge para Iconify e sem Edge ou Ollama. A execução conjunta de `SupervisorOnboardingControllerTest.php` e `DriverAuthControllerTest.php` passou com 10 testes e 298 asserções. A primeira execução com rede totalmente bloqueada encontrou HTTP 500 na renderização por dependência externa de ícones. |
| Backup e restauração | Ensaio sintético com PostgreSQL 16, Core e proxy/PWA em rede isolada, sem Edge ou Ollama. A API autenticada registrou retirada e devolução com 13 imagens; após parar as escritas, um `pg_dump -Fc` e um arquivo com evidências, configuração e material TLS sintéticos foram copiados. Em **novos containers e outra rede isolada**, `pg_restore --exit-on-error` recuperou o banco; hashes dos arquivos, esquema Doctrine, vínculos e hodômetros foram validados. O PWA respondeu em HTTPS com CA local e o motorista autenticou novamente. O Core usou a árvore de código e imagens locais existentes e ambiente `test`; o PWA foi ajustado na cópia descartável para a mesma origem. Isso não valida backup real, restauração em outro servidor físico, cópia externa, criptografia ou recuperação da instalação de produção. |
| Celular por HTTPS | O laboratório isolado usou a mesma origem HTTPS para PWA e Core, com CA local confiada pelo cliente de teste. Login, reserva, retirada e devolução com fotos passaram pela API, sem Edge ou Ollama. O ajuste de origem foi feito em uma cópia descartável. No PWA versionado, a API ainda aponta para localhost. Falta confirmar a câmera e o fluxo pela interface no aparelho físico. |

## Concorrência operacional e dependências organizacionais

No Core `ea7d4276`, um ensaio com PostgreSQL 16 e dados sintéticos encontrou uma falha de exclusividade na retirada, acompanhada pela [issue #24](https://github.com/sertaodigitalorg/VEREDAS/issues/24). Com um motorista autenticado e um veículo atribuído, duas requisições simultâneas à API de saída, com fotos sintéticas, retornaram **201** e criaram dois checklists abertos para o mesmo motorista e veículo.

Para reproduzir a janela, o teste manteve um `LOCK TABLE operations_driver_vehicle_checklist IN SHARE MODE` em transação separada: o bloqueio permitiu as leituras e reteve os inserts. O PostgreSQL confirmou duas esperas de `RowExclusiveLock`; após liberar o bloqueio, a consulta contou dois registros abertos, um motorista distinto e um veículo distinto. O servidor PHP tinha múltiplos workers, e banco e aplicação foram isolados em rede interna descartável. O bloqueio foi uma barreira de teste, não uma condição exigida em produção. A leitura de checklist aberto e a gravação no [controller de saída](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/ea7d4276b87dd3bb51ff5a660cdcb7a14062b94a/apps/core-web/src/Api/Controller/DriverVehicleChecklistController.php) não são uma operação de exclusividade atômica.

Esse ensaio não cobre concorrência entre motoristas, devolução, substituição, idempotência ou o ciclo operacional completo. A reserva transacional de veículo existente não comprova exclusividade da retirada. Corrigir e testar as transições e restrições em PR do Core, com revisão das decisões de #2 e #6; não marcar os critérios como concluídos.

Hierarquia, instalações compartilhadas, concessões por vínculo e escalas dependem de implementação e integração nas [issues #16](https://github.com/sertaodigitalorg/VEREDAS/issues/16), [#17](https://github.com/sertaodigitalorg/VEREDAS/issues/17) e [#18](https://github.com/sertaodigitalorg/VEREDAS/issues/18). Não há validação ponta a ponta desses recursos. A prévia sintética de cinco referências de veículos está registrada na [issue #2](https://github.com/sertaodigitalorg/VEREDAS/issues/2); ela não aprova a normalização, os identificadores ou a política de correspondência. A migração continua bloqueada até a revisão da prévia e da política, inclusive do escopo de cada registro.

## Proposta de produção e recuperação

- Reutilizar [deploy/core](../deploy/core/README.md). Fixar imagem/digest, configuração e migrações por release. O Core, PostgreSQL e o proxy HTTPS formam o perfil mínimo. Edge e IA entram em perfis opcionais. Tratar ícones usados nos fluxos essenciais como assets locais.
- Servir o PWA por HTTPS e configurar a API pelo ambiente ou roteá-la na mesma origem. Validar host e proxy confiáveis, cookies seguros, CORS quando houver duas origens, concessão de câmera e bloqueio de usuários sem vínculo.
- Usar segredo Symfony, senha do banco e credenciais de dispositivos exclusivos por instalação, fornecidos fora do Git. Registrar versões e evidências sanitizadas no PR.
- Antes de migrar, gerar backup consistente do PostgreSQL e do armazenamento privado de evidências, com manifesto de versão, hashes e cópia externa protegida. Ensaiar a restauração em rede isolada e conferir contagens, vínculos do checklist e hashes das fotos. Definir RPO, RTO e retenção com o responsável municipal. Documentar rollback da imagem e do schema conforme a compatibilidade de cada release.
- Coordenar a suspensão de escritas de banco e evidências durante a captura; conservar configuração, certificados e segredos por canal protegido e separado, conforme o procedimento da instalação. A suspensão foi exercitada apenas no laboratório sintético; não valida o procedimento operacional real, criptografia, permissões, rotação de segredos ou os tempos reais de recuperação. Uma restauração no ambiente ativo exige autorização específica e pode descartar escritas posteriores.
- Aceite funcional no celular: com Edge e Ollama ausentes, entrar como admin e confirmar o escopo, entrar como motorista sintético, reservar veículo, registrar saída e devolução com fotos, verificar histórico e evidências no perfil autorizado e confirmar bloqueio de outro operador. Registrar versão, navegador, certificado, comandos e resultado.

## SDKA, ADRs e backlog proposto

A Skill VEREDAS foi localizada no índice central com status `inactive`. Foram localizadas instruções AGENTS.md nas quatro árvores de `community`. Revisar o roteamento com a SDKA e submeter a eventual ativação em PR próprio, após as evidências do gate. Preservar a separação entre MASTER funcional, MASTER técnico e exportações.

Os [rascunhos de ADR por componente](arquitetura/propostas-adr-gate-mvp.md) registram alternativas, testes e dependências para revisão; não são decisões aprovadas.

| Componente | Proposta para revisão |
| --- | --- |
| [VEREDAS #9](https://github.com/sertaodigitalorg/VEREDAS/issues/9) | ADR do perfil mínimo, origem HTTPS e recuperação; vincular ADR de checklists existente e roteiro de homologação às issues #2, #24, #25 e #83. |
| [Core #26](https://github.com/sertaodigitalorg/VEREDAS-Core/issues/26) | ADR de exclusividade transacional, idempotência, RBAC organizacional e migração de referência de veículo. Backlog de assets locais e testes autenticados de admin, API e restauração com evidências. |
| [PWA #14](https://github.com/sertaodigitalorg/VEREDAS-PWA/issues/14) | Configuração de origem pública da API, estados da fila offline e teste em celular por HTTPS. |
| [Edge #8](https://github.com/sertaodigitalorg/VEREDAS-Edge/issues/8) | ADR de provisionamento, credencial individual, rotação e revogação, reconciliação e comportamento offline por escopo. O componente permanece opcional no MVP. |
| [SD-Knowledge #41](https://github.com/sertaodigitalorg/SD-Knowledge/issues/41) | Conferir instruções nos quatro repositórios e revisar o índice e a Skill em PR próprio. |

## Impacto entre camadas e encaminhamento

| Camada | Impacto e próxima verificação |
| --- | --- |
| MASTER funcional no Drive | Baseline consultada: cabeçalho 02/12/2026, interpretado como 2 de dezembro e confirmado pelo solicitante. Conferir os fluxos que exigem hardware, requisitos de evidência e critérios de aceitação em celular antes da homologação. |
| MASTER técnico no GitHub | Revisar este PR e encaminhar cada decisão ao repositório responsável, mantendo a issue #2 como trilha de evidências. Merge exige revisão separada. |
| GPT_SOURCE derivado | PENDING_SYNC. Em tarefa separada, o mantenedor com acesso deve identificar e versionar a baseline oficial, aplicar as decisões aprovadas ao MASTER correspondente e regenerar o pacote derivado. Registrar IDs das fontes, versões, data e link de retorno na issue #2. |

[Baseline referenciada pelo gate](https://drive.google.com/file/d/1RGDMFhMf6TBoMBVWtAKZZ9P30JDIVxUv/view) · [Governança SDKA](https://github.com/sertaodigitalorg/SD-Knowledge/blob/main/docs/TECHNICAL_DECISION_GOVERNANCE.md)
