# Homologação do VEREDAS no iContainer

O GitHub Actions constrói a imagem do Core com os submódulos fixados no workspace e testa o esquema, `/health` e `/pt_BR/login` com PostgreSQL descartável. Após um push em `integration` no repositório oficial, a imagem aprovada pode ser publicada pelo canal SSH restrito da VPS. A homologação usa o proxy HTTPS existente do ICP, como no Mandacaru.

O primeiro ambiente entrega o Core Web e o painel administrativo, com banco dedicado e dados sintéticos. PWA e Edge têm perfis de instalação próprios.

## Preparar a VPS

1. Cadastre o hostname do VEREDAS no DNS e no ICP. Escolha uma porta loopback livre com `sudo ss -lntp`. O exemplo usa `18092`. O proxy HTTPS deve apontar para `http://127.0.0.1:18092`, preservar `Host`, sobrescrever `X-Forwarded-Proto` com o esquema real e aplicar as regras de acesso da homologação.
2. Instale uma cópia revisada de `deploy/core/compose.yaml` e `deploy/core/publicar-homologacao.sh` em `/opt/veredas-homologacao`, com propriedade de `root` e sem escrita pela conta de deploy. O script deve ser executável. O host precisa de Docker, Compose, `flock`, `curl` e `jq`.
3. Crie `/opt/veredas-homologacao/homologacao.env` com modo `0600` e valores exclusivos. O Compose usa o projeto `veredas-homologacao`, com rede e volumes próprios e PostgreSQL sem porta publicada.
4. Autorize uma conta SSH dedicada, sem grupo `docker`, com uma chave exclusiva e as opções `restrict,command="sudo -n /opt/veredas-homologacao/publicar-homologacao.sh"` em `authorized_keys`. Via `visudo`, autorize somente esse script sem argumentos (`/opt/veredas-homologacao/publicar-homologacao.sh ""`). Verifique a chave do servidor pelo console da VPS.

```dotenv
POSTGRES_IMAGE=postgres@sha256:DIGEST_VERIFICADO
POSTGRES_PASSWORD=SENHA_HEXADECIMAL_EXCLUSIVA
APP_SECRET=SEGREDO_HEXADECIMAL_EXCLUSIVO
PUBLIC_ORIGIN=https://HOSTNAME_DA_HOMOLOGACAO
CORE_HTTP_PORT=18092
```

## Inicializar e habilitar a publicação

O primeiro push em `integration` gera o artefato `core-<commit>` após a validação. Baixe `core.tar.gz` desse artefato para a VPS e compare a tag e o ID da imagem carregada com o CI. Como operador autorizado, inicie o banco dedicado com o digest configurado no arquivo de ambiente.

```bash
release=COMMIT_COMPLETO_DO_ARTEFATO
sudo docker image load -i core.tar.gz
sudo docker image inspect --format '{{.Id}}' "veredas-core-homologacao:$release"
sudo docker pull postgres@sha256:DIGEST_VERIFICADO

veredas_hom() {
  sudo CORE_IMAGE="veredas-core-homologacao:$release" docker compose \
    --project-name veredas-homologacao \
    --env-file /opt/veredas-homologacao/homologacao.env \
    -f /opt/veredas-homologacao/compose.yaml "$@"
}

veredas_hom up -d --wait db
veredas_hom exec -T db psql -U veredas -d veredas -tAc \
  "SELECT count(*) FROM pg_tables WHERE schemaname = 'public';"
```

Com a contagem `0`, inicialize o esquema e crie um administrador de teste pelo comando interativo.

```bash
veredas_hom run --rm --no-deps --user www-data -T core-web \
  php bin/console doctrine:schema:create --no-interaction
veredas_hom run --rm --no-deps --user www-data core-web \
  php bin/console app:add-user --admin
```

No repositório oficial, crie o ambiente `homologacao` no GitHub Actions e restrinja deploys à `integration`. Configure as variáveis do ambiente `ICP_SSH_HOST`, `ICP_SSH_USER` e `ICP_SSH_PORT` (opcional, padrão `22`) e os segredos `ICP_SSH_KEY` e `ICP_SSH_KNOWN_HOSTS`. Para uma porta SSH fora do padrão, use `[hostname]:porta` na entrada verificada de `known_hosts`.

Com o proxy, o banco e o SSH preparados, defina `VEREDAS_HOMOLOGACAO_ENABLED=true` nas variáveis **do repositório**. Reexecute a rodada do commit atual de `integration` ou promova outra revisão. A VPS precisa alcançar o hostname HTTPS para testar a publicação pelo ICP. Se houver filtro por origem, inclua a origem de saída da VPS na regra de homologação.

## Operação

O deploy verifica o ID da imagem e o esquema do banco antes da troca. As publicações são serializadas no GitHub e na VPS. Se a candidata falhar na ativação ou no teste HTTPS, o script tenta voltar à imagem anterior e sinaliza falha ao GitHub Actions. Atualizações de esquema ficam a cargo do operador em procedimento revisado.

### Migração do portal do gestor

A migração [20261210-homologacao-portal-gestor.sql](../deploy/core/migrations/20261210-homologacao-portal-gestor.sql) foi preparada para o esquema da homologação observado na falha de publicação da candidata `deda187fdfbb89ae6fef7ba4d60fbc5ffe0cc4c7`. Não é uma migração genérica nem é executada automaticamente. Ela falha em caso de conflito e aplica as alterações em uma transação, com tempo de espera por bloqueio limitado a cinco segundos.

Antes de qualquer aplicação no banco ativo:

1. Obtenha revisão e autorização específicas; confirme a candidata, compare novamente o esquema existente e teste a migração e a validação Doctrine em uma cópia isolada e atualizada.
2. Planeje a janela e a suspensão de escritas necessárias para obter um backup consistente do banco e do volume de checklists. Verifique a integridade e a restauração do backup; defina também a cópia externa nas rotinas de backup. Não pressuponha que uma cópia externa já exista.
3. Planeje e teste o retorno. No snapshot diagnosticado, a candidata passou em `doctrine:schema:validate` após a migração, mas a imagem anterior falhou nessa validação. Isso não comprova falha de runtime, porém impede presumir compatibilidade ou rollback de imagem seguro. Restaurar o backup pode perder alterações posteriores.
4. Considere bloqueios e concorrência, valide novamente o esquema da candidata após a aplicação autorizada e só então avalie a publicação. O rollback automático de imagem não reverte a migração do banco.

O teste sintético `bash deploy/core/tests/test-migracao-homologacao.sh` requer Docker e a imagem local `postgres:16`; cria um banco temporário sem rede e verifica sucesso e rollback transacional em caso de conflito. Ele não substitui o teste de uma cópia atualizada do banco da homologação.

**PENDING_SYNC** Após o aceite do ambiente, sincronize o endereço e o procedimento de acesso com o manual funcional autorizado.
