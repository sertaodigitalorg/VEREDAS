# Perfil de Produção Enxuto e Procedimento de Recuperação (`[G08]` / `#13`)

Este documento consolida o perfil enxuto de produção/homologação do **VEREDAS** (plataforma central) e o procedimento oficial de backup coordenado e recuperação de desastres para **PostgreSQL 16 + evidências privadas de checklists**.

> **Restrição operacional:** nenhuma operação na VPS, banco ativo ou restauração em produção pode ser executada sem **autorização específica formal**, janela coordenada e teste prévio de restauração em ambiente isolado.

---

## 1. Arquitetura do perfil de produção enxuto

O perfil de produção/homologação é definido em `deploy/core/compose.yaml` (Core + PostgreSQL 16), `deploy/core/compose.gateway.yaml` (gateway HTTPS) e `deploy/pwa/compose.yaml` (canais PWA independentes):

| Componente | Estado no perfil enxuto | Regra de exposição e configuração |
|---|---|---|
| `core-web` | **Obrigatório** | Imagem versionada (`CORE_IMAGE`, `pull_policy: never`), `APP_ENV=prod`, `APP_DEBUG=0`, `PUBLIC_PWA_ALLOW_LOCAL=0`, escuta apenas em `127.0.0.1:${CORE_HTTP_PORT:-18090}:80` atrás do proxy HTTPS. |
| `db` (PostgreSQL 16) | **Obrigatório** | Imagem versionada (`POSTGRES_IMAGE`), sem porta pública no host, volume nomeado `postgres_data`, healthcheck `pg_isready`. |
| Checklists privados | **Obrigatório** | Volume nomeado `checklist_uploads` montado em `/app/var/private/driver-checklists` (fora da raiz web pública). |
| Gateway HTTPS | **Obrigatório na borda** | Encaminhamento TLS/HTTPS com cabeçalhos `X-Forwarded-Proto` confiáveis apenas via `REMOTE_ADDR`. |
| **Ollama (IA local)** | **Opcional (desativado por padrão)** | Ausente de `deploy/core/compose.yaml`. Só deve ser habilitado em host dedicado/perfil separado quando houver GPU/RAM dimensionada e aprovação municipal. |
| **pgAdmin** | **Proibido em produção/homologação** | Nunca expor pgAdmin em ambiente público ou de produção; consultas administrativas devem ocorrer apenas via túnel/acesso restrito e auditado. |
| **Redis / MQTT** | **Opcionais no perfil central** | Não são pré-requisitos do perfil enxuto central (`deploy/core/compose.yaml`). O `VEREDAS-Edge` mantém ciclo de vida, MQTT e SQLite independentes. |
| **Segredos** | **Fora do Git** | `APP_SECRET` e `POSTGRES_PASSWORD` obrigatórios via variáveis de ambiente/arquivo restrito (`0600`) fora do repositório. |

### Dimensionamento mínimo de referência (Brasil Cloud / VPS enxuta)
- **Perfil base (Core + PostgreSQL 16 + PWAs estáticas + Gateway HTTPS, sem Ollama):** 2 vCPU, 4 GB RAM, 40 GB SSD (com reserva de disco ≥ 30% livre para snapshots/backups frios temporários).
- **Perfil recomendado para operação municipal contínua:** 4 vCPU, 8 GB RAM, 80 GB SSD + armazenamento externo para cópias off-host.
- **Separação arquitetural do e-SUS:** o VEREDAS mantém banco de dados, credenciais, sessões e domínio operacional totalmente isolados do e-SUS PEC/AB. Eventuais integrações futuras devem ocorrer exclusivamente por APIs/contratos versionados e autorizados, nunca por acesso direto ao banco do e-SUS.

---

## 2. Procedimento de backup coordenado (PostgreSQL + checklists)

O backup coordenado utiliza o script versionado `deploy/core/backup-frio.sh`, garantindo consistência simultânea entre o estado transacional do PostgreSQL (`postgres_data`) e as evidências privadas de fotos (`checklist_uploads`).

### 2.1 Pré-requisitos e papéis necessários
- **Papel operacional:** operador de infraestrutura autorizado com acesso ao daemon Docker no host e permissão de parada programada.
- **Diretório de destino:** deve pertencer ao operador, estar vazio e possuir permissão estrita `0700` (`umask 077`).
- **Compatibilidade de imagem:** registrar o `Image ID` exato (`sha256:...`) da imagem PostgreSQL em execução (salvo automaticamente em `postgres-image.txt`) e a tag/digest da imagem `CORE_IMAGE` correspondente à versão do schema/migrações Doctrine.

