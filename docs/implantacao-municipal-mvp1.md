# Guia de Implantação Municipal — VEREDAS MVP 1.0 (`[VER-14]`)

- **Issue central:** `sertaodigitalorg/VEREDAS#28` (refs `#2`, `#6`, `#13`, `#15`, `#27`, `#119`, `#127`, `#134`, `#135`, `#136`, `#138`, `#156`)
- **Modelo de implantação:** self-hosted, **1 instância dedicada por município** (sem `tenant_id` nem multi-tenancy municipal).
- **Governança de produção:** este guia padroniza o pacote de release integrada e recuperação; **nenhum deploy em produção é autorizado automaticamente** sem aprovação explícita da coordenação e homologação aprovada (`#138` / `#29`).

---

## 1. Pré-requisitos e Arquitetura de Release Integrada

1. **Alinhamento de gitlinks no Workspace `VEREDAS`:**
   - `VEREDAS-Core`: revisão homologada com migrações Doctrine versionadas em PostgreSQL 16 (sem `doctrine:schema:update --force`).
   - `VEREDAS-PWA`: revisão homologada com builds multi-stage (`nginx:1.27-alpine`, sem Node/npm/`node_modules`) e mesma origem HTTPS (`PUBLIC_ORIGIN`).
   - `VEREDAS-Edge`: componente operacional independente (`ADR-0003`), implantado apenas quando houver dispositivo embarcado no município.
2. **Perfil de produção enxuto (`#13` — `docs/perfil-producao-e-recuperacao.md`):**
   - Serviços centrais obrigatórios: `core-web`, `postgres:16` e gateway reverso HTTPS (`deploy/core/compose.yaml` + `deploy/core/compose.gateway.yaml` + `deploy/pwa/compose.yaml`).
   - Serviços auxiliares de desenvolvimento (**Ollama**, **pgAdmin**, **Redis**, **MQTT**) permanecem **fora** do perfil de produção enxuto.
   - `core-web` escuta exclusivamente em loopback (`127.0.0.1:${CORE_HTTP_PORT:-18090}:80`); nenhuma porta individual de PWA ou banco é exposta publicamente.

---

## 2. Variáveis de Ambiente e Defaults Seguros

> **Segredos nunca entram no Git.** Preencher exclusivamente em arquivo `.env` local com permissão restrita (`chmod 600`) ou cofre da infraestrutura municipal.

| Variável | Valor obrigatório / padrão seguro | Finalidade |
| --- | --- | --- |
| `APP_ENV` | `prod` | Modo de produção Symfony |
| `APP_DEBUG` | `0` | Desabilita profiler e stack traces |
| `APP_SECRET` | Segredo aleatório >= 32 bytes (fora do Git) | Assinatura de sessões e CSRF |
| `APP_OPERATION_TIMEZONE` | Fuso IANA municipal (ex.: `America/Sao_Paulo`) | Validade de CNH e janelas operacionais (`#15`) |
| `POSTGRES_PASSWORD` | Senha forte (fora do Git) | Credencial exclusiva do banco `veredas_core` |
| `PUBLIC_ORIGIN` | `https://<dominio-municipal>` (sem barra final/caminho) | Mesma origem HTTPS para Core e canais PWA |
| `PUBLIC_PWA_ALLOW_LOCAL` | `0` | Bloqueia origens `localhost` em homologação/produção |
| `PUBLIC_MANAGER_REGISTRATION_ENABLED` | `0` | Política híbrida de gestores (`#136`): autoinscrição pública desligada por padrão |
| `CORE_IMAGE` / `POSTGRES_IMAGE` / `PWA_*_IMAGE` | Imagens imutáveis por SHA/digest | Reprodutibilidade e rollback determinístico |

---

## 3. Procedimento de Implantação Inicial e Atualização Transacional

1. **Backup frio prévio obrigatório (`deploy/core/backup-frio.sh`):**
   - Executar `bash deploy/core/backup-frio.sh create` antes de qualquer atualização.
   - Verificar integridade com `bash deploy/core/backup-frio.sh verify` (`SHA256SUMS`, `postgres-image.txt` e volume `checklist_uploads`).
   - Em toda release com nova migração Doctrine, validar restauração isolada em banco descartável antes de aplicar no ambiente alvo.
2. **Subida e migração controlada:**
   - Aplicar `deploy/core/compose.yaml`, `deploy/core/compose.gateway.yaml` e `deploy/pwa/compose.yaml` com imagens versionadas.
   - Executar migrações Doctrine em transação única (`php bin/console doctrine:migrations:migrate --no-interaction`) e confirmar paridade com `php bin/console doctrine:migrations:up-to-date --fail-on-unregistered` e `php bin/console doctrine:schema:validate`.
3. **Configuração inicial institucional (`#15`):**
   - Autenticar como `ROLE_ADMIN` inicial (trocando credencial no primeiro acesso) e configurar `/pt_BR/admin/settings/institutional` (nome do município, órgão, fuso IANA).
   - Confirmar ausência de contas de demonstração ou credenciais expostas (`#86`).
4. **Rollback determinístico:**
   - Em caso de falha no healthcheck ou regressão crítica, restaurar as tags/digests de imagem anteriores e, se houve alteração de schema, restaurar o backup frio verificado (`deploy/core/backup-frio.sh restore`) em janela controlada.

---

## 4. Verificação Pós-Implantação (HTTPS e Canais)

1. `GET https://<dominio>/health` e `GET https://<dominio>/api/v1/health` → **HTTP 200**.
2. `GET https://<dominio>/` e `GET https://<dominio>/pt_BR/login` → **HTTP 200**, `<html lang="pt-BR">`, zero credenciais de demonstração (`#86`, `#151`).
3. `GET https://<dominio>/home.webmanifest` e `GET https://<dominio>/pt_BR/modules` → **HTTP 200**.
4. Canais publicados (`aluno`, `motorista`, `supervisor`, `gestor` em `/canais/<canal>/`) → **HTTP 200**, com `<base href="/canais/<canal>/">` e `data-portal="manager"` no Portal do Gestor (`#127`).
5. Cabeçalhos de segurança HTTP (`CSP`, `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`) ativos nas respostas (`#105`).

---

## 5. Gate de Autorização para Produção

A passagem de homologação para produção municipal exige **simultaneamente**:
- [ ] Homologação funcional piloto aprovada (`#138` / `#29`) com dados sintéticos e zero bloqueadores P0.
- [ ] Dependências de segurança e auditoria integradas (`#13`, `#27`, `#134`, `#135`, `#136`).
- [ ] Backup frio verificado e ensaio de restauração isolada registrados.
- [ ] Autorização formal registrada pelo responsável técnico e gestor municipal.
