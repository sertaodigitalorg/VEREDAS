# Primeira publicação do Core

> Arquitetura reconciliada: consulte `docs/arquitetura/implantacao-hub.md`, o ADR-0005 e o guia de [perfil de produção enxuto e recuperação (`#13`)](../../docs/perfil-producao-e-recuperacao.md). O ADR-0004 permanece como histórico do contrato v3. O publicador oficial é transacional e usa contrato v4; versões anteriores não representam a implantação completa.

## Entrada operacional reconciliada

- copie `homologacao.env.example` para `homologacao.env`, preencha fora do Git e aplique modo `0600`;
- fixe nomes reais de volumes e redes; o publicador recusa mounts divergentes e não cria banco silenciosamente;
- mantenha `deploy/pwa/compose.yaml` instalado junto da composição independente dos PWAs;
- gere `bash identidade-operacional.sh manifest` e `bash identidade-operacional.sh digest` para revisar a identidade do conjunto;
- execute `make test-deploy-contract` e `make test-deploy-integration` na raiz.

O protocolo aceito tem exatamente seis campos: `release image_id manager_image_id package_sha256 deployment_script_sha256 deployment_operational_sha256`. Protocolos anteriores ao v4 são rejeitados antes de carregar as imagens ou alterar o ambiente. Core e Portal do Gestor participam da mesma transação, ainda com o Gateway fechado; `PWA_GESTOR_IMAGE` e `publicacao-state/current` registram a identidade consolidada do Gestor antes da liberação. A transição deve atualizar conjunto instalado e workflow coordenadamente; não substitua apenas um script.

Este perfil entrega a plataforma central — Core e painel administrativo com PostgreSQL privado — sem dependência operacional do VEREDAS-Edge. A VM usa o Nginx no host para HTTPS. As PWAs pertencem à frente central e possuem ciclo próprio de publicação; o Edge é a plataforma embarcada, com build, instalação, homologação, versionamento e distribuição independentes. Os links de PWA presentes no Core desta revisão ainda usam endereços de desenvolvimento. A publicação inicial mantém as rotas externas de API fechadas enquanto a integração dos clientes é validada. Veja a [VEREDAS-HUB-ADR-0003](../../docs/arquitetura/adr-0003-separacao-operacional-veredas-edge.md) e o [registro TDG-04](../../docs/tdg-04-registro-separacao-edge.md).

O Compose recebe imagens e segredos por arquivo externo. O servidor PHP roda com `APP_ENV=prod`. O processo web inicia o Apache. A criação do esquema e do primeiro usuário são operações explícitas.

