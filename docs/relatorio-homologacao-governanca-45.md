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
| T01–T03 | PASS no VEREDAS | Pushes diretos rejeitados pelos Rulesets; registros anteriores da issue |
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
