# Arquitetura oficial de implantação do VEREDAS Hub

## Topologia

```text
proxy HTTPS municipal
  -> 127.0.0.1:GATEWAY_HTTP_PORT
  -> Gateway VEREDAS (frontend)
       -> Core (frontend + backend)
       -> /canais/aluno/      -> PWA aluno (frontend)
       -> /canais/motorista/  -> PWA motorista (frontend)
       -> /canais/supervisor/ -> PWA supervisor (frontend)
       -> /canais/gestor/     -> PWA gestor (frontend)
  Core -> PostgreSQL 16 (backend interna)
```

Somente o Gateway publica porta, sempre em loopback na homologação. PostgreSQL não participa da frontend e não publica porta. A rede backend é `internal`. Os nomes de redes, volumes, porta e projetos são configuráveis por município em `homologacao.env` e não são universais.

## Composições

- `deploy/core/compose.yaml`: Core e PostgreSQL.
- `deploy/core/compose.gateway.yaml`: segregação de redes, volumes externos explícitos e Gateway.
- `deploy/pwa/compose.yaml`: quatro PWAs independentes, sem portas, conectados à frontend existente.

Core e Portal do Gestor participam da mesma publicação transacional v4. Aluno, Motorista e Supervisor são preservados e apenas observados; somente o serviço Gestor é recriado, ainda dentro da transação e com o Gateway fechado. O publicador não recria nenhum PWA depois da liberação. Consulte o ADR-0005; o ADR-0004 permanece como histórico do contrato v3.

## Publicação

O fluxo é `preparar → bloquear → parar → backup → validar_backup → simular → migrar → registrar → ativar → testar → liberar`.

- `preparar`: valida candidata, conjunto operacional, Gateway, PWAs, imagens, mounts, redes e estado atual.
- `bloquear`: remove atomicamente o marcador `gateway-state/open` e exige HTTP 503.
- `backup/validar_backup`: cria backup frio de PostgreSQL e checklists e restaura em recursos descartáveis.
- `simular`: aplica somente migrations legítimas num clone isolado, valida ledger, schema, health e login.
- `migrar/registrar`: aplica no alvo com `all_or_nothing: true` e atualiza ledger atomicamente.
- `ativar/testar`: ativa Core e Gestor ainda com o Gateway fechado e valida imagens, schema, login, Gateway, rota e marcador funcional do Gestor e os demais PWAs preservados.
- `liberar`: persiste atomicamente volumes resultantes e `PWA_GESTOR_IMAGE` em `homologacao.env`, grava `publicacao-state/current` com `manager_image` e somente então reabre o Gateway. A primeira adoção de `current` legado sem `manager_image` somente é aceita quando ambiente persistente e container observado do Gestor já concordam.

Falhas antes da migration recuperam as imagens anteriores de Core e Gestor sem restauração física. Falhas durante/depois da migration usam journal, reversão apenas quando explicitamente autorizada pelo hash e, quando necessário, recuperação física em novos volumes. O rollback do Gestor precisa ser confirmado por container, healthcheck e rota antes da reabertura; se não for confirmado, o Gateway permanece fechado, o journal é preservado e nenhum recibo de sucesso é emitido. Restauração do banco real continua destrutiva e exige autorização própria.

## Instalação municipal

Use `deploy/core/homologacao.env.example` como inventário de chaves, nunca como configuração pronta. O operador deve selecionar explicitamente volumes já inventariados e imagens previamente aprovadas. `identidade-operacional.sh manifest` mostra os arquivos cobertos; `digest` produz a identidade transmitida no protocolo v4 de seis campos: `release image_id manager_image_id package_sha256 deployment_script_sha256 deployment_operational_sha256`. Recibo e manifesto usam schema 4, com Core e Gestor `deployed` e Gateway, PostgreSQL e demais PWAs `preserved`.

O VEREDAS-Edge não participa da topologia, do build ou do runtime do Hub. Sua referência Git permanece apenas como composição versionada, conforme ADR-0003.
