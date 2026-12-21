# CD-04 e CD-05 — Homologação da candidata exata e proveniência

## Contrato e manifesto v3

O schema 3 preserva candidata, árvore, gitlinks, tentativa, image ID, pacote, script, migrations e resultados v2 e acrescenta `deployment_operational_sha256`, `components`, `db_volume`, `checklist_volume`, `gateway_result` e `pwa_result`.

O gate recalcula a identidade operacional diretamente dos blobs da candidata. Manifestos v1/v2, identidade divergente, volumes iguais/inválidos, Core não implantado, ou Gateway/PostgreSQL/PWAs declarados incorretamente são rejeitados. O workflow mantém artefatos por tentativa e permissões mínimas; nenhum check foi adicionado aos Rulesets.

## Objetivo

Impedir que uma candidata seja considerada apta à distribuição sem
 evidência de homologação correspondente ao conteúdo efetivamente
promovido. O check estável é **Homologação da candidata exata**.

## Gate CD-04

`.github/workflows/homologacao-candidata-exata.yml` usa
`pull_request_target` somente para PRs destinados a `main`, executando
código da base protegida, com permissões mínimas (`contents: read`,
`actions: read`, `pull-requests: read`) e sem segredos de implantação.
O head do PR é buscado apenas como objetos Git para comparar árvores;
nenhum código do contribuinte é executado com credenciais privilegiadas.

`.github/scripts/validar_candidata_homologada.py` confirma:

- repositório oficial, PR `integration` → `main` e SHA exato da candidata;
- run `push` em `integration` do workflow autorizado
  `.github/workflows/homologacao.yml`, com `head_sha` idêntico;
- conclusão `success` do run e dos jobs obrigatórios
  `Construir e validar Core com PostgreSQL` e `Publicar no iContainer`;
- artefatos do run e da tentativa avaliados, não expirados;
- manifesto válido produzido pelo workflow de homologação;
- equivalência entre a árvore homologada e a árvore resultante da
  integração em `main`, incluindo gitlinks.

Entre múltiplos runs do mesmo SHA, governa deterministicamente a
atividade mais recente (`updated_at`, desempate por id e tentativa).
Um sucesso antigo não compensa reexecução posterior falha, cancelada,
ignorada ou em andamento. API indisponível, evidência ausente ou
resultado inconclusivo reprovam.

### Revalidação assíncrona

O gate revalida em `opened`, `synchronize`, `reopened`,
`ready_for_review` e `edited`. Se o PR para `main` for aberto antes do
término da homologação, o check reprova; concluída a homologação, a
revalidação inicial é a reexecução manual nativa do check no PR (ou uma
edição/sincronização do PR). Não há polling permanente, serviço externo
nem publicação artificial de check aprovado: um `workflow_run`
privilegiado não foi adotado porque sua conclusão não se associa
automaticamente ao SHA do PR e criaria uma superfície de publicação de
checks desnecessária.

## Manifesto CD-05

No contrato CD-05.1, o job recalcula o SHA-256 do `core.tar.gz` baixado
e envia pelo canal SSH restrito candidata, image ID, `package_sha256` e
o SHA-256 esperado de `deploy/core/publicar-homologacao.sh`. Uma cópia
instalada divergente falha antes de carregar a imagem ou alterar o
ambiente. O script confere o checksum do pacote recebido antes do
`docker load`, confere o image ID, bloqueia banco existente sem registro
de migrations, executa `doctrine:migrations:migrate` no banco de
homologação, registra as versões de `doctrine_migration_versions`,
valida o schema, ativa a candidata, confere que o container em execução
usa o image ID esperado e exige `/health` e login HTTP 200. Somente
então emite, em stdout, um único recibo JSON; logs operacionais vão para
stderr. O workflow valida campos, candidata, imagem, pacote, script,
versões e resultados do recibo antes de gerar o manifesto.

Após o recibo válido, o job `Publicar no iContainer` gera
`homologacao-manifesto.json` (schema v2) e o publica como artefato nativo
`homologacao-manifesto-<candidate_sha>-attempt-<n>` do próprio run.
Além de candidata, árvore, gitlinks, run, tentativa, imagem e pacote, o
manifesto registra `deployment_contract_version`,
`deployment_script_sha256`, `migration_versions` e os resultados
derivados do recibo, incluindo `login_result`. Manifestos v1, sem essa
evidência, são rejeitados pelo gate. Não contém segredos.

Identidades distintas não são confundidas:

- `candidate_sha` é o commit do Hub em `integration`;
- `candidate_tree` é a árvore Git desse commit;
- `component_refs` são os gitlinks de Core, PWA e Edge;
- `artifact_identity` é o Docker image ID (`sha256:...`) da imagem
  validada e enviada;
- `package_sha256` é o SHA-256 do `core.tar.gz` exportado;
- o digest do artefato GitHub é o digest do zip do artefato e é usado
  para conferir a integridade do manifesto baixado.

O gate exige também o artefato `core-<candidate_sha>-attempt-<n>` da
mesma tentativa do run, não
expirado. A retenção atual desse artefato é de 7 dias e a do manifesto é
de 90 dias (limite do GitHub Free público); expirada qualquer evidência
exigida, o gate reprova e uma nova homologação é necessária. Não há
dependência de armazenamento pago.

Se a árvore resultante em `main` diferir da árvore homologada, ou se
qualquer gitlink divergir, a distribuição é bloqueada até nova
homologação. Ancestralidade isolada não prova equivalência e uma imagem
reconstruída não é considerada automaticamente equivalente à homologada.

## Dependências e adoção progressiva

Ordem recomendada: PR A (CD-01/CD-02), PR B (CD-03) e depois PR C
(CD-04/CD-05) e, depois, CD-05.1. `migrations_result: success` só é
registrado a partir do recibo das migrations executadas no banco de
homologação, não apenas do CI descartável. Antes da primeira publicação
com o contrato v2, a cópia instalada do script precisa ser atualizada
por procedimento autorizado e, se o banco existente não tiver registro
de migrations, a baseline precisa de adoção comprovada; o script
bloqueia esse estado em vez de adotá-lo automaticamente. O gate também
confere o hash do script do manifesto contra o blob da candidata. O
gate é responsabilidade específica do Hub e não exige
build ou homologação de hardware Edge.

Nenhum Ruleset é alterado nesta etapa. Somente após propagação
controlada pelas branches protegidas, homologação real da candidata
corrigida e comprovação do check em PR real deve ser solicitada
autorização para incluir `Homologação da candidata exata` nos
`required_status_checks` da `main`, evitando bloqueio circular por check
ainda inexistente na base protegida. Os checks institucionais existentes
não são substituídos.

## Testes e limitações

A matriz local HML-T01 a HML-T26 está em
`.github/tests/test_validar_candidata_homologada.py` e os cenários do
contrato de implantação em `deploy/core/tests/test-publicar-homologacao.sh`.
Testes locais com
fixtures não são homologação real do GitHub. Este PR não faz merge,
promoção, alteração de Rulesets, deploy, release ou acesso à VPS.
