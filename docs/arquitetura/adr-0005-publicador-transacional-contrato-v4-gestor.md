# ADR-0005 — Publicador transacional v4 com Portal do Gestor integrado

Data: 2026-12-23

## Contexto

O ADR-0004 registrou o publicador transacional e o contrato v3. A candidata posterior introduziu o contrato v4 de seis campos e a publicação da imagem do Portal do Gestor, mas a análise CD-05.2D identificou inconsistências: `PWA_GESTOR_IMAGE` não era persistida em `homologacao.env`, `publicacao-state/current` não registrava a identidade vigente do Gestor, a recriação ocorria depois da reabertura do Gateway e fora do journal principal, e o rollback podia tolerar falha sem verificação suficiente.

Esta decisão corrige a transação sem introduzir contrato v5. ADR-0003 e ADR-0004 permanecem como histórico; em caso de divergência sobre o contrato vigente, prevalece este ADR.

## Decisão

O protocolo v4 continua tendo exatamente seis campos, nesta ordem:

```text
release image_id manager_image_id package_sha256 deployment_script_sha256 deployment_operational_sha256
```

Protocolos anteriores, campos ausentes ou excedentes, identidades divergentes e evidência ambígua falham fechados antes de efeitos operacionais indevidos.

Core e Portal do Gestor participam da mesma transação operacional:

`preparar → bloquear → parar → backup → validar_backup → simular → migrar → registrar → ativar → testar → liberar`

- `preparar` registra no journal as imagens anterior e candidata do Core e do Gestor, a referência anterior do Gestor e se `current` já contém `manager_image`, está em formato legado sem esse campo ou ainda não existe no modo de adoção aplicável.
- A primeira adoção de `current` legado somente é aceita quando `PWA_GESTOR_IMAGE` e o container observado do Gestor já concordam. Nenhum valor é presumido; divergência ou ambiguidade bloqueia a publicação.
- `ativar` ativa Core e Gestor ainda com o Gateway fechado. A validação do Gestor exige container em execução, image ID esperado, healthcheck saudável, resposta da rota interna `/canais/gestor/` e, para a imagem candidata, o marcador funcional `data-portal="manager"`.
- O publicador não recria o Gestor depois da transação. Após a liberação, ele apenas confere container, `current` e `homologacao.env` antes de emitir o recibo.
- `liberar` persiste atomicamente volumes resultantes e `PWA_GESTOR_IMAGE` em `homologacao.env`, grava `current` com `image`, `manager_image`, volumes, release e hash do ledger, e somente então reabre o Gateway. A operação é idempotente para reexecução após interrupção entre sincronização do ambiente, gravação de `current` e abertura.
- Recibo e manifesto usam schema/contrato 4. Core e Gestor são `deployed`; Gateway, PostgreSQL e PWAs Aluno, Motorista e Supervisor são `preserved`, sempre com image IDs observados. `manager_image_id` deve coincidir com `components.pwas.gestor.image_id`, com `current.manager_image`, com `PWA_GESTOR_IMAGE` persistida e com o container ativo.

## Recuperação

Falhas antes ou depois das migrations seguem os caminhos já existentes de recuperação sem restauração física, reversão explicitamente autorizada ou recuperação física em novos volumes. Em todos eles, o Gestor anterior deve ser reativado e validado antes da reabertura do Gateway.

Se o rollback do Gestor não puder ser confirmado, a recuperação falha, o Gateway permanece fechado, o journal é preservado para intervenção e nenhum recibo ou manifesto de sucesso é emitido. Não se afirma restauração com base apenas na tentativa de recriação do container.

Falha de serialização do recibo após ativação e liberação também não produz recibo parcial nem manifesto de sucesso. `current`, ledger e ambiente persistente identificam o estado consolidado, e a mesma candidata pode ser reexecutada após a correção da causa.

## Identidade operacional

A identidade operacional continua sendo o SHA-256 determinístico do manifesto de arquivos operacionais instalados, sem secrets, volumes, dados ou estados mutáveis. Para o conjunto corrigido no PR #128, a identidade calculada foi:

