# A10–A13 — conciliação de PRs e suíte de governança — 30/12/2026

## Autorização e estado
Wellington Carvalho confirmou o merge do Hub #180 e autorizou A10–A13. A10: encerrar Core #85 sem merge; A11: consolidar testes reutilizando #84; A12: reproduzir erros de concessão/alocação com fusos; A13: regressão/evidências/percentuais. Nenhuma correção funcional adicional, mudança de política/proteções ou promoção/deploy autorizada. Hub #180 merge `bb21f88adb8f78f9ec5b2194fcfc31c0f545b5de` verificado; referência anterior em `.memory/2026-12-30-a06-a09-sessoes-governanca.md`.

## Execução
- A10: 100%. [Core #85](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/85) encerrado sem merge, comentário [de conciliação](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/85#issuecomment-8209247796). [Core #81](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/81) permanece integrado, teste de CNH/fuso preservado. Não reabrir #85, não tratar #24 como concluída.
- A11: 100% da implementação autorizada na branch de trabalho: [Core #84](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/84) reaproveitado, base `6fa4ff1697c5774763f7c66ab05ce35d9b65c7e9`, candidata `f95f180052c12247435f26db1485f8821cd27117`. Atualização fast-forward da própria branch sem force, commit com dois pais para sincronizar community e conservar histórico. Não foi merge de PR nem alteração de community, integration ou main. Base avançou desde #81; as alterações de outros PRs foram preservadas.
- Diff contra community: `.github/tests/test_governanca_promocoes.py` (8 testes oficiais preservados e 3 cenários CLI existentes no PR); `tests/test_governanca_promocoes.py` adaptador de compatibilidade que carrega a suíte canônica; `CONTRIBUTING.md` documenta comando canônico e legado. Validador, workflows, proteções, produto, migrações e gitlinks inalterados.
- A12: 0% de execução nova da matriz, BLOQUEADA neste ambiente (PHP/Composer/PostgreSQL/Docker indisponíveis). Sem simular PASS. Executar em ambiente local descartável sob autorização vigente, instruções abaixo.
- A13: parcialmente realizada. Regressão Python e documentação PASS, CI da candidata PASS; regressão PHP local e matriz não executadas. Revisão independente pendente, PR #84 mantido draft.

## Evidências
| Ambiente | Teste | Resultado |
| --- | --- | --- |
| Candidata `f95f180052c12247435f26db1485f8821cd27117` | `python3 -m unittest discover -s .github/tests -p test_governanca_promocoes.py -v` | 11/11 PASS |
| Mesma candidata | `python3 -m unittest tests.test_governanca_promocoes -v` | 11/11 PASS |
| Mesma candidata | `python3 -m unittest discover -s tests -p test_governanca_promocoes.py -v` | 11/11 PASS |
| Mesma candidata | `python3 scripts/validate_governance_docs.py --self-test` | PASS |
| Candidata | [CI Testar política de promoções](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52675303713/job/163016087064) | 11/11 PASS |
| Candidata | [PHPUnit + lint](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52675303721/job/163016088093) | 228 testes/2354 asserções PASS |
| Candidata | [Migrações PostgreSQL 16](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52675303721/job/163016088429) | PASS |
| Core community `6fa4ff1697c5774763f7c66ab05ce35d9b65c7e9` | [CI PHP](https://github.com/sertaodigitalorg/VEREDAS-Core/actions/runs/52673326697/job/163009602671) | 228 testes/2354 asserções PASS |
Local: Python 3.12.16, 13 arquivos do SHA exato reconsulta e comparação de conteúdo integral; snapshots parciais sem checkout completo, mocks API; 11 testes únicos, três entradas, não 33 casos distintos. Dados sintéticos. CI observado: sete check runs success na fotografia de consulta, revisão humana pendente; PHP local NOT RUN. Novo evento de edição ou commit exige reconsulta. Não alegar GATE-01/GATE-02 do produto.

## Registros e percentuais
- Issue #83: [comentário confirmado](https://github.com/sertaodigitalorg/VEREDAS/issues/83#issuecomment-8209310509)
- Issue #24: [comentário confirmado](https://github.com/sertaodigitalorg/VEREDAS/issues/24#issuecomment-8209310787)
- #83: 4/6 (66,7%) critérios oficiais marcados, sem aumentar até integração/revisão, sincronização e comunicação; suíte reparada na candidata, não integrada.
- #24: 0/2 oficiais; 3/7 marcos de evidência auditados (42,9%, régua auxiliar distinta). Não concluir até matriz, aceite e documentação/gates. Status In progress preservado em ambas.

## Handoff A12 / A13 — um único escopo local para Codex
1. Ler AGENTS.md, CONTRIBUTING, SDKA e #24/#83; conferir GitHub, base e PR #84 na cabeça atual. Não abrir outro PR de correção ou reabrir #85. Não sobrescrever alterações locais. Fixar os SHAs e comparar código/testes com #81. Se cabeça mudou, registrar e revalidar antes de agir.
2. No WSL, preparar ambiente exclusivamente descartável e isolado PHP 8.4, PHPUnit conforme composer.lock, PostgreSQL 16, com dados sintéticos. Usar fluxo do workflow ci-tests.yml, sem stack/volume/banco oficial, sem SSH, credenciais ou dados reais; confirmar host, DB e isolamento antes de criar schema ou carregar fixtures; não executar operações destrutivas em banco ativo. Registrar versão/instante/offset e parâmetros sanitizados.
3. Reproduzir primeiro em community `6fa4ff1697c5774763f7c66ab05ce35d9b65c7e9` e confirmar na candidata #84 `f95f180052c12247435f26db1485f8821cd27117` conforme impacto. Usar 4 pares de fusos de PHP / sessão do PostgreSQL: UTC/UTC, America/Sao_Paulo/America/Sao_Paulo, America/Sao_Paulo/UTC (4 erros históricos), UTC/America/Sao_Paulo. Isolar cada rodada em banco descartável novo, confirmar `date_default_timezone_get()`, `SHOW TIME ZONE` em conexões PDO/Doctrine e workers (propragar configuração PHP efetiva aos processos filhos; não presumir TZ ou PGOPTIONS). Verificar horário do sistema, instantes UTC e civis. Usar `APP_ENV=test` e `DATABASE_URL` exclusiva e sanitizada; somente após isolamento, `php bin/console --env=test doctrine:schema:create --no-interaction` e `php bin/console --env=test doctrine:fixtures:load --no-interaction`.
4. Testar `apps/core-web/tests/Service/OperationalDriverSessionManagerTest.php`, `OperationalDriverSessionConcurrencyTest.php`, `DriverAllocationManagerTest.php`, `tests/Api/Controller/DriverAllocationControllerTest.php`, dentro de apps/core-web conforme PHPUnit. Executar classe por combinação e regressão completa no SHA exato com ambiente controlado. Replicar erro 4/4 se possível; registrar erros/exceções reais, parâmetros temporais e SQL sanitizados; se não reproduzir, reportar NOT REPRODUCED e condições, nunca PASS da falha. Comparar vigência/revogação antes/no/depois do limite, autorização cruzada e sessão em curso. Sem alteração de regra de negócio, código funcional ou testes para mascarar falha. Se causa exigir correção funcional, parar e propor autorização separada.
5. Reexecutar testes de governança e validação documental do #84; conferir CI e revisão independente. Registrar log, SHA, teste, contagem, ambiente, resultados PASS/FAIL/NOT RUN, limites; anexar evidências sanitizadas às issues #24/#83, atualizar memória e percentuais (concluídos/total, etapa, bloqueio, próximo passo). Não marcar aceite, fechar issues, reabrir #85, fazer merge/promover/deploy ou alterar proteção. GATE-02 apenas em atividade autorizada separadamente.

## Cross-layer
GitHub MASTER técnico; Acervo/GPT_SOURCE/Source Pack PENDING_SYNC sem escrita confirmada, mantenedor documental/Guardiões a designar. Alterações do #84 somente testes/documentação; alteração neste Hub somente memória, N/A testes de software do diff, integração/migração/build/hardware/offline/segurança de runtime; manuais/ADRs/release notes N/A sem comportamento alterado. A validação Hub `make validate-governance` em snapshot de oito arquivos do base PASS (6 docs e casos positivos/negativos); não valida conteúdo da memória diretamente. Links, SHAs e registros conferidos pela API.
