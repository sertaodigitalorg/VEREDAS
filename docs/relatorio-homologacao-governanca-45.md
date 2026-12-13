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

## Technical Decision Gate 01 — políticas administrativas do Actions

Data: 13 de dezembro de 2026

Classificação: **PASS**.

A autenticação `wellingtoncs` foi confirmada pelo GitHub CLI com permissão
`ADMIN` nos quatro repositórios. A API oficial de Actions Policies, versão
`2026-03-10`, foi usada para leitura, criação e validação. Nenhum endpoint não
documentado foi utilizado.

### Estado anterior

| Repositório | Política Actions aplicável | Enforcement | Workflow | Evento permitido |
| --- | --- | --- | --- | --- |
| VEREDAS | `24220` | `active` | `.github/workflows/governanca-promocoes.yml` | `pull_request_target` |
| Core | ausente | padrão público bloqueando `pull_request_target` | — | — |
| PWA | ausente | padrão público bloqueando `pull_request_target` | — | — |
| Edge | `30285` | `active` | `.github/workflows/governanca-promocoes.yml` | `pull_request_target` |

As políticas `24220` e `30285` eram materialmente equivalentes: fonte de
repositório, enforcement ativo, um único caminho incluído, nenhum caminho
excluído e uma única regra `restrict_action_events` contendo somente
`pull_request_target`. Não havia divergência impeditiva entre as referências.

Os workflows na `main` usam `permissions: {}` no nível global, não fazem checkout
do código do PR e concedem somente leituras específicas nos jobs que precisam
consultar metadados. Os blobs auditados foram VEREDAS `313b3e4`, Core `5f6a05d`,
PWA `5b8dc7f` e Edge `25b5ae7`.

### Alterações realizadas

Foram criadas somente estas políticas de repositório:

| Repositório | ID | Nome | Enforcement | Workflow incluído | Regra |
| --- | --- | --- | --- | --- | --- |
| Core | `31079` | `VEREDAS - Governanca de promocoes` | `active` | `.github/workflows/governanca-promocoes.yml` | somente `pull_request_target` |
| PWA | `31080` | `VEREDAS - Governanca de promocoes` | `active` | `.github/workflows/governanca-promocoes.yml` | somente `pull_request_target` |

A primeira resposta da API revelou transliteração do nome pelo terminal Windows.
Os dois rótulos foram normalizados para ASCII pelo endpoint oficial de update;
os IDs, o escopo, a regra e o enforcement permaneceram os mesmos. A operação foi
idempotente: antes de cada criação, `total_count` precisava ser zero; uma política
existente interromperia a criação.

### Estado posterior e controle de não impacto

Os quatro repositórios possuem agora exatamente uma política aplicável à
governança, todas equivalentes nos campos funcionais: `source_type=Repository`,
`enforcement=active`, caminho único e evento único `pull_request_target`.

As seguintes configurações permaneceram iguais antes e depois nos quatro
repositórios:

| Configuração | Valor preservado |
| --- | --- |
| Actions habilitado | `true` |
| Ações permitidas | `all` |
| Pin obrigatório por SHA | `false` |
| Permissão padrão do token | `write` |
| Actions pode aprovar PR | `true` |
| Aprovação de contribuição externa | `first_time_contributors` |

Essa igualdade é evidência de não alteração, não recomendação para ampliar ou
manter configurações fora do escopo deste gate. Rulesets, bypasses, branches,
workflows, PRs, aprovações, merges e deploys não foram alterados.

Comandos administrativos executados, sem credenciais:

```powershell
gh auth status
gh repo view sertaodigitalorg/REPOSITORIO --json viewerPermission
gh api -H "X-GitHub-Api-Version: 2026-03-10" \
  repos/sertaodigitalorg/REPOSITORIO/actions/policies
gh api -X POST -H "X-GitHub-Api-Version: 2026-03-10" \
  repos/sertaodigitalorg/REPOSITORIO/actions/policies --input -
gh api -X PUT -H "X-GitHub-Api-Version: 2026-03-10" \
  repos/sertaodigitalorg/REPOSITORIO/actions/policies/POLICY_ID --input -
gh api -H "X-GitHub-Api-Version: 2026-03-10" \
  repos/sertaodigitalorg/REPOSITORIO/actions/permissions
```

Os workflows elegíveis para revalidação posterior são `Governança de promoções`
no Core PR #24 e no PWA PR #12. Seus últimos runs anteriores à regularização
(`49064821189` e `49064821767`) terminaram em `startup_failure`. Nenhum rerun,
edição de PR ou T04 foi iniciado neste gate.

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
