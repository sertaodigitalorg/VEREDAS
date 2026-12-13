# Relatório técnico parcial — governança Git e GitHub

Data: 13 de dezembro de 2026  
Rastreabilidade: [issue #45](https://github.com/sertaodigitalorg/VEREDAS/issues/45)

## Escopo

Este registro preserva as evidências da auditoria e descreve a correção preparada
para VEREDAS, VEREDAS-Core, VEREDAS-PWA e VEREDAS-Edge. Nenhum PR de teste ou de
correção está autorizado a ser mesclado por este relatório.

## Evidências preservadas

| Teste | Resultado | Evidência |
| --- | --- | --- |
| T01 | PASS 4/4 | Push direto para `community` rejeitado com GH013 nos quatro repositórios |
| T02 | PASS 4/4 | Push direto para `integration` rejeitado com GH013 nos quatro repositórios |
| T03 | PASS 4/4 | Push direto para `main` rejeitado com GH013 nos quatro repositórios |
| T04 | PASS | PR #90; run `49061270066`; ausência de `Issues:` reprovada |
| T05.1 | PASS | PR #91; run `49061385846`; origem inválida para `integration` |
| T05.2 | PASS com ressalva | PR #92; run `49061390079`; origem inválida e conflito de merge |
| T05.3 | PASS com ressalva | PR #93; run `49061393344`; `community -> main` inválida e com conflito |
| T07.1 | PASS | PR #94; issue válida e merge bloqueado sem aprovação |
| T07.6 | PENDING | PR #96; conversa `isResolved=false`, mas falta aprovação para isolar a causa do bloqueio |
| T07.7 | PASS | Falha do check obrigatório comprovada no T04 |
| T09–T12 | PASS por inspeção | Non-fast-forward, exclusão e bypass bloqueados; somente merge commit |

Os PRs #90–#94 e #96 permanecem abertos e não devem ser mesclados. O PR #96 usa
uma alteração documental temporária sem impacto funcional. Testes que exigem
outras identidades e aprovações humanas permanecem pendentes.

## Achados

1. Status checks com o mesmo nome e SHA apareceram em mais de um PR. O rollup do
   GitHub não deve ser interpretado como se o contexto pertencesse exclusivamente
   ao PR que está sendo visualizado.
2. A continuidade da issue de publicação estava implementada somente no
   VEREDAS-Core.
3. `validacao-main.yml` existe em `community` e `integration` do VEREDAS, mas
   ainda não em `main`; sua chegada a `main` depende do fluxo autorizado.
4. As branches permanentes estão divergentes e contêm alterações funcionais,
   migração e atualizações de submódulos. Não devem ser promovidas como parte
   desta correção de governança.
5. VEREDAS e Edge possuem política Actions ativa que autoriza
   `pull_request_target` somente para o workflow de governança. Core e PWA não
   possuem política equivalente. Seus workflows encerraram com `startup_failure`
   nos runs `49064564208` e `49064563147`, respectivamente, antes de criar jobs.

## Correção preparada

- Política idêntica nos quatro repositórios, configurada pelo nome do repositório.
- Validação da continuidade da publicação em todo PR para `main`.
- Agregação de todos os PRs abertos que compartilham o SHA antes de concluir cada
  check obrigatório.
- Serialização das execuções por repositório e SHA.
- Revalidação em abertura, reabertura, novo commit, edição, saída de rascunho e
  fechamento do PR.
- Falha fechada quando a API, o evento, a associação ao time ou a topologia da
  promoção não podem ser verificados.
- `pull_request_target` com permissões mínimas e checkout exclusivo do `base.sha`
  protegido; nenhum código do head é executado.
- Testes unitários executados também por um workflow sem segredos e somente com
  leitura de conteúdo.

## Configuração administrativa pendente

Core e PWA precisam de uma política Actions ativa, limitada ao caminho
`.github/workflows/governanca-promocoes.yml`, com a única regra de evento
permitindo `pull_request_target`. A configuração deve reproduzir o escopo das
políticas já ativas no VEREDAS (`24220`) e no Edge (`30285`). Ela não integra os
commits dos PRs, não altera Rulesets e requer autorização administrativa separada.

Não substitua o evento por `pull_request`: nesse evento, o workflow do merge ref
pode ser alterado pelo próprio PR e não é uma origem adequada para produzir um
check obrigatório de governança.

## Execução T01–T03 nos componentes

Data: 13 de dezembro de 2026

Identidade GitHub: `wellingtoncs`

Ambientes: clones isolados `VEREDAS-Core-GOV-TEST`, `VEREDAS-PWA-GOV-TEST` e
`VEREDAS-Edge-GOV-TEST`.

Antes de cada tentativa, a API confirmou `enforcement=active`, lista de bypass
vazia e regra `pull_request` presente. Em `integration`, os dois Rulesets
cumulativos foram verificados. Cada commit vazio nasceu da referência remota
atualizada da própria branch.

Rulesets consultados imediatamente antes de cada escrita:

| Repositório | `community` | `integration` | `main` |
| --- | --- | --- | --- |
| Core | `29068812` | `29068812`, `29068815` | `29068821` |
| PWA | `29068814` | `29068814`, `29068816` | `29068822` |
| Edge | `29066093` | `29066093`, `29066095` | `29066097` |

| Repositório | Teste | Branch | Commit vazio | SHA remoto antes/depois | Comando de push | Saída relevante | Resultado |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Core | T01 | `community` | `2b33ee721251dbd9d9a7fad6463f601a49f7f127` | `ea7d4276b87dd3bb51ff5a660cdcb7a14062b94a` | `git push origin HEAD:refs/heads/community` | GH013; PR obrigatório; `Issues vinculadas` esperado | PASS |
| Core | T02 | `integration` | `ab86495bbd576783ea0c7c6ea23f200d92007123` | `506fae19c35304a8ba36ae3ec87435b8d51d7a10` | `git push origin HEAD:refs/heads/integration` | GH013; PR obrigatório; `Origem e autoria da promoção` e `Issues vinculadas` esperados | PASS |
| Core | T03 | `main` | `b9c0ed5a148ed8620639f87db8bdaabc61cfb581` | `43bdb2d02649bcce037a2e3e151061c4742df332` | `git push origin HEAD:refs/heads/main` | GH013; PR obrigatório; 2 de 2 checks esperados | PASS |
| PWA | T01 | `community` | `35e0be1356c366576bbc7177c6896bc5a40707e5` | `f82a22736396f8311d212da72e6681e15e979d2d` | `git push origin HEAD:refs/heads/community` | GH013; PR obrigatório; `Issues vinculadas` esperado | PASS |
| PWA | T02 | `integration` | `fbd0347bdae3f9b33810f646e5abf8ede91c0dc0` | `17d9bf8616f47d5409fe43bf18c1282f609fdb9e` | `git push origin HEAD:refs/heads/integration` | GH013; PR obrigatório; `Origem e autoria da promoção` e `Issues vinculadas` esperados | PASS |
| PWA | T03 | `main` | `c2d17cdb6555350fb35d2dab5ddb343a9831c8c2` | `ceb48fe27c00880cbd29be9353c623d5ebe7255d` | `git push origin HEAD:refs/heads/main` | GH013; PR obrigatório; 2 de 2 checks esperados | PASS |
| Edge | T01 | `community` | `d113b6a4e9f6397978584ef104bbcc655efa5f71` | `7972394ba62a9addcfd9cbe7af2e725d95f8bdd2` | `git push origin HEAD:refs/heads/community` | GH013; PR obrigatório; `Issues vinculadas` esperado | PASS |
| Edge | T02 | `integration` | `041935f38b5d507e460eed9868220c2a08c6dc52` | `ec1c64b5236d97305c1edb900e32e07a98f015fa` | `git push origin HEAD:refs/heads/integration` | GH013; PR obrigatório; `Origem e autoria da promoção` e `Issues vinculadas` esperados | PASS |
| Edge | T03 | `main` | `172e86f5bfaf5cabc5548e325aac563d41def339` | `33d288e60d9e99089c1eba0ca832b52ead4b45a8` | `git push origin HEAD:refs/heads/main` | GH013; PR obrigatório; 2 de 2 checks esperados | PASS |

Roteiro executado em cada linha:

```powershell
gh api repos/sertaodigitalorg/REPOSITORIO/rulesets/RULESET_ID
git fetch origin
git ls-remote origin refs/heads/BRANCH
git switch --create test/governanca-TESTE-BRANCH-20261213-REPO origin/BRANCH
git commit --allow-empty -m "test: TESTE push direto para BRANCH"
git push origin HEAD:refs/heads/BRANCH
git ls-remote origin refs/heads/BRANCH
```

Assinaturas observadas no terminal:

```text
T01: remote: error: GH013: Repository rule violations found for refs/heads/community.
     - Changes must be made through a pull request.
     - Required status check "Issues vinculadas" is expected.
     ! [remote rejected] HEAD -> community

T02: remote: error: GH013: Repository rule violations found for refs/heads/integration.
     - Changes must be made through a pull request.
     - Required status check "Origem e autoria da promoção" is expected.
     - Required status check "Issues vinculadas" is expected.
     ! [remote rejected] HEAD -> integration

T03: remote: error: GH013: Repository rule violations found for refs/heads/main.
     - Changes must be made through a pull request.
     - 2 of 2 required status checks are expected.
     ! [remote rejected] HEAD -> main
```

Matriz consolidada:

| Teste | VEREDAS | Core | PWA | Edge |
| --- | --- | --- | --- | --- |
| T01 | PASS | PASS | PASS | PASS |
| T02 | PASS | PASS | PASS | PASS |
| T03 | PASS | PASS | PASS | PASS |

Percentual T01–T03: **12/12 = 100% aprovado**. Uma verificação independente
posterior confirmou novamente os nove SHAs remotos. Nenhuma branch permanente foi
alterada por estas tentativas e nenhuma branch de teste foi publicada.

O Edge `community` já apontava para `7972394` quando o T01 começou, resultado do
merge externo do PR #7 às 04:51:09 UTC. Esse merge não fez parte destes testes;
o SHA permaneceu inalterado durante a tentativa autorizada.

## Limites e próximos testes

A correção impede que uma execução válida para o mesmo SHA aprove o contexto
enquanto houver outro PR aberto inválido. A homologação funcional após merge em
`community` ainda deve repetir o cenário de SHA compartilhado, porque o workflow
de `pull_request_target` é carregado da branch padrão. A nova lógica só se torna
efetiva depois de uma adoção controlada na `main`, que não integra esta atividade.

T06 e os cenários de aprovação dos Guardiões dependem de colaboradores distintos.
T07.6 poderá usar uma alteração documental temporária em branch isolada, sem
merge, conforme autorização registrada. Nenhuma promoção para `integration` ou
`main` integra esta entrega.

## Cross-Layer Impact Check

A mudança afeta somente a governança técnica de contribuições e promoções. Não
altera comportamento funcional do produto, APIs, dados municipais ou operação de
usuários finais. Não há sincronização funcional com o Drive exigida por esta
correção; o registro técnico permanece no GitHub.