### 2.2 Execução do backup frio coordenado
1. **Abrir janela de manutenção** e impedir novas escritas parando os containers que montam `postgres_data` e `checklist_uploads` (`docker compose -f deploy/core/compose.yaml stop core-web db`).
2. **Criar diretório protegido e executar o backup:**
   ```bash
   umask 077
   mkdir -p /var/backups/veredas/YYYYMMDD-HHMM
   chmod 700 /var/backups/veredas/YYYYMMDD-HHMM
   POSTGRES_IMAGE_ID=$(docker image inspect --format '{{.Id}}' "$POSTGRES_IMAGE")
   bash deploy/core/backup-frio.sh create \
     veredas_postgres_data \
     veredas_checklist_uploads \
     /var/backups/veredas/YYYYMMDD-HHMM \
     "$POSTGRES_IMAGE_ID"
   ```
3. **Religar a stack** (`docker compose -f deploy/core/compose.yaml up -d`) e validar `/health`.
4. **Verificar integridade imediata (`SHA256SUMS`):**
   ```bash
   bash deploy/core/backup-frio.sh verify /var/backups/veredas/YYYYMMDD-HHMM
   ```
   O conjunto válido contém obrigatoriamente:
   - `database.tar.gz`
   - `checklists.tar.gz`
   - `postgres-image.txt`
   - `SHA256SUMS`

### 2.3 Cópia externa (off-host) e política de retenção
- **Cópia externa:** replicar o diretório verificado (incluindo `SHA256SUMS` e manifesto da release com `CORE_IMAGE`) para armazenamento externo fora da VPS (object storage criptografado ou servidor secundário com acesso restrito) e revalidar `sha256sum -c SHA256SUMS` no destino.
- **Retenção mínima recomendada:**
  - **Diários:** últimos 7 dias.
  - **Semanais:** últimas 4 semanas.
  - **Pré-migração / pré-release:** manter por no mínimo 30 dias após validação da release em produção.

---

## 3. Teste de restauração isolada (obrigatório antes de migrações reais)

Nunca valide um backup restaurando sobre volumes ativos. Execute sempre em volumes descartáveis isolados:

1. Criar volumes descartáveis (`veredas_restore_db_test`, `veredas_restore_checklists_test`).
2. Restaurar o pacote verificado com `deploy/core/backup-frio.sh restore`:
   ```bash
   bash deploy/core/backup-frio.sh restore \
     /var/backups/veredas/YYYYMMDD-HHMM \
     veredas_restore_db_test \
     veredas_restore_checklists_test
   ```
3. Subir um container PostgreSQL temporário usando **exatamente** a imagem registrada em `postgres-image.txt` e uma instância isolada da `CORE_IMAGE` compatível.
4. Validar:
   - Integridade do PostgreSQL (`pg_isready` e contagem de tabelas/registros de controle, incluindo `doctrine_migration_versions`).
   - Presença e legibilidade das amostras de arquivos em `/app/var/private/driver-checklists`.
   - Abertura de `/health` e login administrativo no ambiente isolado.
5. Remover containers e volumes descartáveis ao final do ensaio.

---

## 4. Riscos residuais, perda potencial de escritas (RPO) e autorização

- **Perda potencial de escritas (RPO):** qualquer restauração a partir de backup frio retorna o sistema exatamente ao instante da última parada coordenada. Todas as escritas ocorridas **após** o backup (novos cadastros, checklists, fotos e eventos de sincronização) serão perdidas caso não exista replicação contínua/WAL archiving configurado.
- **Compatibilidade de versão no retorno:** restaurar `postgres_data` exige subir a mesma versão majoritária do PostgreSQL (`postgres-image.txt`) e uma imagem `CORE_IMAGE` compatível com as migrações registradas em `doctrine_migration_versions`.
- **Autorização formal para restauração ativa:** qualquer restauração em banco ativo ou operação na VPS exige **autorização específica formal** da coordenação técnica/municipal, registro de janela de indisponibilidade, backup preventivo do estado corrompido (quando viável) e validação pós-retorno.

---

## 5. Validação automatizada no repositório

Os contratos do perfil enxuto e do backup frio são verificados por:
- `deploy/core/tests/test-perfil-producao-enxuto.sh` (valida `deploy/core/compose.yaml`, ausência de Ollama/pgAdmin, exposição apenas loopback, segredos fora do Git, volumes e completude deste guia).
- `deploy/core/tests/test-backup-frio.sh` (valida contrato de `create`, `verify`, `restore`, permissões `0700`, `SHA256SUMS` e bloqueio de volumes em uso).
- `deploy/core/tests/test-migracao-backup-integrado.sh` (prova integrada de backup/migração).
