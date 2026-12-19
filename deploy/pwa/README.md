# Deploy das PWAs do VEREDAS em homologação / produção HTTPS

Este diretório define o stack de implantação das seis aplicações Angular do `VEREDAS-PWA` para operação junto ao `deploy/core/` sob proxy reverso HTTPS (ex.: iContainer).

## 1. Construção das imagens da release

A partir da raiz do submódulo `VEREDAS-PWA`:

```bash
docker build --build-arg APP_NAME=hub -t veredas-pwa-hub:<SHA> .
docker build --build-arg APP_NAME=portal-aluno -t veredas-pwa-aluno:<SHA> .
docker build --build-arg APP_NAME=pwa-motorista -t veredas-pwa-motorista:<SHA> .
docker build --build-arg APP_NAME=pwa-monitor -t veredas-pwa-supervisor:<SHA> .
docker build --build-arg APP_NAME=pwa-paciente -t veredas-pwa-paciente:<SHA> .
docker build --build-arg APP_NAME=pwa-monitor --build-arg PORTAL_ROLE=manager -t veredas-pwa-gestor:<SHA> .
```

## 2. Variáveis obrigatórias fora do Git (`.env` do servidor)

### Stack PWA (`deploy/pwa/compose.yaml`)
- `PWA_HUB_IMAGE`
- `PWA_STUDENT_IMAGE`
- `PWA_DRIVER_IMAGE`
- `PWA_SUPERVISOR_IMAGE`
- `PWA_PATIENT_IMAGE`
- `PWA_MANAGER_IMAGE`

### Integração no Core (`deploy/core/compose.yaml`)
Preencha no ambiente `homologacao` (fora do Git) as quatro URLs HTTPS publicadas para habilitar os botões no Hub (`/pt_BR/modules`) e nas páginas públicas dos módulos (`/pt_BR/modules/education` e `/pt_BR/modules/health`), além das origens CORS das APIs de autenticação:

```env
PUBLIC_PWA_STUDENT_URL=https://aluno.<DOMINIO_BASE>
PUBLIC_PWA_DRIVER_URL=https://motorista.<DOMINIO_BASE>
PUBLIC_PWA_SUPERVISOR_URL=https://supervisor.<DOMINIO_BASE>
PUBLIC_PWA_MANAGER_URL=https://gestor.<DOMINIO_BASE>
```

Por padrão, `deploy/core/compose.yaml` herda `MOTORISTA_PWA_ORIGIN`, `SUPERVISOR_PWA_ORIGIN` e `MANAGER_PWA_ORIGIN` diretamente dessas variáveis HTTPS e mantém `PUBLIC_PWA_ALLOW_LOCAL="0"`.

## 3. Validação local da configuração

```bash
bash deploy/pwa/tests/test-configuracao-pwa.sh
```
