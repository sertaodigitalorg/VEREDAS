# PWAs em homologa??o

Use o gateway de `deploy/core/gateway-homologacao.conf` na mesma origem HTTPS do Core.
Os caminhos p?blicos s?o `/canais/aluno/`, `/canais/motorista/`, `/canais/supervisor/` e
`/canais/gestor/`. Configure `PUBLIC_ORIGIN` sem caminho. As vari?veis de origem
do motorista, supervisor e gestor herdam esse valor. N?o use a URL de uma p?gina como origem.

O Compose usa a rede externa `HOMOLOGACAO_FRONTEND_NETWORK` e as imagens locais
`PWA_ALUNO_IMAGE`, `PWA_MOTORISTA_IMAGE`, `PWA_SUPERVISOR_IMAGE` e `PWA_GESTOR_IMAGE`.
N?o publique portas individuais. Siga a transa??o documentada em `deploy/core/README.md`.
Execute `bash deploy/pwa/tests/test-configuracao-pwa.sh` para validar a configura??o sem publicar.
