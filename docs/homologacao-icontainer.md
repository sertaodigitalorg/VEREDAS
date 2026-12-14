# Homologação do VEREDAS no iContainer

O GitHub Actions constrói a imagem do Core com os submódulos fixados no workspace e testa o esquema, `/health` e `/pt_BR/login` com PostgreSQL descartável. Após um push em `integration` no repositório oficial, a imagem aprovada pode ser publicada pelo canal SSH restrito da VPS. A homologação usa o proxy HTTPS existente do ICP, como no Mandacaru.

O primeiro ambiente entrega o Core Web e o painel administrativo, com banco dedicado e dados sintéticos. PWA e Edge têm perfis de instalação próprios.

## Preparar a VPS

1. Cadastre o hostname do VEREDAS no DNS e no ICP. Escolha uma porta loopback livre com `sudo ss -lntp`. O exemplo usa `18092`. O proxy HTTPS deve apontar para `http://127.0.0.1:18092`, preservar `Host`, sobrescrever `X-Forwarded-Proto` com o esquema real e aplicar as regras de acesso da homologação.
2. Preserve primeiro a instalação existente e trate como um único pacote revisado `compose.yaml`, `compose.gateway.yaml`, `gateway-homologacao.conf`, `publicar-homologacao.sh`, `adotar-baseline-homologacao.sh`, `instalar-gateway-homologacao.sh`, `orquestrar-homologacao.sh`, `operacoes-homologacao.sh`, `backup-frio.sh` e `verificar-migracoes.sh`. Extraia o pacote em staging protegido e use o instalador para copiar os arquivos e fazer a transição inicial sob a mesma trava global da publicação; não extraia diretamente sobre `/opt/veredas-homologacao`. Valide os checksums antes do uso e mantenha scripts e configuração sem escrita por usuários não autorizados. Os entrypoints mantêm a trava global `.publicacao.lock` no descritor 8 durante toda a orquestração, enquanto o descritor 9 é reservado à trava do journal; isso preserva a exclusão mútua com o publicador anterior. O host precisa de Docker, Compose, `flock`, `pgrep`, `curl`, `sha256sum`, `sync`, `stat`, `awk`, `grep`, `sed`, `tac`, `df`, `date`, `cut`, `head`, `wc`, `cmp`, `paste`, `tr`, `install` e `realpath`.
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

### Transição inicial para o gateway

A topologia anterior publica o Core diretamente na porta loopback; a topologia segura transfere essa mesma porta ao gateway, remove as portas do Core e do PostgreSQL e separa as redes. Faça essa mudança exclusivamente pelo instalador extraído no staging. Informe o ID local completo da imagem do gateway já revisada: tags são mutáveis e não devem ser repuxadas durante a janela.

```bash
sudo /CAMINHO/STAGING/deploy/core/instalar-gateway-homologacao.sh \
  /opt/veredas-homologacao \
  sha256:ID_LOCAL_EXATO_DA_IMAGEM_GATEWAY \
  veredas-homologacao \
  ATIVAR-GATEWAY
```

O instalador adquire `/opt/veredas-homologacao/.publicacao.lock`, valida a topologia anterior, os volumes e a imagem, guarda uma cópia protegida dos arquivos ativos, instala o pacote por renomeação, adiciona ao ambiente somente `GATEWAY_IMAGE=<ID exato>`, inicia o gateway fechado e confirma as sondas privadas antes de reabrir o acesso. A proteção de rollback é ativada antes da primeira substituição de arquivo; falha ou sinal durante a troca restaura arquivos e ambiente e remove o staging temporário. Se a topologia nova não for validada, remove-a e restaura automaticamente o Compose, o ambiente e o publicador anteriores, reutilizando os mesmos volumes.

Um processo que tenha aberto o publicador antigo antes da substituição poderia continuar com o código antigo depois de aguardar a trava. Por isso o instalador recusa a transição se encontrar um publicador já iniciado. Confirme também que não há execução de homologação em andamento ou na fila antes da janela. Se o deploy automático permanecer habilitado por decisão operacional, uma nova execução iniciada depois da substituição usará o publicador novo e aguardará a trava; não desative ou altere a variável sem autorização.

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

Se o esquema já existe e o SQL histórico já foi aplicado, não use `doctrine:schema:create`, `doctrine:schema:update`, `doctrine:migrations:migrate --all` nem reaplique `deploy/core/migrations/20261210-homologacao-portal-gestor.sql`. Depois de validar que `public.doctrine_migration_versions` não existe, a primeira adoção deve usar exclusivamente:

```bash
./adotar-baseline-homologacao.sh REVISAO_COMPLETA IMAGE_ID_SHA256 ADOTAR-BASELINE
```

