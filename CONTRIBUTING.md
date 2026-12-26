# Como contribuir com o VEREDAS

Leia [AGENTS.md](AGENTS.md), [.github/copilot-instructions.md](.github/copilot-instructions.md) e a
[Definition of Done e o gate local](docs/definition-of-done-gate-local.md) antes de iniciar.

## Fluxo de trabalho

1. Verifique se já existe issue e PR para evitar duplicidade.
2. Registre a issue central com contexto, comportamento atual e esperado, escopo, dependências e
   critérios verificáveis.
3. Proponha uma branch `<tipo>/issue-<numero>-<descricao>` a partir de `community`. Os tipos são
   `feature`, `fix`, `refactor`, `docs`, `test` e `chore`.
4. Use uma branch de trabalho e abra PR para `community`. O título identifica o número e o título
   real da issue, por exemplo `#83 - [Workspace] ...`.
5. Mantenha no corpo do PR uma única linha `Issues: #<numero>` no Workspace ou uma referência de
   componente nos demais repositórios conforme seu check. Adicione `Refs #<numero>` ou a referência
   qualificada correspondente sem `Closes`/`Fixes` antes do aceite.
6. Preencha o template com SHA, ambiente, comandos, resultados e evidências sanitizadas.

## Definition of Done

Alterações de software exigem testes unitários e funcionais locais. Avalie separadamente regressão,
integração, segurança, migrações, build, offline, acessibilidade e hardware conforme o impacto.
Falha, skip, teste omitido e evidência de outro SHA não configuram aprovação.

Uma entrega exclusivamente documental pode marcar testes de software como não aplicáveis, desde
que justifique e valide links, consistência, exemplos positivos e negativos e compatibilidade com os
checks do GitHub. Atualize documentação técnica e funcional, manuais, ADRs, release notes e bases de
conhecimento conforme impacto, justificando cada não aplicabilidade.

Execute o gate documental local:

```bash
make validate-governance
```

## Publicação e fontes

O gate local precede, mas não substitui, revisão, CI, proteção de branches ou aprovação. Depois da
aprovação, crie ou reutilize uma issue `Publicação:` conforme
[#45](https://github.com/sertaodigitalorg/VEREDAS/issues/45). Reutilize a mesma issue nas promoções
`community → integration → main`. Smoke HTTPS e aceite pós-deploy são posteriores à autorização de
publicação e não integram o gate prévio.

Google Drive/Acervo Institucional é MASTER funcional. GitHub é MASTER técnico. GPT_SOURCE e Source Pack
são derivados conforme a SDKA. Não afirme sincronização sem confirmação de acesso e versão; registre
`PENDING_SYNC` com origem, destino e responsável.

Nenhum checklist autoriza merge, deploy, migração destrutiva ou exposição de dados reais.
