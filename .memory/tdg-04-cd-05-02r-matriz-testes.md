# CD-05.2R — Matriz de testes

Estados: PASS = executado nesta branch; HISTÓRICO = coberto por suíte importada mas ainda não reexecutado após o último diff; PARTIAL = cobertura indireta; BLOCKED = exige autorização/infra real.

| ID | Tipo | Estado | Evidência |
|---|---|---|---|
| R01 contrato válido | contrato | PASS | `test-publicar-homologacao.sh` |
| R02 contrato incompatível | contrato | PASS | v2 rejeitado antes do Docker |
| R03 pacote adulterado | contrato | PASS | checksum divergente |
| R04 identidade operacional | contrato | PASS | HML-T27 + publisher |
| R05 imagem incorreta | contrato | PASS | publisher |
| R06 volumes corretos | integração | PASS | mounts comparados no integrado |
| R07 volumes históricos concorrentes | integração real local | PASS | volume sentinela histórico coexistente foi preservado e não foi selecionado em `homologacao.env` nem em `publicacao-state/current` |
| R08 volume ativo divergente | funcional | PASS | operação falha fechado por igualdade |
| R09 banco novo | integração real local | PASS | 3 migrations/121 queries |
| R10 sem migration pendente | integração real local | PASS | clone `Up-to-date` |
| R11 migration legítima | integração real local | PASS | candidata sintética |
| R12 migration alterada | funcional | PASS | `test-verificar-migracoes.sh` |
| R13 sem registro Doctrine | funcional | PASS | ledger/metadata bloqueiam |
| R14 ledger inconsistente | funcional | PASS | verificador de migrations |
| R15 falha de backup | funcional | PASS | suíte backup/orquestrador |
| R16 backup inválido | funcional | PASS | checksums e extração |
| R17 restauração isolada | integração real local | PASS | PostgreSQL/checklists restaurados |
| R18 falha na simulação | integração real local | PASS | alvo permanece íntegro |
| R19 falha durante migration | integração real local | PASS | `all_or_nothing` e recuperação |
| R20 falha pós-migration | integração real local | PASS | recuperação física em novos volumes |
| R21 manutenção 503 | funcional real local | PASS | Gateway Nginx |
| R22 health/login inválido | funcional | PASS | orquestrador mantém bloqueio |
| R23 implantação válida | integração real local | PASS | liberação após validações |
| R24 quatro PWAs | integração real local | PASS | quatro containers/sondas |
| R25 concorrência | funcional | PASS | `flock` global/transacional |
| R26 recibo inválido | contrato | PASS | campos exatos schema 3 |
| R27 manifesto adulterado | unitário | PASS | HML |
| R28 tentativa incorreta | unitário | PASS | HML-T24 |
| R29 idempotência | integração real local | PASS | publicação sem pendência |
| R30 Hub sem Edge | inspeção/integração | PASS | Edge não inicializado |
| R31 GOV-04 | regressão | PASS | 8 testes de governança na suíte Python |
| R32 gitlinks | regressão | PASS | 11 testes de gitlinks + blobs protegidos conferidos |
| R33 candidata equivalente | unitário | PASS | HML |
| R34 sequências PostgreSQL | integração real local | PASS | inventário `pg_class` (`relkind = 'S'`) e estado de `core_user_id_seq` preservados após recuperação física e publicação subsequente; inserção posterior avançou sem colisão |
| R35 isolamento | integração real local | PASS | nomes exclusivos e cleanup direcionado |
| R36 `jq` real sem shim | contrato em container descartável | PASS | `jq-1.8.2` (`/usr/bin/jq`) em container `docker:cli`: recibo v3 estruturado validado campo a campo, protocolo v2 rejeitado antes do Docker e checksum divergente bloqueado antes do `docker load` (3/3) |

Resultado consolidado: 63/63 testes Python passaram; o contrato do publicador passou em 10/10 cenários, incluindo ausência de dependência no preflight e falha de serialização após a ativação sem recibo falso. As suítes shell de contrato, backup, Compose, Gateway, orquestração, transição, rollback, trava, migrations e configuração do Hub passaram, assim como ShellCheck dos scripts operacionais e `actionlint`. A prova Docker integrada descartável foi repetida até o recibo v3 e aprovou banco novo, publicação normal, falha em simulação, recuperação física em novos volumes, sincronização de `homologacao.env`, publicação subsequente, volume histórico sentinela e sequências PostgreSQL. A prova integrada local usa um shim determinístico de `jq` porque o WSL não possui `jq`; complementarmente, a validação direcionada final foi executada sem shim, em container descartável `docker:cli` com `jq-1.8.2` real (`/usr/bin/jq`), aprovando 3/3 cenários: recibo v3 estruturado e validado campo a campo, protocolo v2 rejeitado antes de qualquer chamada ao Docker e checksum divergente bloqueado antes do `docker load`. Nessa fixture direcionada o orquestrador é simulado, portanto a identidade operacional do recibo sintético corresponde ao conjunto da fixture; a identidade operacional final do conjunto real versionado é `sha256:16bfb0aec10f968cc8be2d5159f7990df06e546a09fe296d9e032f8e277db381`. No host operacional, `jq` real continua sendo pré-requisito e sua ausência falha no preflight. Nenhuma simulação é declarada como infraestrutura real da VPS, e CD-05.2B/CD-05.2D permanecem NO-GO sem autorização específica.