Esse comando é manual e exige uma imagem contendo somente `Version20261211115830`, com o SHA-256 do arquivo versionado. Construa a candidata a partir do checkout do Core com o arquivo em LF. O gateway fica fechado até backup, restauração isolada, simulação, adoção, validação e testes finais.

Se a adoção falhar depois da criação da tabela de metadados, mesmo antes do registro da versão, o controlador testa a recuperação física em volumes novos a partir do backup anterior à adoção. A próxima tentativa exige a versão anterior saudável e um banco sem a tabela de metadados.

No repositório oficial, crie o ambiente `homologacao` no GitHub Actions e restrinja deploys à `integration`. Configure as variáveis do ambiente `ICP_SSH_HOST`, `ICP_SSH_USER` e `ICP_SSH_PORT` (opcional, padrão `22`) e os segredos `ICP_SSH_KEY` e `ICP_SSH_KNOWN_HOSTS`. Para uma porta SSH fora do padrão, use `[hostname]:porta` na entrada verificada de `known_hosts`.

Por padrão, não defina `VEREDAS_HOMOLOGACAO_ENABLED=true` enquanto o fluxo seguro manual deste documento não tiver sido instalado e validado de ponta a ponta na VPS. Se uma decisão operacional explícita exigir mantê-la habilitada durante a transição, use somente o instalador serializado acima, confirme ausência de execução em andamento ou na fila e não altere a variável sem nova autorização. Depois da validação e de revisão específica do workflow, a variável poderá permanecer habilitada nas variáveis **do repositório**. A VPS precisa alcançar o hostname HTTPS para testar a publicação pelo ICP. Se houver filtro por origem, inclua a origem de saída da VPS na regra de homologação.

## Operação

O deploy verifica o ID da imagem e o esquema do banco antes da troca. As publicações são serializadas no GitHub e na VPS. Se a candidata falhar na ativação ou no teste HTTPS, o script tenta voltar à imagem anterior e sinaliza falha ao GitHub Actions. Atualizações de esquema ficam a cargo do operador em procedimento revisado.

### Limites da publicação e do retorno atuais

- O CI constrói a candidata e testa um esquema criado em PostgreSQL descartável; isso não testa a atualização de um banco existente. Em `integration`, com `VEREDAS_HOMOLOGACAO_ENABLED=true`, um push pode publicar a imagem validada. Alterar a variável, por si só, não inicia um deploy. A primeira publicação automática após sua reativação ainda precisa ser acompanhada de ponta a ponta.
- Antes da troca, o script valida o esquema existente. Se falhar, a publicação é interrompida sem executar migração nem trocar o Core.
- Se a ativação ou o teste HTTPS falhar após a tentativa de troca, o script **tenta** reativar a imagem anterior; se não houver imagem anterior identificada, para o Core. A tentativa pode falhar, não restaura o banco nem escolhe automaticamente a imagem de retorno derivada preparada para a publicação #63. Não presuma que a imagem anterior seja compatível com um esquema migrado.
- A restauração do backup no banco ativo **não é automática**. O backup da publicação #63 foi validado isoladamente antes da migração, mas é anterior às escritas posteriores; restaurá-lo descartaria essas alterações. Para outra janela, crie e valide um backup novo e coordenado com os arquivos de checklists. A cópia externa ficou para a rotina futura e não foi verificada nessa publicação.

### Referência do Observatório Mandacaru

A comparação abaixo usa os arquivos das branches `dev`, `hml` e `main` do Observatório Mandacaru, que continham os mesmos blobs destes scripts na consulta de 11/12/2026. A presença dos três arquivos de produção na VPS, com os mesmos hashes Git, foi verificada em leitura; isso **não comprova** que o fluxo tenha sido executado ou aprovado de ponta a ponta.

