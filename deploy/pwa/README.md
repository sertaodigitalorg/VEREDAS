# PWAs em homologação

Use o gateway de `deploy/core/gateway-homologacao.conf` na mesma origem HTTPS do Core.
Os caminhos públicos são `/canais/aluno/`, `/canais/motorista/`, `/canais/supervisor/` e
`/canais/gestor/`. Configure `PUBLIC_ORIGIN` sem caminho. As variáveis de origem
do motorista, supervisor e gestor herdam esse valor. Não use a URL de uma página como origem.

O Compose usa a rede externa `HOMOLOGACAO_FRONTEND_NETWORK` e as imagens locais
`PWA_ALUNO_IMAGE`, `PWA_MOTORISTA_IMAGE`, `PWA_SUPERVISOR_IMAGE` e `PWA_GESTOR_IMAGE`.
Não publique portas individuais. Siga a transação documentada em `deploy/core/README.md`.
Execute `bash deploy/pwa/tests/test-configuracao-pwa.sh` para validar a configuração sem publicar.
