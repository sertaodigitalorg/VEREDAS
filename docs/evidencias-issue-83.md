# Evidências da institucionalização da DoD — #83

## Escopo validado

- Governance central em `docs/definition-of-done-gate-local.md`.
- Cobertura de Workspace, Core, PWA e Edge por PRs #99, #34, #16 e #10.
- `AGENTS.md`, `CONTRIBUTING.md`, instruções Copilot, template de issue e template de PR alinhados.
- A automação de rastreabilidade existente não foi relaxada nem substituída.

## Validação local do Workspace

Em 14/12/2026, no checkout isolado da candidata:

```bash
make validate-governance
```

Resultado: `Governança documental válida: 6 arquivos e casos positivo/negativo conferidos.`

O validador confirmou os arquivos obrigatórios, bloqueou referência ligada à branch de trabalho,
validou os requisitos do DoD e reproduziu o formato aceito pelo check de `Issues:` e `Publicação:`.
Também tentou casos negativos de referência qualificada, duplicada, ausente ou inválida; todos
foram rejeitados.

```bash
python3 -c "...yaml.safe_load..."
```

Resultado: os dois arquivos YAML de `.github/ISSUE_TEMPLATE` foram analisados sem erro.

```bash
git diff --check
```

Resultado: sem erros de whitespace.

## Compatibilidade de workflows

O job `Issues vinculadas` do Workspace exige uma única linha `Issues: #12, #34` para PRs destinados
a `community`. O template e a política foram corrigidos para esse formato. A validação local usa
o mesmo padrão. Para `integration` e `main`, o valor permitido continua sendo uma única linha
`Publicação: #56`, vinculada a uma issue de publicação existente.

Não houve alteração de workflows de promoção, homologação ou publicação. O gate local permanece
separado do aceite HTTPS pós-deploy.

## Testes de software

Não aplicável à candidata documental: nenhum código de produto, contrato ou comportamento de
runtime foi alterado. Não se declara execução de suítes como aprovação. A validação documental
local acima substitui apenas a verificação aplicável ao tipo de mudança.

## Sincronização de fontes

**PENDING_SYNC — Acervo Institucional, GPT_SOURCE e Source Pack.**

- Fonte de referência consultada: SD-Knowledge `docs/SOURCE_OF_TRUTH.md`.
- Autoridade: Drive/Acervo Institucional para política funcional/institucional; GitHub para a
  política técnica; GPT_SOURCE e Source Pack são derivados.
- Estado: não houve acesso de escrita confirmado ao Acervo/Drive nesta execução e não foi
  localizado Source Pack ou GPT_SOURCE autorizado para atualização.
- Próxima ação após aprovação: sincronizar a política com a versão/owner do MASTER, registrar os
  links definitivos e a revisão, e propagar somente o resumo aprovado aos derivados.

## Riscos e limitações

Reviews e checks dos PRs são evidenciais e não foram tratados como aprovação automática. Não
houve merge, deploy, alteração de SDKA, migração, acesso a dados reais ou sincronização inventada.
