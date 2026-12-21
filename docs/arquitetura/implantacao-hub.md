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

Uma publicação do Core opera somente a composição Core/Gateway. A composição PWA tem ciclo próprio. O publicador observa os quatro serviços, exige imagens configuradas e sondas disponíveis, mas não os recria.

## Publicação

O fluxo é `preparar → bloquear → parar → backup → validar_backup → simular → migrar → registrar → ativar → testar → liberar`.

- `preparar`: valida candidata, conjunto operacional, Gateway, PWAs, imagens, mounts, redes e estado atual.
- `bloquear`: remove atomicamente o marcador `gateway-state/open` e exige HTTP 503.
- `backup/validar_backup`: cria backup frio de PostgreSQL e checklists e restaura em recursos descartáveis.
- `simular`: aplica somente migrations legítimas num clone isolado, valida ledger, schema, health e login.
- `migrar/registrar`: aplica no alvo com `all_or_nothing: true` e atualiza ledger atomicamente.
- `ativar/testar/liberar`: ativa candidata ainda fechada, valida imagem, schema, login, Gateway e PWAs, registra estado e só então reabre.

Falhas antes da migration recuperam a imagem anterior sem restauração física. Falhas durante/depois da migration usam journal, reversão apenas quando explicitamente autorizada pelo hash e, quando necessário, recuperação física em novos volumes. Restauração do banco real continua destrutiva e exige autorização própria.

## Instalação municipal

Use `deploy/core/homologacao.env.example` como inventário de chaves, nunca como configuração pronta. O operador deve selecionar explicitamente volumes já inventariados e imagens previamente aprovadas. `identidade-operacional.sh manifest` mostra os arquivos cobertos; `digest` produz a identidade transmitida no protocolo v3.

O VEREDAS-Edge não participa da topologia, do build ou do runtime do Hub. Sua referência Git permanece apenas como composição versionada, conforme ADR-0003.
