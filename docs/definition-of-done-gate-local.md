# Definition of Done (DoD) e gate local de homologação — VEREDAS

**Política aprovada em 11/12/2026.** Registro central: [VEREDAS#83](https://github.com/sertaodigitalorg/VEREDAS/issues/83). Complementa [#45](https://github.com/sertaodigitalorg/VEREDAS/issues/45), sem substituir SDKA, decisões técnicas, regras de revisão ou aprovações de implantação. Aplica-se a **novas issues** e entregas **ainda em desenvolvimento** do Workspace, Core, PWA e Edge, inclusive trabalho de agentes. Entregas concluídas não são reabertas automaticamente.

## 1. Preparar e rastrear o trabalho
1. Pesquisar duplicidades e abrir/reutilizar **issue central** com contexto, comportamento atual/esperado, escopo, dependências e critérios verificáveis. Sanitizar anexos e evidências.
2. Registrar na issue uma branch proposta no formato `<tipo>/issue-<numero>-<descricao>`: `feature`, `fix`, `refactor`, `docs`, `test`, `chore`; minúsculas, sem acentos, hífens. Completar o número após a criação da issue, se necessário.
3. Desenvolver em branch de trabalho baseada em `community`; PR direcionado a `community`, com número e **título da issue central** no título (`#83 - [Workspace] Governança de entregas — institucionalizar Definition of Done e gate local de homologação` é um exemplo), linha `Issues: #83` e `Refs #83` no Workspace. Componentes separados usam o formato de referência aceito pelo check do respectivo repositório. Para múltiplas issues, identificar a principal e referenciar as demais. Não usar `Closes/Fixes` antes do aceite devido.

### 1.1. Backlog único e acompanhamento

O registro operacional canônico é [VEREDAS — Issues](https://github.com/sertaodigitalorg/VEREDAS/issues), inclusive para demandas de Core, PWA e Edge. Aplique a label do componente (ou múltiplas, se necessário) e classifique no campo Status do GitHub: `Todo` para trabalho autorizado a entrar na fila de execução; `Backlog` quando ainda aguarda decisão/plano. A descrição não substitui o status real do painel.

Cada implementação continua no repositório do componente. Em PRs satélites para `community`, use a referência qualificada aceita pelo check, por exemplo `Issues: sertaodigitalorg/VEREDAS#160`; mantenha a referência descritiva conforme instruções daquele repositório. No Workspace, use `Issues: #160`. Não criar issues duplicadas para a mesma tarefa. Issues satélites antigas devem ser inventariadas, vinculadas à issue central e transferidas somente com autorização, sem encerrar automaticamente entregas pendentes. Não publicar detalhes de vulnerabilidades nem dados sensíveis.

Para as entregas de software do produto central Core/PWA, além dos testes da branch de trabalho que antecedem a revisão, confirmar **GATE-01** na versão consolidada de `community` em ambiente local e **GATE-02** na versão efetivamente implantada de `integration` no servidor institucional. Registrar SHA, gitlinks/digest quando aplicável, ambiente, comandos, resultado e evidência sanitizada. Ambos PASS antes de fechar a issue; falta de execução/evidência bloqueia o aceite. A issue `Publicação:` segue #45 e a promoção para `main` permanece sujeita à autorização/revisão. Para Edge, use o gate de homologação próprio da plataforma embarcada — sem tornar Edge dependência da publicação central. Para documentação pura, aplicar o N/A justificado e a validação documental já previstos nesta política.

## 2. Gate local — conclusão antes de solicitar homologação
Preencher o checklist no PR com **comandos**, ambiente (incluindo versões/dependências relevantes), resultado, SHA exato e **links para evidências sanitizadas**. Para alterações de software, executar **testes unitários e funcionais locais**; incluir regressão, integração, segurança, migrações/schema, build, acessibilidade, conectividade e hardware/dispositivos **conforme o impacto**. Cobrir cenários positivos e negativos e limites offline/sem rede quando aplicáveis.

- `passou` significa execução verificável na candidata exata; logs históricos ou de outro commit não comprovam o SHA atual.
- Teste falho, omitido, ignorado (`skip`) ou não executado **não conta como aprovação**. Impedimentos (memória, rede, dispositivo, credencial, dependência) devem ser anotados, replanejados e avaliados quanto ao bloqueio do gate; não converter ausência de execução em sucesso.
- Em mudança exclusivamente documental, justificar expressamente `N/A` para testes de software e executar validação documental: links, coerência, exemplos positivo/negativo, rastreabilidade e compatibilidade com fontes oficiais.
- Revisões obrigatórias e checks/CI permanecem independentes do gate local e não podem ser contornados. A homologação HTTPS pós-deploy é **etapa posterior**, não exigência impossível antes de publicar.

## 3. DoD documental e impacto cruzado
Revisar, atualizar ou justificar `N/A` **por classe**: documentação técnica; documentação funcional; manuais do usuário; instalação; operação; manutenção; ADRs/decisões; notas de versão; bases de conhecimento e instruções de agentes. Registrar caminhos, links, versões, owner e pendências. Aplicar Cross-Layer Impact Check entre Workspace, Core, PWA, Edge e interfaces. Drive/Acervo Institucional é MASTER funcional, GitHub é MASTER técnico, GPT_SOURCE/Source Pack são derivados segundo SDKA; **não inventar sincronização** quando faltar acesso. Registrar `PENDING_SYNC` com origem, destino e responsável, sem alegar conclusão.

## 4. Encaminhamento da candidata à publicação
Somente após critérios e gate local aprovados, criar ou **reutilizar** uma issue independente iniciada em `Publicação:`, conforme [#45](https://github.com/sertaodigitalorg/VEREDAS/issues/45). Incluir issues de trabalho, PRs, SHAs/gitlinks, versão, matriz de testes e evidências, revisões/checks, composição, plano de implantação, migração, backup/rollback e validação pós-deploy conforme impacto. **Reutilizar a mesma issue** na promoção `community → integration → main`; cada PR de promoção contém uma única linha `Publicação: #<numero>` aceita pelo check e título que identifica a issue. Gate local antes da publicação; smoke/aceite HTTPS **depois** do deploy autorizado.

Nenhum checklist autoriza automaticamente merge, deploy, alteração de SDKA, migração ou acesso a dados reais. Preservar permissões, revisões, checks, proteção das branches e publicação municipal independente.

## 5. Checklist de evidências (PR/issue)
- [ ] Issue central, duplicidades, escopo, critérios, branch e PR rastreados.
- [ ] SHA/ambiente/comandos/resultado/logs sanitizados identificam a **candidata exata**.
- [ ] Unitários locais: **PASS** com evidência; ou `N/A` legítimo e justificado para mudança exclusivamente documental.
- [ ] Funcionais locais: **PASS** com evidência; ou `N/A` legítimo e justificado para mudança exclusivamente documental.
- [ ] Regressão, integração, segurança, builds, migrações, offline e hardware avaliados individualmente: evidência ou `N/A` justificado.
- [ ] Cenários positivo **e negativo** executados e registrados; para documentação, links/exemplos/conformidade verificados.
- [ ] Documentação técnica/funcional, manuais, ADRs, release notes e conhecimento atualizados, com links/versões, ou `N/A` por item.
- [ ] Impactos entre componentes e `PENDING_SYNC` explícitos, sem alegar sincronização não comprovada.
- [ ] Revisões/checks exigidos conferidos, **sem tratar pendente/falha/skip como PASS**.
- [ ] Issue `Publicação:` vinculada quando candidata estiver pronta, com plano de implantação/rollback e smoke HTTPS posterior.

## 6. Exemplos de aplicação
**Positivo — mudança de software:** PR aponta a issue central, branch correta, commit `abc...` registrado; testes unitários e funcionais locais executados no mesmo SHA, regressão com/sem rede conforme impacto, logs sanitizados, documentação atualizada e CI/revisão aprovados. Candidata fica **elegível para encaminhamento**, mas não publicada automaticamente.

**Negativo — software:** unitários passam, mas teste funcional foi ignorado ou falhou por falta de rede; apontar `BLOQUEADO` (não `PASS`) e não criar aprovação artificial. Evidência histórica de outro SHA não substitui nova validação.

**Documentação pura:** diffs sem mudança de comportamento/runtime; testes de software `N/A` com justificativa; links, exemplos e referências revisados. Não afirmar que a sincronização no Acervo/GPT_SOURCE foi concluída sem acesso e confirmação.

**Exemplo de fronteira temporal:** verificação de HTTPS e instalação após publicação pertence ao aceite HML; não impedir a abertura do PR por exigir antecipadamente um deploy ainda não autorizado.

## 7. Adoção e manutenção
Aplicar na revisão das issues abertas em desenvolvimento, sem fechar ou reabrir automaticamente. Comunicar a política aos colaboradores e agentes por AGENTS.md, instruções e templates; registrar evidências e links em #83. Antes de alterar checks/automação, inspecionar compatibilidade com governança existente, validar casos positivos/negativos e obter autorização apropriada. Não criar novo check concorrente nem alterar a SDKA unilateralmente.

O registro técnico desta política é `docs/definition-of-done-gate-local.md` na branch oficial
`community`. Referências externas devem apontar para a issue #83 enquanto a publicação não estiver
consolidada, evitando URL ligada a branch de trabalho.
