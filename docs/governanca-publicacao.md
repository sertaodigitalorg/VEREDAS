# Governança de publicação do VEREDAS

Diretriz definida em 4 de dezembro de 2026. A implementação dos mecanismos de publicação segue no [gate técnico do MVP](technical-decision-gate-mvp-1.0.md) e na [issue #2](https://github.com/sertaodigitalorg/VEREDAS/issues/2).

| Contexto | Origem | Publicação |
| --- | --- | --- |
| Homologação controlada | `integration` (versão beta em homologação) | CI/CD automático no iContainer, seguindo o padrão operacional do Mandacaru, após aprovação dos checks |
| Versão produtiva oficial | `main` do VEREDAS | Referência para quem opera uma instância própria |
| Produção de Marizópolis | Versão escolhida da `main` oficial ou de um fork aprovado pelos responsáveis municipais | Atualização e retorno de versão acionados manualmente pela equipe autorizada, na Brasil Cloud |

## Fluxo entre repositórios

1. As contribuições entram por `community`; a candidata avança de `community` para `integration` e, após aceite da homologação, de `integration` para `main`, preservando a governança de origem dos PRs.
2. Em cada etapa, confira e registre o commit fixado de Core e PWA no workspace contra a branch correspondente de cada componente e, quando houver composição integrada, a versão compatível do Edge. A igualdade de conteúdo não implica igualdade de commits. Os gitlinks atuais são referência de compatibilidade e desenvolvimento, não dependência operacional obrigatória do produto central em relação ao Edge. O procedimento para conciliar os gitlinks com as regras de origem das promoções ainda requer definição revisada; não contorne os bloqueios existentes nem remova gitlinks sem decisão e migração próprias.
3. Na `integration` oficial, o CI constrói e testa a imagem do Core e o CD de homologação permanece exclusivo da Sertão Digital. O workflow de validação da `main` oficial constrói e testa o Core em PRs para `main` e em pushes na `main`, sem publicar imagem ou executar deploy. Esses testes não substituem a validação específica do PWA nem a homologação embarcada do Edge.
4. Cada prefeitura recebe uma versão aprovada da `main` oficial em seu fork e administra seu próprio CI/CD, credenciais e ambiente. O workflow oficial de homologação não publica por forks. A seleção da versão e a aprovação da publicação municipal permanecem com os responsáveis autorizados.

O workflow de validação da `main` usa PostgreSQL descartável e dados sintéticos; não comprova compatibilidade com bancos já existentes. Cada implantação deve validar migrações, backup e recuperação para seu ambiente.

## Plataformas central e embarcada

Conforme a [VEREDAS-HUB-ADR-0003](arquitetura/adr-0003-separacao-operacional-veredas-edge.md) e o [registro TDG-04](tdg-04-registro-separacao-edge.md), o ecossistema possui duas frentes complementares com governança compartilhada:

- **Plataforma central:** Hub, Core e PWA, infraestrutura central, banco de dados e CI/CD integrado de produto. Deve poder ser instalada e executada sem o Edge.
- **Plataforma embarcada:** VEREDAS-Edge, gateways, firmware, RFID, NFC, GPS, sensores, operação offline e sincronização, com build, instalação, homologação, versionamento, CI/CD e distribuição independentes. Dispositivos previstos ou candidatos só devem ser descritos como homologados quando constarem de matriz aprovada, com dispositivo, arquitetura, versão e evidências.

O Edge não é dependência operacional obrigatória do Hub. A integração ocorre por APIs, protocolos e contratos versionados, e o Hub pode registrar versões compatíveis do Edge sem exigir sua execução local. A distribuição municipal do produto central e a distribuição embarcada são independentes; uma não deve bloquear a outra, salvo incompatibilidade de contrato explicitamente registrada. Atualizações OTA do Edge não são obrigatórias no MVP embarcado.

A separação operacional não altera Rulesets, checks obrigatórios, proveniência das promoções nem o fluxo feature/fix para `community`, `integration` e `main` nos quatro repositórios. O Edge permanece como primeiro piloto da correção de governança da TDG-04.02.

## Rastreabilidade da candidata

Ao iniciar a homologação, registrar uma issue no VEREDAS com título iniciado por `Publicação:`. Nela, reunir as issues de trabalho, os PRs da candidata e os resultados da homologação e da distribuição. Usar a mesma referência `Publicação: #56` na descrição dos dois PRs. Em `integration`, registrar a revisão candidata e os testes executados. Em `main`, registrar a revisão oficial e a tag SemVer se houver uma release. Encerrar a issue após registrar o resultado da distribuição.

A [regra de contribuição](../.github/copilot-instructions.md#rastreabilidade-de-contribuições-e-publicações) também orienta a conferência das issues de trabalho na entrada por `community`.

### Validação automática da rastreabilidade

O check `Issues vinculadas` valida a mesma issue `Publicação:` nas duas etapas da
promoção. Em um PR para `main`, o SHA de `integration` deve corresponder ao merge
de uma única promoção `community -> integration`, e a referência dessa promoção
deve ser idêntica à referência do novo PR.

Como os status checks do GitHub são associados ao commit, o workflow consulta e
valida em conjunto todos os PRs abertos que compartilham o mesmo SHA. Uma
execução válida de outro PR não pode aprovar o contexto enquanto qualquer PR
aberto com esse SHA violar a política. Eventos do PR que alteram descrição,
conteúdo ou estado reexecutam a validação; o fechamento também revalida os PRs
restantes. As execuções concorrentes são serializadas por repositório e SHA.

O evento `pull_request_target` nunca executa o código da contribuição. O checkout
é fixado explicitamente em `github.event.pull_request.base.sha`, proveniente da
branch protegida, e usa credenciais não persistentes.

Como o repositório é público, uma política de execução do GitHub Actions deve
autorizar `pull_request_target` exclusivamente para
`.github/workflows/governanca-promocoes.yml`. Não amplie a autorização para
outros workflows nem permita checkout ou execução do head do PR.

## Homologação no iContainer

O [roteiro de homologação](homologacao-icontainer.md) descreve a instalação no iContainer e a ativação das publicações automáticas.

Cada atualização na branch de integração deve validar a revisão central completa, incluindo os commits fixados de Core e PWA. Enquanto existir, o gitlink do Edge é apenas referência de compatibilidade e não deve exigir checkout, build ou artefatos embarcados no CI do produto central. Após sucesso no CI, o CD publica os artefatos dessa mesma revisão e roda os testes de fumaça em HTTPS. Publicações concorrentes devem ser serializadas. Uma falha no CI bloqueia a publicação. Uma falha na implantação ou no teste de fumaça deve ser registrada no resultado do pipeline.

No iContainer, usar projeto Compose, rotas, portas locais, credenciais, volumes e banco próprios do VEREDAS. Aplicar o padrão de proxy HTTPS do Mandacaru com serviços HTTP atrás do proxy e banco em rede privada. Usar dados sintéticos nos testes controlados.

## Atualização manual em Marizópolis

1. O responsável municipal escolhe quando atualizar e registra a origem e o commit da versão desejada. Uma tag pode identificar a versão, desde que seja resolvida para um commit. Para um fork, registrar o repositório, a revisão aprovada e a procedência das imagens. Um push ou merge na `main` ou no fork apenas disponibiliza a revisão para seleção.
2. Antes de trocar a versão, conferir os artefatos da candidata e gravar um manifesto com os commits, as identidades imutáveis das imagens e a configuração operacional correspondente. Preservar o manifesto, a configuração e as imagens da última versão validada durante a publicação e a janela de retorno. Manter os segredos no host, em armazenamento restrito.
3. Validar o acesso às imagens anterior e candidata e a compatibilidade do banco e dos arquivos persistentes. Se houver mudança de esquema ou formato, verificar backup e recuperação antes da troca e registrar como recuperar a versão anterior com os dados consistentes.
4. Acionar a publicação manual, com as imagens fixadas no manifesto da candidata. Testar HTTPS, saúde do Core e os fluxos de login e acesso às PWAs incluídas. Registrar a versão como ativa após a validação.
5. Se a publicação ou a validação falhar, o responsável municipal aciona o retorno com o manifesto anterior e repete os testes de fumaça. Se houve mudança incompatível de esquema ou de dados, executar o procedimento de recuperação validado para essa mudança junto com o retorno das imagens. Registrar o resultado e a versão efetivamente ativa.

Na primeira instalação, registrar a ausência de release anterior. Em caso de falha antes do aceite, retirar a candidata de serviço e preservar os registros para diagnóstico. A primeira versão validada servirá de referência para os retornos seguintes.

## Implementação e impacto operacional

O pipeline de homologação e o procedimento manual dependem de um perfil de execução remoto validado, de imagens versionadas, de configuração HTTPS por ambiente e de uma estratégia de inicialização e evolução do banco. O Compose de desenvolvimento mantém seus usos locais. A ativação dos ambientes depende dos acessos e parâmetros operacionais de cada host.

**PENDING_SYNC — Drive funcional.** Após revisar o fluxo e validar os ambientes, conciliar os responsáveis municipais, endereços, janela de atualização e orientações de contingência com o manual funcional MASTER. A documentação técnica pode orientar a conciliação. Nenhum endereço, procedimento municipal executado ou aceite funcional foi verificado neste registro.

## Pré-publicação: Definition of Done e gate local (#83)

Antes de encaminhar a candidata, verificar os critérios e evidências da [política de DoD e gate local](definition-of-done-gate-local.md) para todas as entregas incluídas. Testes unitários e funcionais **locais** são obrigatórios quando há mudança de software; falha, skip e ausência de execução **não são PASS**. Registrar SHA exato, ambiente, comandos, resultados, impacto cruzado, documentação com links e versões e N/A legítimos. Separar gate local pré-publicação da homologação HTTPS pós-publicação descrita acima. Abrir/reutilizar a mesma issue `Publicação:` conforme #45 após o gate, sem contornar revisões, checks ou autorizações. Se Acervo Institucional/GPT_SOURCE/Source Pack ainda não foram sincronizados, registrar PENDING_SYNC e não alegar aceite documental completo.
