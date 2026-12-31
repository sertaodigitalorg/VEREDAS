# Auditoria A06–A09 — estabilidade de sessões e governança — 30/12/2026

## Escopo e autorização
Wellington Carvalho autorizou A06 (auditar Core #81/#85), A07 (auditar Core #84), A08 (identificar bloqueios), A09 (consolidar pendências, evidências e percentuais). Somente auditoria técnica e documentação. Nenhuma mudança de software, teste versionado, workflow, status, regras, merge, deploy, promoção ou acesso ao banco ativo. A05 anterior integrada pelo Hub PR #179. GitHub Native First/Free, Guardiões, fluxo community → integration → main, #45 e #83 preservados. Skill VEREDAS inactive; não ativada.

## Snapshot de autoridade técnica
| Repositório | community | integration | main |
| --- | --- | --- | --- |
| VEREDAS | `cf3f313ee354e26009f4686057799c8ea518ed89` | `f3edcbf7c054aaed3361a325e5959e93e7d66891` | `b04d2487c4316021429b6bc3fe093f3747b66266` |
| VEREDAS-Core | `4eceee0f72450c7a9d66c9b3bafe0602bae07e2f` | `5dc11480c7eb05314b75ad5714e685457272605c` | `2ac5c50f658c7950ebc002a7c1db30a16cd7aa1e` |
Hub community e integration fixam Core `5dc11480c7eb05314b75ad5714e685457272605c`; não apontam à community Core `4eceee0f72450c7a9d66c9b3bafe0602bae07e2f`. Não afirmar publicação ou GATE-02 do novo SHA.

## Decisões recomendadas (não executadas)
| PR | Estado observado | Ação recomendada |
| --- | --- | --- |
| [Core #81](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/81) | merged, aprovado; community CI PASS | Preservar correção, não duplicar. |
| [Core #85](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/85) | draft, conflito, sobreposição parcial; 1 commit exclusivo / 2 atrás | Encerrar sem merge mediante autorização, vincular #81; preservar eventual caso adicional justificado na cobertura já integrada. |
| [Core #84](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/84) | draft, mergeable mas blocked, 1 commit exclusivo / 2 atrás; Python PASS, PHP histórico FAIL | Reaproveitar o PR, consolidar suite canônica/local, atualizar base e revalidar. Não mesclar como está. |

## Evidências reproduzidas nesta auditoria
| Ambiente / SHA | Teste | Resultado |
| --- | --- | --- |
| Core community `4eceee0f72450c7a9d66c9b3bafe0602bae07e2f` | `python3 -m unittest discover -s tests -p test_governanca_promocoes.py -v` | 3 ERROR StopIteration, exit 1 |
| Core #84 `21c1f2bcedfcb56db576eb878d7fc9c0ea267272` | mesmo comando | 3/3 PASS, exit 0 |
| Core community `4eceee0f72450c7a9d66c9b3bafe0602bae07e2f` | `python3 -m unittest discover -s .github/tests -p test_governanca_promocoes.py -v` | 8/8 PASS, exit 0 |
| Ambos os snapshots raiz | `python3 -m unittest tests.test_governanca_promocoes` | community FAIL; #84 PASS |
| Core community `4eceee0f72450c7a9d66c9b3bafe0602bae07e2f` | [CI PHP/Twig/PHPUnit](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52666606219/job/162987608183) | 227 testes, 2343 asserções PASS (log consultado, não reexecutado aqui) |
| Core #84 `21c1f2bc` | [CI histórico](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52665522828/job/162984037719) | 226 testes, 2339 asserções, 1 falha CNH |
| Core #85 `8ffca831` | [CI histórico](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52665527151/job/162984052047) | 226 testes, 2340 asserções PASS; local NOT RUN |
Python 3.12.16, snapshots parciais de arquivos imutáveis obtidos por GitHub, mocks de API; sem checkout integral ou execução PHP nesta sessão (PHP/Composer/PostgreSQL/Docker ausentes). Não converter evidências de PR histórico em evidência do SHA integrado. Workflow e validador externo têm blobs iguais entre community e #84 (`fdc265fb`, `5b6cf0f1`). O #84 corrige o comando obrigatório no CONTRIBUTING, mas não altera nem dispara a suíte canônica. Os 16 arquivos de instruções/templates dos quatro repositórios foram encontrados, incluindo templates de issues com diferentes nomes; referências DoD, unitários/funcionais e Acervo conferidas por leitura. Não equivale a auditoria integral de todas as regras.

## Detalhamento das issues
### Issue #24
[Comentário publicado e reconsultado](https://github.com/sertaodigitalorg/VEREDAS/issues/24#issuecomment-8208988868)

## Auditoria A06/A08/A09 — sessões operacionais e deduplicação CNH

**Status: In progress; não elegível a fechamento.**

- [Core #81](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/81) já integrado e aprovado; merge `4eceee0f72450c7a9d66c9b3bafe0602bae07e2f`, cabeça de community. O diff alterou apenas `OperationalDriverSessionManagerTest.php`: relógio UTC fixo, concessão com início fixo, vencimento explícito e teste adicional de validade até a meia-noite operacional. [CI da community exata](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52666606219/job/162987608183): **227 testes, 2343 asserções PASS**, confirmado no log; migrações e demais checks PASS.
- [Core #85](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/85) rascunho, 1 commit exclusivo / 2 atrás da community, mergeable=false (dirty). Modifica o mesmo teste; explicita data civil válida no primeiro cenário e anterior no segundo. CI histórico na sua cabeça `8ffca831`: 226/2340 PASS, local NOT RUN. Não tem o teste separado de fronteira da meia-noite nem a vigência fixa que #81 adicionou. **Recomendar encerrar #85 sem merge como sobreposição**, após decisão do responsável, mantendo vínculo e eventual caso único como melhoria incremental da cobertura já integrada (não sobrepor a correção #81).
- Fundação no [Core #40](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/40): 68/915 PASS em PostgreSQL 16 reportados. Na community atual, o teste `OperationalDriverSessionConcurrencyTest.php` usa dois processos/barreira PostgreSQL e exige um sucesso e um conflito para mesmo motorista/veículos diferentes e mesmo veículo/motoristas diferentes. Manager usa locks transacionais e índices únicos parciais. Evidência de cobertura das colisões, não de todas as transições.
- **Bloqueio residual:** #81 registrou quatro erros de concessão/alocação com PHP America/Sao_Paulo e PostgreSQL UTC, também na base. Sem PHP/Composer/PostgreSQL/Docker neste ambiente; matriz não reexecutada. Possível interação de parâmetros DATETIMETZ/DBAL, fuso da sessão e instantes de concessão: hipótese, não diagnóstico comprovado. Não alterar regra CNH, autorização ou disponibilidade sem evidência.
- Hub community `cf3f313e` e integration `f3edcbf7` fixam Core `5dc11480`, diferente de `4eceee0`; Core integration também em `5dc11480`. Logo o CI do Core isolado não comprova integração do novo SHA nem implantação/homologação GATE-02. Core #80 é publicação em curso, não autorização de promovê-la.

### Próximos passos
1. Decisão humana sobre #85 (encerrar sem merge, documentando substituição pelo #81); preservar seu caso de data civil se houver necessidade demonstrada.
2. Reproduzir em PostgreSQL16 descartável a matriz PHP UTC/America/Sao_Paulo × sessão PostgreSQL UTC/America/Sao_Paulo, registrar `SHOW TIME ZONE`, relógio/offset, SQL/parametrização sanitizada e resultados; isolar concessão/alocação com #17/#20/#22; testar antes/no início/no fim/depois da vigência e revogação. Corrigir apenas a causa comprovada, em etapa autorizada.
3. Revalidar check-in/out, exclusividade, liberação, substituição, devolução após vencimento e corrida abertura/fechamento com dados sintéticos; validar GATE-01 da candidata consolidada e GATE-02 da versão efetivamente implantada, vínculos e documentação com #25/#26/#59.

### Progresso
Checklist oficial da issue: 0/2 critérios marcados (não significa software 0%). Marcos de evidência desta auditoria, sem alterar critérios: 3/7 (42,9%) — fundação integrada, correção CNH integrada/CI e cobertura concorrente verificada; pendem matriz de fusos, aceite ponta a ponta/transições, evidência/documentação integral e GATE-01/GATE-02. Não é percentual de código implementado.

Auditoria A06–A09 autorizada em 30/12/2026; nenhum código, teste versionado, workflow, proteção, status, merge, deploy ou regra funcional alterado. Preservar #45/#83 e `community → integration → main`. Próximas intervenções exigem autorização própria.

### Issue #83
[Comentário publicado e reconsultado](https://github.com/sertaodigitalorg/VEREDAS/issues/83#issuecomment-8208988622)

## Auditoria A07/A08/A09 — testes de governança e DoD

**Status: In progress. Não declarar gate integral PASS.**

- [Core #84](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/84) rascunho, mergeable=true mas blocked, 1 commit exclusivo/2 atrás. Único arquivo alterado `tests/test_governanca_promocoes.py`; substitui extração de bloco inline removido por execução real do entrypoint `--check linked-issues`, evento/API simulados, três casos. Script externo e workflow idênticos por blob entre community `4eceee0` e candidata `21c1f2bc`.
- **Reprodução nesta auditoria**, Python 3.12.16, snapshots de arquivos imutáveis com rede simulada: `python3 -m unittest discover -s tests -p test_governanca_promocoes.py -v` na community: 3 ERROR (StopIteration), exit 1; na candidata #84: 3/3 PASS, exit 0. Comando documentado `python3 -m unittest tests.test_governanca_promocoes` igualmente reproduziu falha/pass.
- **Achado novo:** além da suíte raiz, já existe `.github/tests/test_governanca_promocoes.py` (suite canônica do workflow `.github/workflows/testes-governanca.yml`). Executada no snapshot community: **8/8 PASS**, cobrindo também continuidade de publicação, autoria/origem, referência e falha da API. O workflow só dispara para caminhos em `.github` e só executa `.github/tests`. O #84 modifica apenas a raiz, portanto não dispara esse check e não é suprido pelos oito testes da suíte canônica. Hub, PWA e Edge têm só a estrutura canônica `.github/tests`; Core tem também a suite legada, ainda referenciada pelo `CONTRIBUTING.md`. Não excluir sem conciliar o comando local.
- CI da candidata #84: migrações, origem/autoria e Issues vinculadas PASS; [PHPUnit](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52665522828/job/162984037719): 226/2339, uma falha CNH; o mesmo teste foi corrigido e passou 227/2343 na community após #81 (ver #24). Não atribuir falha PHP ao patch Python nem considerar CI de #84 aprovado; precisa atualizar base e revalidar.
- Templates/AGENTS/CONTRIBUTING em community dos quatro repositórios conferidos: 16/16 arquivos presentes com referência à DoD, unitários/funcionais e Acervo/PENDING_SYNC; templates de issue em Hub trabalho.yml, Core desenvolvimento.md, PWA trabalho.md e Edge entrega.md. Sem confirmar sincronização do Acervo ou comunicação formal aos colaboradores.

### Próximos passos
1. Reaproveitar #84, sem novo PR/issue duplicado: atualizar a base (já contém #81), avaliar consolidação dos três cenários do entrypoint (incluindo ausência do SHA anterior) na suíte canônica, preservar os oito existentes e alinhar o comando do CONTRIBUTING/validador local. Não alterar regras, scripts de produção ou proteções sem autorização. Executar suíte canônica e comando documentado, validar CI/revisão na candidata exata. Não mesclar #84 como está antes dessa conciliação.
2. Registrar comprovação da sincronização Acervo/GPT_SOURCE/Source Pack, hoje PENDING_SYNC, e comunicação aos colaboradores/agentes, com links/versões.
3. Conciliar #45 e #24, preservar #83 como issue de trabalho central. Sem declarar teste omitido como PASS.

### Progresso
Checklist formal: 4/6 marcados (66,7% registrado), não percentual certificado de prontidão. A validação de exemplos/checks precisa conciliação pela regressão da suíte local, apesar da suíte oficial PASS. Restam integração/revisão da correção do teste, sincronização e comunicação.

Auditoria A06–A09 autorizada em 30/12/2026; nenhum código, teste versionado, workflow, proteção, status, merge, deploy ou regra funcional alterado. Preservar #45/#83 e `community → integration → main`. Próximas intervenções exigem autorização própria.
## Matriz de execução futura (não executada nesta auditoria)
| PHP | Sessão PostgreSQL | Estado conhecido |
| --- | --- | --- |
| UTC | UTC | Suíte local do #81 reportada PASS 227/2343; confirmar na candidata consolidada. |
| America/Sao_Paulo | America/Sao_Paulo | Classe de sessão no #81 reportada PASS 6/27. |
| America/Sao_Paulo | UTC | 4 erros concessão/alocação reportados também na base do #81; não reexecutados. |
| UTC | America/Sao_Paulo | NOT RUN / evidência não localizada. |

Testar concessões e alocações antes/no limite/depois da vigência, revogação, instantes em UTC e timezone operacional. Reproduzir SQL e valores temporais sanitizados, sem dados reais; não atribuir causa definitiva ao DBAL ou a timezone antes de reprodução controlada. Validar concorrência e transições via PostgreSQL16, substituir motorista, retorno após vencimento, liberação. GATE-01 local consolidado e GATE-02 de versão efetivamente implantada requerem autorização de execução. #24 em In progress; #83 em In progress.

## Progresso
A06/A07/A08/A09: 4/4 (100% de auditoria e registros); revisão/CI desta memória pendentes. #24: 0/2 checkboxes oficiais, 3/7 marcos evidenciados (42,9%) como régua de auditoria sem substituir o aceite; #83: 4/6 checkboxes oficiais (66,7% registrado, não certificado). Déficit de evidência não é percentual de código. Nenhum item marcado automaticamente. Atualizar percentuais durante as próximas execuções somente por comprovação.

## Cross-Layer Impact e validação documental
A memória é exclusivamente documental. Não altera código, contratos, papéis, arquitetura, permissões, schema, gitlinks, infraestrutura ou política operacional. Testes de software do próprio PR documental, integração, regressão, migrações, build, segurança de runtime, offline e hardware N/A por não alterar execução; manuais usuário/instalação/operação/manutenção, ADR e release notes N/A, sem mudança de comportamento. Testes técnicos acima são auditoria, não aprovação de mudança. Acervo/GPT_SOURCE/Source Pack PENDING_SYNC, origem GitHub MASTER técnico, destino fontes autorizadas, responsável mantenedor documental/Guardiões a designar. Não alegar comunicação ou sincronização.

- Validação documental da base Hub: `make validate-governance` PASS (6 arquivos e exemplos positivos/negativos), snapshot parcial de oito arquivos; validador não avalia o conteúdo da nova memória diretamente. Evidências/referências verificadas separadamente na API.