- O [backup-restore-local.sh](https://github.com/sertaodigitalorg/ObservatorioMandacaru/blob/74bbb2f74313df1db820da65d131b2417a9b9783/scripts/cd/backup-restore-local.sh) cria um dump e testa sua restauração em PostgreSQL temporário sem rede. Essa restauração é **isolada**, não substitui o banco ativo. O próprio arquivo se identifica como protótipo.
- O [migrate-production-guard.sh](https://github.com/sertaodigitalorg/ObservatorioMandacaru/blob/74bbb2f74313df1db820da65d131b2417a9b9783/scripts/cd/migrate-production-guard.sh) verifica o estado das migrations Doctrine, bloqueia estados não reconhecidos e condiciona sua execução ao sucesso do backup e do teste isolado. O [deploy-production.sh](https://github.com/sertaodigitalorg/ObservatorioMandacaru/blob/74bbb2f74313df1db820da65d131b2417a9b9783/scripts/cd/deploy-production.sh) registra uma transação e verifica compatibilidade do banco antes de tentar voltar às imagens antigas; também está identificado como protótipo sujeito a testes e revisão.
- O [ADR de homologação do Mandacaru](https://github.com/sertaodigitalorg/ObservatorioMandacaru/blob/74bbb2f74313df1db820da65d131b2417a9b9783/docs/adr/ADR-010-ambiente-homologacao-hml.md) descreve um ambiente e um procedimento próprios, propostos para revisão. Não transfira scripts, credenciais, containers, versões de PostgreSQL ou permissões do Mandacaru diretamente para o VEREDAS.

### Fluxo seguro manual — implementação candidata ainda não instalada

O PR #75 contém uma implementação candidata do fluxo seguro manual. Ela ainda deve passar por revisão, empacotamento, instalação preservando a configuração existente e validação na VPS antes de qualquer ativação automática. Enquanto isso, o deploy automático permanece desabilitado e a instalação real conserva o comportamento anterior.

O controlador candidato bloqueia o acesso e as escritas durante toda a janela, cria e restaura backups em volumes isolados, simula a atualização em clone, valida migrations e só libera o gateway depois dos testes. Antes da liberação, uma falha transacional comprovadamente revertida pode retornar sem troca física; falhas posteriores usam `down()` somente para migrations explicitamente autorizadas como reversíveis e, nos demais casos, restauram banco e checklists em volumes novos. Após a liberação dos usuários, não é seguro restaurar automaticamente um snapshot sem avaliar novas escritas.

O overlay `deploy/core/compose.gateway.yaml` e a configuração `deploy/core/gateway-homologacao.conf` continuam pendentes de validação na VPS real, mas são integrados ao controlador candidato quando todos os arquivos seguros e `gateway-state/` estão presentes. Presença parcial bloqueia a publicação. O gateway responde 503 quando `gateway-state/open` não existe e oferece apenas as sondas internas de saúde e login. Não instale esses arquivos isoladamente na VPS. O teste `bash deploy/core/tests/test-gateway-homologacao.sh` valida o bloqueio em containers descartáveis; `test-transicao-gateway-homologacao.sh` parte da topologia antiga e valida a troca preservando dados e checklist; `test-transicao-gateway-rollback.sh` confirma o retorno automático quando o gateway novo não atende.

O overlay separa as redes frontend e backend, não publica portas do Core ou PostgreSQL e requer os nomes dos volumes externos em `HOMOLOGACAO_DB_VOLUME` e `HOMOLOGACAO_CHECKLIST_VOLUME`. O teste `bash deploy/core/tests/test-compose-gateway.sh` verifica a configuração expandida, mas não prova ausência de outros clientes Docker, nem substitui um teste de isolamento da instalação real.

O script `deploy/core/backup-frio.sh` cria arquivos separados para os volumes parados do PostgreSQL e dos checklists, registra a imagem PostgreSQL e os checksums e extrai o backup em volumes novos, sem substituir a origem. O controlador o utiliza somente depois de fechar o gateway e parar escritores. O teste `bash deploy/core/tests/test-backup-frio.sh` inicia PostgreSQL e dados sintéticos isolados, verifica a recuperação e recusa um backup corrompido.

O teste `CORE_MIGRATIONS_TEST_APP=/caminho/do/core/apps/core-web bash deploy/core/tests/test-migracao-backup-integrado.sh` combina backup físico, migrations Doctrine sintéticas com falha e restauração de banco e arquivos em volumes descartáveis. Requer as dependências e fixtures do Core de `sertaodigitalorg/VEREDAS-Core#19`, além das imagens locais `postgres:16` e `veredas-core-ci:local`. O teste `bash deploy/core/tests/test-publicacao-homologacao.sh` acrescenta adoção do baseline, controlador, gateway, publicação normal, falha transacional e recuperação física; ambos usam recursos sintéticos e não validam a VPS nem o proxy HTTPS real.

O script `deploy/core/verificar-migracoes.sh` compara versões executadas no PostgreSQL com um registro protegido de hashes SHA-256 dos arquivos de migration da imagem. Ele recusa metadados ausentes, versões desconhecidas e arquivos registrados alterados. `check` emite um plano vinculado à imagem, ao container PostgreSQL e ao ledger; `next` exige esse plano e gera o ledger seguinte; `adotar` registra somente um baseline já presente no esquema validado. O controlador atualiza o ledger atomicamente depois da execução e o inclui no backup. O hash cobre os arquivos de migration, não todo o código chamado por eles. O teste `bash deploy/core/tests/test-verificar-migracoes.sh` usa PostgreSQL e imagens sintéticas descartáveis.

`deploy/core/orquestrar-homologacao.sh` registra a fase da transação e chama `operacoes-homologacao.sh` para bloquear, parar escritores, criar e validar backup, simular, migrar, registrar integridade, ativar, testar e recuperar. `adotar-baseline-homologacao.sh` exige revisão completa, ID SHA-256 e a confirmação literal `ADOTAR-BASELINE`; ele não reaplica o SQL histórico. Uma interrupção preserva `publicacao-state/active` para recuperação explícita, sem iniciar outra publicação nem restaurar automaticamente depois de uma possível liberação. O teste isolado não substitui a validação operacional da VPS.

1. Definir o mecanismo versionado de migrações do Core e o registro persistente de versões e integridade, incluindo como incorporar a migração do portal do gestor já aplicada sem executá-la novamente. Estado desconhecido, migrações divergentes ou falhas devem bloquear o deploy.
2. No CI, além do banco vazio, testar upgrades sequenciais e repetição segura a partir de esquemas representativos com dados sintéticos; verificar erros, incompatibilidades e o comportamento da versão anterior. Nunca publicar dados reais nos artefatos do CI.
3. Na janela autorizada, serializar a operação, suspender escritas e confirmar os recursos exclusivos do VEREDAS. Criar backup consistente e recente do PostgreSQL **e** dos arquivos de checklists, com permissões restritas, integridade verificada e política de retenção e cópia externa definida.
4. Restaurar o backup em ambiente temporário isolado, verificar sua recuperação, aplicar nele as migrações pendentes e validar a candidata. Testar também a imagem de retorno no esquema compatível. Falha de backup, restauração ou validação bloqueia a migração ativa.
5. Aplicar somente migrações revisadas e pendentes no banco ativo, validar esquema e então publicar a imagem identificada e verificar saúde e login. Registrar versão, backup, fases e resultado sem segredos ou dados pessoais; preservar um estado de recuperação após falha ou interrupção.
6. Definir e testar previamente tratamento para falha antes e depois de liberar escritas. O retorno de imagem exige compatibilidade com o banco; restaurar banco e arquivos é uma operação destrutiva sujeita a autorização específica e pode perder escritas. Não presumir restauração automática segura após liberar usuários.

Para a implementação futura, testar pelo menos: nenhuma migração pendente, migração aplicada uma única vez, incompatibilidade de versões, falha de backup ou restauração, falha ou interrupção da migração, falha da candidata, incompatibilidade da imagem anterior e recuperação após interrupção. Cobrir banco e checklists; simulações isoladas não substituem o ensaio operacional autorizado.

### Migração do portal do gestor

A migração [20261210-homologacao-portal-gestor.sql](../deploy/core/migrations/20261210-homologacao-portal-gestor.sql) foi preparada para o esquema da homologação observado na falha de publicação da candidata `deda187fdfbb89ae6fef7ba4d60fbc5ffe0cc4c7`. Não é uma migração genérica nem é executada automaticamente. Ela falha em caso de conflito e aplica as alterações em uma transação, com tempo de espera por bloqueio limitado a cinco segundos.

Ela foi aplicada à homologação na publicação autorizada registrada em #63. Não a execute novamente sem confirmar o estado do banco e o procedimento revisado.

Antes de qualquer aplicação no banco ativo:

1. Obtenha revisão e autorização específicas; confirme a candidata, compare novamente o esquema existente e teste a migração e a validação Doctrine em uma cópia isolada e atualizada.
2. Planeje a janela e a suspensão de escritas necessárias para obter um backup consistente do banco e do volume de checklists. Verifique a integridade e a restauração do backup; defina também a cópia externa nas rotinas de backup. Não pressuponha que uma cópia externa já exista.
3. Planeje e teste o retorno. No snapshot diagnosticado, a candidata passou em `doctrine:schema:validate` após a migração, mas a imagem anterior falhou nessa validação. Isso não comprova falha de runtime, porém impede presumir compatibilidade ou rollback de imagem seguro. Restaurar o backup pode perder alterações posteriores.
4. Considere bloqueios e concorrência, valide novamente o esquema da candidata após a aplicação autorizada e só então avalie a publicação. O rollback automático de imagem não reverte a migração do banco.

O teste sintético `bash deploy/core/tests/test-migracao-homologacao.sh` requer Docker e a imagem local `postgres:16`; cria um banco temporário sem rede e verifica sucesso e rollback transacional em caso de conflito. Ele não substitui o teste de uma cópia atualizada do banco da homologação.

**PENDING_SYNC — ACCESS_UNKNOWN:** após o aceite do ambiente, o responsável funcional deve sincronizar no manual autorizado o endereço, o acesso e os avisos de indisponibilidade e eventual perda de dados durante recuperação. O Drive funcional não foi validado nesta alteração. Esta documentação não altera contratos do Core, Edge ou PWA; uma futura automação exige nova avaliação de impacto cruzado e atualização das fontes aplicáveis.
