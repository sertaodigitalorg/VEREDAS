# CD-03 — Proteção contra regressão de gitlinks

## Objetivo

Detectar retrocessos não intencionais dos submódulos do Hub antes da
promoção de uma candidata. A regressão histórica de `VEREDAS-Core`
`776fea5b3af19b66841549715e6ed60eca1864b8` para
`da4a54bf6bf356d80017ae44a3e5a40da99d60dd` é o caso de referência:
se a referência anterior for `776fea5` e a candidata for `da4a54b`, a
guarda classifica `REGRESSION` e reprova.

## Funcionamento

`.github/scripts/validar_gitlinks.py` compara os gitlinks da árvore
anterior com os da árvore candidata efetivamente integrada e informa, para
cada submódulo, caminho, repositório, referência anterior, candidata,
classificação e diagnóstico.

| Classificação | Significado | Resultado |
|---|---|---|
| `UNCHANGED` | referência preservada e commit disponível | permite |
| `FORWARD` | referência anterior é ancestral da candidata | permite, sujeito aos demais testes |
| `REGRESSION` | candidata é ancestral da referência anterior | bloqueia |
| `DIVERGENT` | históricos divergentes | bloqueia |
| `UNRESOLVED` | commit, repositório, URL ou histórico indisponível; submódulo adicionado ou removido | bloqueia |
| `APPROVED_ROLLBACK` | reservada para política futura | não é emitida nesta etapa |

A ancestralidade é determinada no histórico completo de commits de cada
repositório oficial, clonado temporariamente sem blobs
(`--filter=blob:none`). Não se compara com o HEAD remoto mais recente do
submódulo e nenhum submódulo é atualizado automaticamente. URLs fora dos
três repositórios oficiais esperados falham fechado.

## Contextos comparados

- **PR para `community`, `integration` ou `main`:** base do PR
  (`pull_request.base.sha`) contra a árvore de merge candidata
  (`github.sha` do evento), que representa a integração efetiva.
- **Push resultante de merge:** `github.event.before` contra
  `github.sha`. Referência anterior zerada ou indisponível reprova.
- **Alterações concorrentes na base:** eventos `synchronize`, `reopened`,
  `ready_for_review` e `edited` revalidam. Se a base avançar sem novo
  evento do PR, o resultado pode ficar desatualizado; a adoção como check
  obrigatório deve considerar exigência de branch atualizada ou reexecução
  antes do merge. Nenhum Ruleset é alterado nesta etapa.

## Independência do Edge

Para o gitlink do Edge, a guarda verifica somente identidade, disponibilidade
e ancestralidade do commit. Ela não exige checkout de trabalho, build,
execução ou homologação de hardware Edge para certificar o produto central.

## Rollback legítimo — proposta futura, sem bypass atual

Nesta etapa não há exceção por texto do PR, label, variável do contribuinte
ou parâmetro de CLI. Um rollback legítimo futuro deve exigir decisão
institucional própria, issue de publicação, aprovação de Guardião, PR
dedicado e evidência exata de repositório, referência anterior e candidata.
Somente uma política revisada e implementada separadamente poderá emitir
`APPROVED_ROLLBACK`, preferencialmente com autorização exata, temporária e
audível. Até lá, toda regressão bloqueia.

## Limitações

- Falha de rede ou histórico incompleto resulta em `UNRESOLVED`.
- Adicionar ou remover submódulo exige decisão explícita e, nesta etapa,
  também bloqueia como `UNRESOLVED`.
- A guarda não avalia compatibilidade funcional entre componentes; ela
  protege a direção e a proveniência da composição.
- Este PR não faz merge, promoção, alteração de Rulesets, deploy ou acesso
  à VPS.
