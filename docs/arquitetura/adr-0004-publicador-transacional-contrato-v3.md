# ADR-0004 — Publicador transacional e contrato de implantação v3

Data: 2026-12-20

## Contexto

A homologação comprovou duas implementações complementares: o publicador transacional histórico do PR #75 preserva Gateway, backup frio, clone, journal, ledger e recuperação; o contrato v2 incorporado pelo PR #120 preserva checksums, candidata exata, recibo e manifesto. Substituir um pelo outro eliminaria garantias. O hash isolado do publicador também não identifica Compose, Gateway e scripts auxiliares que efetivamente controlam a publicação.

## Decisão

O publicador oficial é a evolução do fluxo transacional histórico. Não existe um terceiro fluxo paralelo.

O protocolo v3 preserva, na mesma ordem, os quatro campos do v2 e acrescenta `deployment_operational_sha256`:

```text
release image_id package_sha256 deployment_script_sha256 deployment_operational_sha256
```

A identidade operacional é o SHA-256 de um manifesto determinístico contendo hashes e caminhos de publicador, identidade, orquestrador, operações, backup, verificação de migrations, Compose Core, overlay Gateway, configuração Nginx e Compose PWA. Secrets, volumes, dados e estados mutáveis não participam dessa identidade.

O recibo e o manifesto usam schema/contrato 3. Eles distinguem Core `deployed` de Gateway, PostgreSQL e quatro PWAs `preserved`. Protocolos v1/v2, campos ausentes, identidade divergente ou evidência ambígua falham fechados.

Volumes e redes operacionais são nomes explícitos por município. O publicador compara os volumes configurados aos mounts ativos antes de fechar o Gateway; nomes derivados somente do projeto Compose não são aceitos. Clones usam redes e volumes exclusivos.

## Consequências

- O workflow, o conjunto operacional instalado e o validador devem mudar coordenadamente.
- Uma publicação exclusiva do Core não reconstrói nem recria PWAs; verifica disponibilidade e identidade e os registra como preservados.
- Adoção de baseline não integra o publicador e permanece operação separada, bloqueada sem autorização.
- A instalação municipal permanece self-hosted e independente; nenhum serviço novo, Kubernetes, Redis de governança ou runtime Edge é introduzido.
- A transição real exige CD-05.2B e CD-05.2D autorizadas. Esta decisão não autoriza VPS, deploy ou migration real.

## Alternativas rejeitadas

- Manter somente o v2: perderia Gateway, backup/clone, journal e recuperação.
- Incorporar somente o PR #75: perderia checksum, recibo, manifesto e candidata exata.
- Criar outro publicador: duplicaria estados e responsabilidades.
- Usar somente o hash do script: identidade insuficiente para o conjunto operacional.

## Impacto cruzado

Não altera API nem fluxo funcional percebido. Acervo Institucional, GPT_SOURCE_VEREDAS, GPT_SOURCE_PACKS e SD-Knowledge permanecem `PENDING_SYNC` para registro documental, sem substituir GitHub como MASTER técnico.
