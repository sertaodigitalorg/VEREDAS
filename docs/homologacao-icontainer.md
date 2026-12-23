# Homologação do VEREDAS no iContainer

## Estado reconciliado CD-05.2D

A implantação oficial combina as garantias históricas transacionais com o contrato de evidência. A topologia canônica está em `docs/arquitetura/implantacao-hub.md`; a decisão vigente do protocolo está no ADR-0005. O ADR-0004 permanece como histórico do contrato v3.

O contrato v4 tem exatamente seis campos e acrescenta ao v3 a identidade da imagem do Portal do Gestor, sem introduzir contrato v5. Workflow, publicador e validador rejeitam versões anteriores. Core e Gestor participam da mesma transação, ainda com o Gateway fechado. O recibo só é emitido depois de backup validado, simulação, migration quando necessária, ledger, imagens efetivas do Core e do Gestor, schema, health, login, Gateway, rota e marcador funcional do Gestor e persistência consistente de `PWA_GESTOR_IMAGE`, volumes resultantes e `publicacao-state/current`. O manifesto schema 4 marca Core e Gestor como `deployed`; Gateway, PostgreSQL e as demais PWAs são `preserved` com image IDs observados.

Os volumes configurados devem coincidir com os mounts reais. A coexistência de volumes históricos não autoriza seleção automática. Adoção de baseline não integra o publicador. Esta documentação não autoriza alterar a VPS; a transição real depende de backup atualizado, cópia externa, restauração isolada e janela CD-05.2D autorizada.

O GitHub Actions constrói a imagem do Core a partir da composição fixada no workspace e testa o esquema, `/health` e `/pt_BR/login` com PostgreSQL descartável. Após um push em `integration` no repositório oficial, a imagem aprovada pode ser publicada pelo canal SSH restrito da VPS. A homologação usa o proxy HTTPS existente do ICP, como no Mandacaru.

Este é um ambiente da plataforma central (Hub, Core e PWA) e não depende operacionalmente do VEREDAS-Edge. O checkout recursivo atual dos workflows baixa também o Edge apenas como composição de desenvolvimento/CI; sua redução a checkout mínimo deve ser avaliada na TDG-04.04, sem alteração de workflow nesta etapa. Veja a [VEREDAS-HUB-ADR-0003](arquitetura/adr-0003-separacao-operacional-veredas-edge.md) e o [registro TDG-04](tdg-04-registro-separacao-edge.md).

O primeiro ambiente entrega o Core Web e o painel administrativo, com banco dedicado e dados sintéticos. A PWA central possui ciclo próprio de publicação dentro da frente central; o Edge, como plataforma embarcada, possui build, instalação, homologação, versionamento e distribuição independentes.

## Preparar a VPS

1. Cadastre o hostname do VEREDAS no DNS e no ICP. Escolha uma porta loopback livre com `sudo ss -lntp`. O exemplo usa `18092`. O proxy HTTPS deve apontar para `http://127.0.0.1:18092`, preservar `Host`, sobrescrever `X-Forwarded-Proto` com o esquema real e aplicar as regras de acesso da homologação.
2. Instale o conjunto operacional revisado completo em `/opt/veredas-homologacao`: scripts de `deploy/core`, `compose.yaml`, `compose.gateway.yaml`, `gateway-homologacao.conf` e, no caminho irmão esperado, `deploy/pwa/compose.yaml`. Os arquivos devem pertencer ao operador que executa o publicador, sem escrita pela conta de deploy; scripts devem ser executáveis e os demais arquivos protegidos contra escrita por outros usuários. Confira `bash identidade-operacional.sh manifest` e `bash identidade-operacional.sh digest`. O host precisa de Bash 4 ou superior, Docker com Compose, `jq`, `curl`, `flock` e utilitários GNU usados pelo conjunto operacional. Dependência ausente ou inválida, configuração duplicada e arquivo operacional divergente falham no preflight, antes do lock, da leitura do pacote, do `docker load`, do fechamento do Gateway ou de qualquer alteração de estado.
3. Crie `/opt/veredas-homologacao/homologacao.env` com modo `0600` e valores exclusivos. Declare exatamente uma vez cada chave operacional, incluindo volumes, redes frontend/backend, projeto dos PWAs e imagens do Gateway e dos quatro PWAs. O projeto Core/Gateway vem de `PROJECT_NAME` em `homologacao-operacoes.conf` (padrão `veredas-homologacao`) e deve ser o mesmo usado pelo publicador e pelas operações. Somente o Gateway publica porta, em loopback; PostgreSQL não publica porta e participa apenas da rede backend interna.
4. Autorize uma conta SSH dedicada, sem grupo `docker`, com uma chave exclusiva e as opções `restrict,command="sudo -n /opt/veredas-homologacao/publicar-homologacao.sh"` em `authorized_keys`. Via `visudo`, autorize somente esse script sem argumentos (`/opt/veredas-homologacao/publicar-homologacao.sh ""`). Verifique a chave do servidor pelo console da VPS.

