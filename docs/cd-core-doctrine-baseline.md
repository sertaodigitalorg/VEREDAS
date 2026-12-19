# CD-01 e CD-02 — Baseline do Core e guarda Doctrine

## Contexto

A homologação 50436398511 aprovou a candidata Hub `f37c885` com o gitlink
`VEREDAS-Core` em `776fea5`, que contém
`apps/core-web/config/packages/doctrine_migrations.yaml` com
`all_or_nothing: true` e a baseline de migrations. A candidata posterior
`4859ac2` regrediu o gitlink para `da4a54b`, 71 commits atrás, sem a
configuração Doctrine nem a baseline; a falha 50438425034 (job 155629517785)
foi a rejeição correta dessa candidata pelo preparador de implantação.

## CD-01 — Revisão do Core selecionada

Gitlink atualizado exclusivamente de `da4a54bf6bf356d80017ae44a3e5a40da99d60dd`
para `2ac5c50f658c7950ebc002a7c1db30a16cd7aa1e`:

- é o HEAD aprovado da `main` do VEREDAS-Core (PR #59, publicação #109);
- descende da revisão homologada `776fea5` (20 commits à frente, 0 atrás);
- a árvore `apps/core-web` é idêntica à da revisão homologada
  (`71c5f83480b4a3ce7e9d135714dbe4f69c2ce153`): as diferenças são somente
  governança de promoções e documentação, sem alteração funcional, de
  migrations ou de dependências;
- contém a configuração Doctrine, a baseline
  `Version20261211115830.php` (SHA-256
  `747287dd882d7297a0a86294c3ee9cfbbb6f18f20590d7ec4779b1a4c508412d`) e as
  migrations `Version20261214130000.php` e `Version20261214211653.php`;
- não inclui funcionalidades do lote #85 além do conteúdo já homologado em
  `776fea5` e já promovido à `main` do Core;
- gitlinks de PWA e Edge preservados; `.gitmodules` inalterado.

Não foi usado automaticamente o HEAD de `community` do Core: ele está atrás
da `main` aprovada e divergente da revisão homologada.

## CD-02 — Guarda Doctrine

`.github/scripts/validar_core_doctrine.py` é reutilizado por
`homologacao.yml` e `validacao-main.yml`, antes e depois do build:

1. antes do build, valida o checkout do submódulo: existência da
   configuração, interpretação semântica do YAML (sem depender só de
   `grep`), `migrations_paths` esperado, `all_or_nothing` efetivamente
   `true`, baseline mínima presente e SHA-256 canônico da baseline;
2. depois do build, extrai `config/` e `migrations/` da imagem construída
   e repete a validação, bloqueando arquivo presente no código mas ausente
   na imagem;
3. valida a configuração efetiva resolvida pelo Symfony
   (`debug:config doctrine_migrations`) dentro da imagem;
4. executa as migrations reais em PostgreSQL descartável
   (`doctrine:migrations:migrate`), confere o registro da baseline em
   `doctrine_migration_versions` e valida o schema. `doctrine:schema:create`
   não substitui mais a validação de migrations nesses workflows.

Qualquer ausência ou divergência reprova o CI antes de empacotar, publicar
ou implantar. A proteção transacional existente não é enfraquecida e o
preparador de implantação permanece como última barreira.

## Limitações

- A guarda protege a composição do Hub; não substitui backup, restauração
  testada nem o procedimento operacional de atualização de bancos existentes.
- Migrations futuras devem ser adicionadas à lista obrigatória somente por
  decisão revisada; a baseline canônica não deve ser normalizada.
- Homologação real da candidata corrigida depende de merge, promoção para
  `integration` e autorização posterior; este PR não faz merge, promoção,
  deploy nem alteração de Rulesets.