```text
sha256:6052c937ed685e749a3d42117ecba082a6a35e2cac187e90331f4cdce4d6fc33
```

Após a alteração posterior do Gateway no PR #129, a identidade recalculada a partir dos blobs de `community` (`910c3de04b7b194ed2e6687073af3d409df8a61f`) e de `integration` (`e8efd54911caadb5c54aca1a08ac0a1e85c22898`) é:

```text
sha256:aec2e76f54e9860933b4fb02daa7f6dacd46ef0692c9493e2ab9d4a45c7cdf5c
```

Qualquer alteração posterior em arquivo coberto pela identidade exige recalcular manifesto e digest e atualizar este registro e o handoff antes da abertura ou atualização do PR.

## Gate confiável e adoção

O validador schema 4 já está adotado em `community` e em `integration`, com os mesmos blobs do validador e dos workflows do gate nas duas branches. Ele ainda não está adotado em `main`, onde esses arquivos não existem e o publicador permanece na versão anterior ao contrato v4. Portanto, a candidata ainda não pode aprovar a si mesma para promoção a `main`.

A adoção deve ocorrer por mudança revisada que chegue à base protegida antes de o gate ser exigido para promovê-la. O workflow `pull_request_target` deve continuar executando somente código confiável da base, buscando o head apenas como objetos Git para comparação de árvores e gitlinks, sem checkout nem execução de código do contribuinte com credenciais privilegiadas. Somente após propagação controlada, homologação real da candidata corrigida e comprovação do check em PR real deve ser avaliada, com autorização própria, a inclusão em `required_status_checks`. Nenhum Ruleset é alterado por esta decisão.

## Atualização de instalação existente

O instalador inicial do Gateway não deve ser reutilizado para atualizar um conjunto já instalado. A atualização da VPS existente exige procedimento e autorização específicos, ainda não executados:

1. Confirmar janela, responsáveis, backup recente, cópia externa e restauração isolada validada.
2. Inventariar e preservar conjunto operacional atual, `homologacao.env`, `publicacao-state/current`, ledger, journal/history, `gateway-state`, volumes, redes e image IDs ativos, sem registrar secrets nas evidências.
3. Instalar o conjunto v4 completo e revisado, nunca apenas um script, preservando proprietário e permissões restritivas.
4. Conferir manifesto e digest da identidade operacional contra a candidata aprovada antes de habilitar publicação.
5. Acompanhar a primeira publicação v4 de ponta a ponta, verificando journal, `current`, ambiente persistente, containers, rota e marcador do Gestor, recibo e manifesto schema 4.
6. Se a atualização do conjunto falhar antes de qualquer publicação v4 consolidada, restaurar integralmente o conjunto anterior preservado e revalidar identidade, Gateway e componentes. Se já houver publicação v4 consolidada, não fazer rollback apenas dos scripts: preservar o estado, manter contenção conforme o journal e submeter a recuperação a autorização específica.

## Consequências

- Gateway somente é liberado após consolidação e validação de Core, Gestor, volumes, ledger e ambiente persistente.
- Publicações consecutivas e reexecução da mesma candidata devem preservar consistência entre journal, `current`, `homologacao.env`, containers, recibo e manifesto.
- O teste de origens PWA integra o workflow CD-04/CD-05.
- Esta decisão não autoriza merge, promoção para `integration` ou `main`, instalação na VPS, deploy, migration real, alteração de Rulesets, variáveis, secrets, credenciais, `authorized_keys` ou sudoers.
- Sincronização institucional permanece `PENDING_SYNC`; GitHub continua sendo a fonte técnica principal.

## Alternativas rejeitadas

- Criar contrato v5: desnecessário e ampliaria a transição sem corrigir, por si só, a transação.
- Manter a recriação do Gestor no publicador após a liberação: manteria estado fora do journal e janela de inconsistência.
- Persistir apenas `homologacao.env` sem `current.manager_image`: impediria detectar divergência entre ambiente, registro consolidado e container.
- Aceitar rollback não verificado: poderia reabrir o Gateway afirmando um estado não comprovado.
- Permitir que a candidata forneça o validador que a aprova: eliminaria a independência do gate confiável.