```dotenv
POSTGRES_IMAGE=postgres@sha256:DIGEST_VERIFICADO
POSTGRES_PASSWORD=SENHA_HEXADECIMAL_EXCLUSIVA
APP_SECRET=SEGREDO_HEXADECIMAL_EXCLUSIVO
PUBLIC_ORIGIN=https://HOSTNAME_DA_HOMOLOGACAO
CORE_HTTP_PORT=18092
GATEWAY_HTTP_PORT=18092
GATEWAY_IMAGE=nginx@sha256:DIGEST_VERIFICADO
PWA_ALUNO_IMAGE=IMAGEM_PWA_ALUNO_VERIFICADA
PWA_MOTORISTA_IMAGE=IMAGEM_PWA_MOTORISTA_VERIFICADA
PWA_SUPERVISOR_IMAGE=IMAGEM_PWA_SUPERVISOR_VERIFICADA
PWA_GESTOR_IMAGE=IMAGEM_PWA_GESTOR_VERIFICADA
HOMOLOGACAO_DB_VOLUME=municipio_veredas_postgres_data
HOMOLOGACAO_CHECKLIST_VOLUME=municipio_veredas_checklist_uploads
HOMOLOGACAO_FRONTEND_NETWORK=municipio_veredas_frontend
HOMOLOGACAO_BACKEND_NETWORK=municipio_veredas_backend
PWA_PROJECT_NAME=municipio-veredas-pwa
```

Os nomes acima são exemplos municipais, não valores universais. Antes da primeira publicação, os volumes e redes declarados devem corresponder aos mounts e redes efetivamente ativos; divergência bloqueia a transação sem seleção automática de recursos históricos.