Para uma candidata que inclua o Hub configurável da [issue #82](https://github.com/sertaodigitalorg/VEREDAS/issues/82), configure os quatro destinos públicos no arquivo externo, sem alterar templates:

```dotenv
PUBLIC_PWA_STUDENT_URL=/canais/aluno/
PUBLIC_PWA_DRIVER_URL=https://motorista.example.org/
PUBLIC_PWA_SUPERVISOR_URL=https://supervisor.example.org/
PUBLIC_PWA_MANAGER_URL=https://gestor.example.org/portal/
```

Os endereços são sintéticos; substitua-os pela topologia aprovada. Use caminho absoluto na mesma origem ou URL HTTPS público para outra origem. O perfil remoto fixa `PUBLIC_PWA_ALLOW_LOCAL=0`; um destino ausente ou inválido deixa o cartão indisponível. Preserve essas variáveis na configuração anterior para retorno e recrie o Core conforme o procedimento autorizado ao alterá-las. A disponibilidade do Hub depende da integração e publicação da candidata; este texto não comprova sua implantação.

**Revisão validada localmente.** O Core `bb106e5c` incorpora a atualização de dependências e os ajustes funcionais testados em `c87bc7f1`. A auditoria do Composer em 5 de dezembro de 2026 retornou zero avisos e a suíte passou com 89 testes e 519 asserções em PostgreSQL sintético. A publicação na VM e o aceite funcional seguem o roteiro abaixo. [Correções do Core](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/5)

## Preparar a versão candidata

No checkout da revisão revisada da `main`, confira `git status --short --branch` e `git submodule status`. Os submódulos devem corresponder aos ponteiros da revisão. Se o clone tiver sido feito sem submódulos, inicialize somente o Core com `git submodule update --init VEREDAS-Core`. O gitlink do `VEREDAS-Edge`, enquanto existir no Hub, é referência de compatibilidade e desenvolvimento, não requisito de build ou execução deste perfil; sua eventual remoção exige decisão e migração próprias. Rode como o operador inicialmente conectado por SSH. Use BuildKit com o plugin Buildx para aplicar a lista de exclusões em `Dockerfile.dockerignore`.

```bash
cd "$HOME/veredas"
release=$(git rev-parse HEAD)
sudo docker buildx version
sudo env DOCKER_BUILDKIT=1 docker build -f deploy/core/Dockerfile -t "veredas-core:$release" .
sudo docker pull postgres:16
sudo docker image inspect --format '{{.Id}}' "veredas-core:$release"
sudo docker image inspect --format '{{index .RepoDigests 0}}' postgres:16
```

Registre o commit do workspace, o commit do Core, a tag e o ID da imagem do Core e o digest do PostgreSQL no registro local da versão. Preserve a imagem identificada e uma cópia do Compose da revisão. Em novas publicações, preserve também o conjunto ativo anterior antes de trocar. Compare os identificadores imediatamente antes de ativar ou restaurar uma versão.

Antes de atualizar uma instalação ativa, teste a candidata no mesmo host em um projeto Compose exclusivo de validação. Use a imagem candidata, uma porta loopback livre, um arquivo de ambiente com segredos sintéticos e volumes separados. Inicialize apenas o banco vazio desse projeto e verifique `/health`, o HTTP 200 na página de login e a entrada com um administrador sintético. Se houver falha, registre os logs e o estado de saúde do contêiner de validação. Faça a troca em produção somente após o teste, com a configuração e a imagem anteriores preservadas para retorno manual.

Crie `$HOME/.config/veredas/producao.env`, fora do checkout, com permissão `600`. Gere cada segredo separadamente com `openssl rand -hex 32` em sessão privada. Use apenas hexadecimal na senha do banco, pois o Compose a inclui em uma URL. Preserve os segredos existentes nas atualizações.

```dotenv
CORE_IMAGE=veredas-core:COMMIT_COMPLETO
POSTGRES_IMAGE=postgres@sha256:DIGEST
PUBLIC_ORIGIN=https://IP_PUBLICO
CORE_HTTP_PORT=18090
APP_SECRET=SEGREDO_HEXADECIMAL
POSTGRES_PASSWORD=OUTRO_SEGREDO_HEXADECIMAL
```

Na sessão SSH, defina a função para operar o projeto fixo:

```bash
veredas_prod() {
  sudo docker compose --project-name veredas-producao \
    --env-file "$HOME/.config/veredas/producao.env" \
    -f "$HOME/veredas/deploy/core/compose.yaml" "$@"
}
veredas_prod config --quiet
veredas_prod up -d --wait db
```

## Inicializar o banco vazio

Confirme que o banco dedicado não tem relações de aplicação. Caso haja qualquer relação, pare e identifique a origem dos dados antes de continuar.

```bash
veredas_prod exec -T db psql -v ON_ERROR_STOP=1 -U veredas -d veredas \
  -c "SELECT schemaname, tablename FROM pg_tables WHERE schemaname NOT IN ('pg_catalog', 'information_schema');"
```

Com zero tabelas, crie o esquema inicial pelas migrations versionadas (nunca por `doctrine:schema:create`, que deixaria o banco sem registro de migrations) e o administrador em sessão interativa. Digite a senha apenas no prompt protegido.

```bash
veredas_prod run --rm --user www-data core-web php bin/console doctrine:migrations:migrate --no-interaction
veredas_prod run --rm --user www-data core-web php bin/console doctrine:schema:validate
veredas_prod run --rm --user www-data core-web php bin/console app:add-user --admin
veredas_prod up -d --wait core-web
curl -fsS http://127.0.0.1:18090/health
```

A sondagem HTTP verifica o processo. A validação do esquema verifica a conexão e o mapeamento do banco. Em atualizações, mudanças de esquema devem ter procedimento de migração e recuperação validado antes da troca de imagem.

Antes de carregar dados municipais, confirme backup com retenção e cópia fora da VM. Inclua o PostgreSQL, as evidências persistentes e a configuração necessária para recuperação. Valide a restauração em ambiente isolado. Mantenha dumps e segredos com acesso restrito.

## Conectar o Nginx

No servidor HTTPS existente, substitua a resposta temporária pela configuração abaixo. Preserve o certificado, a rota ACME no servidor HTTP e as regras de acesso restrito. O proxy deve sobrescrever os cabeçalhos de origem. Mantenha o Core acessível somente via loopback no host e na rede Docker do projeto, pois ele confia no proxy que abre a conexão HTTP.

```nginx
location ~* ^/api(?:/|$) {
    return 404;
}

location / {
    proxy_pass http://127.0.0.1:18090;
    proxy_set_header Host $host;
    proxy_set_header Forwarded "";
    proxy_set_header X-Forwarded-For "";
    proxy_set_header X-Forwarded-Host "";
    proxy_set_header X-Forwarded-Port "";
    proxy_set_header X-Forwarded-Proto https;
}
```

Valide com `sudo nginx -t` antes de recarregar. Pela origem autorizada, teste `/health`, o login em `/pt_BR/login`, o redirecionamento para a área administrativa, o acesso ao painel e a saída da sessão. Confirme que o banco não tem porta publicada e que `/api/v1/sync` responde com `404` no proxy.

Em caso de falha na primeira instalação, restaure a resposta temporária do Nginx, recarregue após validar a configuração e preserve os volumes para diagnóstico. Registre esta primeira release como referência somente depois do aceite. Nas próximas atualizações, o responsável municipal aciona manualmente o retorno usando a imagem e a configuração anteriores. Alinhe o estado do PostgreSQL e das evidências persistentes com a versão restaurada quando houver mudanças incompatíveis. Consulte a [governança de publicação](../../docs/governanca-publicacao.md).

**PENDING_SYNC — Drive funcional.** Após o aceite, conciliar o endereço de acesso e o procedimento de entrada, saída e contingência do painel com o manual funcional. Confirmar com o responsável quando as PWAs estarão disponíveis.