Quando a candidata incluir o Hub da [issue #82](https://github.com/sertaodigitalorg/VEREDAS/issues/82), inclua no arquivo de ambiente os quatro destinos efetivamente roteados: `PUBLIC_PWA_STUDENT_URL`, `PUBLIC_PWA_DRIVER_URL`, `PUBLIC_PWA_SUPERVISOR_URL` e `PUBLIC_PWA_MANAGER_URL`. Use caminhos absolutos na mesma origem ou URLs HTTPS públicos. O perfil remoto fixa `PUBLIC_PWA_ALLOW_LOCAL=0`: valores ausentes ou inválidos deixam os respectivos cartões indisponíveis. O Compose instalado no host deve ser a versão revisada que encaminha essas variáveis ao Core; registrar o arquivo não altera uma instalação existente.

Após publicação autorizada, verifique em HTTPS os quatro cartões, seus destinos e os acessos esperados; confirme ausência de localhost, loopback e nomes internos. Preserve a configuração anterior para retorno. Não registre segredos nem dados pessoais nas evidências. A validação real depende da publicação da candidata e não é comprovada por este roteiro.

## Inicializar e habilitar a publicação

O primeiro push em `integration` gera o artefato `core-<commit>-attempt-<n>` após a validação. Baixe `core.tar.gz` desse artefato para a VPS e compare a tag e o ID da imagem carregada com o CI. Como operador autorizado, inicie o banco dedicado com o digest configurado no arquivo de ambiente.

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

Com a contagem `0`, inicialize o esquema pelas migrations versionadas (nunca por `doctrine:schema:create`, que deixaria o banco sem registro) e crie um administrador de teste pelo comando interativo.

```bash
veredas_hom run --rm --no-deps --user www-data -T core-web \
  php bin/console doctrine:migrations:migrate --no-interaction
veredas_hom run --rm --no-deps --user www-data core-web \
  php bin/console app:add-user --admin
```

No repositório oficial, crie o ambiente `homologacao` no GitHub Actions e restrinja deploys à `integration`. Configure as variáveis do ambiente `ICP_SSH_HOST`, `ICP_SSH_USER` e `ICP_SSH_PORT` (opcional, padrão `22`) e os segredos `ICP_SSH_KEY` e `ICP_SSH_KNOWN_HOSTS`. Para uma porta SSH fora do padrão, use `[hostname]:porta` na entrada verificada de `known_hosts`.

Com o proxy, o banco e o SSH preparados, defina `VEREDAS_HOMOLOGACAO_ENABLED=true` nas variáveis **do repositório**. Reexecute a rodada do commit atual de `integration` ou promova outra revisão. A VPS precisa alcançar o hostname HTTPS para testar a publicação pelo ICP. Se houver filtro por origem, inclua a origem de saída da VPS na regra de homologação.

## Operação

No contrato v4, o canal restrito recebe candidata, image IDs do Core e Gestor, checksum do pacote conjunto, SHA-256 esperado do publicador instalado e `deployment_operational_sha256` do conjunto operacional. Protocolos anteriores, dependência ausente, configuração ambígua, script ou conjunto divergente e checksum divergente falham antes do carregamento ou de qualquer efeito operacional. Após conferir pacote e image IDs, o publicador executa a transação `preparar → bloquear → parar → backup → validar_backup → simular → migrar → registrar → ativar → testar → liberar`: valida volumes, redes, Gateway e PWAs; fecha o acesso com HTTP 503; cria e restaura isoladamente backup frio de PostgreSQL e checklists; simula migrations em clone; aplica migrations com `all_or_nothing`; atualiza o ledger; ativa Core e Portal do Gestor ainda com o Gateway fechado; valida schema, imagens efetivas, health, login, Gateway, rota interna `/canais/gestor/` e marcador funcional `data-portal="manager"` da imagem candidata, além dos demais PWAs preservados. Antes de reabrir o Gateway, persiste atomicamente volumes resultantes e `PWA_GESTOR_IMAGE` em `homologacao.env` e grava `publicacao-state/current` com `manager_image`. O publicador não recria o Gestor depois da transação: após a liberação, apenas confere container, `current` e ambiente persistente. Em falha, o Gestor anterior somente é considerado restaurado após confirmação de container, image ID, healthcheck e rota; se o rollback não for confirmado, o Gateway permanece fechado, o journal é preservado e nenhum recibo de sucesso é emitido. A primeira adoção de `current` legado sem `manager_image` somente é aceita quando `PWA_GESTOR_IMAGE` e o container observado já concordam, sem valores presumidos. Somente depois da liberação emite um único recibo JSON v4 em stdout, distinguindo Core e Gestor `deployed` dos componentes `preserved`. Se a serialização do recibo falhar após a ativação, nenhum recibo parcial ou manifesto de sucesso é produzido; corrija a causa e reexecute a mesma candidata. As publicações são serializadas no GitHub e na VPS. A atualização coordenada do conjunto instalado e a eventual adoção da baseline de um banco sem registro são procedimentos autorizados e separados; não são automáticas.

### Atualização de um conjunto já instalado

O instalador inicial do Gateway não deve ser reutilizado para atualizar uma VPS que já possui conjunto operacional, `gateway-state`, estado de publicação ou Gateway ativo. A atualização do conjunto existente é procedimento separado, ainda não executado e dependente de autorização específica:

1. Confirmar janela, responsáveis, backup recente, cópia externa e restauração isolada validada.
2. Inventariar e preservar o conjunto operacional atual, `homologacao.env`, `publicacao-state/current`, ledger, journal/history, `gateway-state`, volumes, redes e image IDs ativos, sem registrar secrets nas evidências.
3. Instalar o conjunto v4 completo e revisado, nunca apenas um script, preservando proprietário e permissões restritivas.
4. Conferir `identidade-operacional.sh manifest` e `identidade-operacional.sh digest` contra a candidata aprovada antes de habilitar qualquer publicação.
5. Acompanhar a primeira publicação v4 de ponta a ponta, verificando journal, `current`, ambiente persistente, containers, rota e marcador do Gestor, recibo e manifesto schema 4.
6. Se a atualização do conjunto falhar antes de qualquer publicação v4 consolidada, restaurar integralmente o conjunto anterior preservado e revalidar identidade operacional, Gateway e componentes. Se já houver publicação v4 consolidada, não fazer rollback apenas dos scripts: preservar o estado, manter a contenção indicada pelo journal e submeter a recuperação a autorização específica.

Este procedimento não autoriza acesso à VPS, instalação v4, deploy, migration real, alteração de Rulesets, variáveis, secrets, credenciais, `authorized_keys` ou sudoers.

### Limites da publicação e do retorno atuais

- O CI constrói a candidata e testa um esquema criado em PostgreSQL descartável; a atualização de um banco existente é simulada no clone da transação, mas isso não substitui a homologação real nem a janela autorizada. Em `integration`, com `VEREDAS_HOMOLOGACAO_ENABLED=true`, um push pode publicar as imagens validadas. Alterar a variável, por si só, não inicia um deploy. A primeira publicação automática após a transição para o contrato v4 ainda precisa ser acompanhada de ponta a ponta.
- Banco com ledger válido recebe somente as migrations pendentes revisadas, com `all_or_nothing`, após backup frio e simulação em clone. Banco existente sem registro é bloqueado para adoção comprovada da baseline em procedimento separado. Falha antes da migration recupera a imagem anterior sem restauração física; falha durante ou depois usa reversão somente quando explicitamente autorizada pelo hash da migration e, quando necessário, recuperação física.
- A recuperação física restaura banco e checklists em **novos volumes**, preserva os volumes anteriores para diagnóstico, valida Core e Portal do Gestor anteriores e sincroniza `homologacao.env` e `publicacao-state/current` com os volumes resultantes e com a imagem anterior consolidada do Gestor antes de reabrir o Gateway. Se o rollback do Gestor não for confirmado, o Gateway permanece fechado, o journal é preservado e nenhum recibo de sucesso é emitido. Ela não sobrescreve os volumes ativos anteriores nem escolhe automaticamente entre volumes históricos coexistentes.
- Backup frio da transação não substitui política de retenção e cópia externa. Antes de uma janela real, crie backup coordenado recente, verifique sua cópia externa e restaure-o isoladamente. Restaurar um backup antigo sobre o ambiente ativo continua sendo operação destrutiva, sujeita a autorização específica, e pode descartar escritas posteriores.

### Referência do Observatório Mandacaru

A comparação abaixo usa os arquivos das branches `dev`, `hml` e `main` do Observatório Mandacaru, que continham os mesmos blobs destes scripts na consulta de 11/12/2026. A presença dos três arquivos de produção na VPS, com os mesmos hashes Git, foi verificada em leitura; isso **não comprova** que o fluxo tenha sido executado ou aprovado de ponta a ponta.

- O [backup-restore-local.sh](https://github.com/sertaodigitalorg/ObservatorioMandacaru/blob/74bbb2f74313df1db820da65d131b2417a9b9783/scripts/cd/backup-restore-local.sh) cria um dump e testa sua restauração em PostgreSQL temporário sem rede. Essa restauração é **isolada**, não substitui o banco ativo. O próprio arquivo se identifica como protótipo.
- O [migrate-production-guard.sh](https://github.com/sertaodigitalorg/ObservatorioMandacaru/blob/74bbb2f74313df1db820da65d131b2417a9b9783/scripts/cd/migrate-production-guard.sh) verifica o estado das migrations Doctrine, bloqueia estados não reconhecidos e condiciona sua execução ao sucesso do backup e do teste isolado. O [deploy-production.sh](https://github.com/sertaodigitalorg/ObservatorioMandacaru/blob/74bbb2f74313df1db820da65d131b2417a9b9783/scripts/cd/deploy-production.sh) registra uma transação e verifica compatibilidade do banco antes de tentar voltar às imagens antigas; também está identificado como protótipo sujeito a testes e revisão.
- O [ADR de homologação do Mandacaru](https://github.com/sertaodigitalorg/ObservatorioMandacaru/blob/74bbb2f74313df1db820da65d131b2417a9b9783/docs/adr/ADR-010-ambiente-homologacao-hml.md) descreve um ambiente e um procedimento próprios, propostos para revisão. Não transfira scripts, credenciais, containers, versões de PostgreSQL ou permissões do Mandacaru diretamente para o VEREDAS.

### Limites restantes de backup e recuperação

O contrato v4 automatiza backup frio, restauração isolada de validação, clone, journal, ledger, ativação transacional do Portal do Gestor antes da liberação do Gateway e recuperação física em novos volumes. Continuam fora do publicador: retenção e cópia externa dos backups, adoção de baseline, restauração destrutiva sobre volumes ativos, atualização do conjunto já instalado e a transição real da VPS. Esses itens exigem revisão, janela e autorização próprios.

A política permanece bloquear a operação em caso de falha ou estado ambíguo e solicitar autorização específica para qualquer restauração destrutiva; nunca sobrescrever automaticamente o banco ativo.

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

**PENDING_SYNC — TDG-04:** após revisão e aprovação da VEREDAS-HUB-ADR-0003 e do registro TDG-04, sincronizar a separação entre plataforma central e plataforma embarcada no Acervo Institucional e, como fonte derivada, no GPT_SOURCE_VEREDAS/GPT_SOURCE_PACKS. Nenhuma publicação remota foi executada nesta etapa.
