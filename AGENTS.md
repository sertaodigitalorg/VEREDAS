# AGENTS.md — VEREDAS

## Bootstrap SDKA

1. Leia README e instruções locais aplicáveis; consulte https://github.com/sertaodigitalorg/SD-Knowledge (AGENTS.md, skills/sertaodigital-core/SKILL.md, workflow de roteamento, knowledge.yaml, products.yaml, repositories.yaml e docs/SOURCE_OF_TRUTH.md).
2. Resolva a Skill veredas pelo índice. Enquanto inactive ou ausente, use contexto institucional e registre lacuna; não trate a Skill como autoridade ativa. Após ativação revisada, carregue skills/veredas/SKILL.md.
3. Drive é MASTER funcional; GitHub é MASTER técnico; GPT_SOURCE é derivado. Falha de acesso não prova inexistência. Aplique READ/WRITE/ACCESS.
4. Consulte https://github.com/sertaodigitalorg/VEREDAS/issues/2 e docs/TECHNICAL_DECISION_GOVERNANCE.md na SDKA antes de decisões técnicas.

## Escopo local

Antes de consultar ou atualizar a memória de desenvolvimento, leia [MEMORY.md](MEMORY.md). Mantenha o conteúdo de `.memory/` exclusivamente local.

Workspace: preserve submódulos; leia .github/copilot-instructions.md e Skills veredas-stack-ops e veredas-sync-diagnostics quando pertinentes. Use Makefile raiz para operações integradas; não altere ponteiros de submódulos sem revisão.

## Fluxo de trabalho

- Baseline funcional: MVP municipal independente, Saúde e Educação, órgãos e instalações compartilhadas, frota, motoristas, escalas, identificação QR/NFC/RFID e sessões com evidências. Consulte o MASTER autorizado; não confunda requisitos com implementação.
- Inspecione código e testes atuais; trabalhe em branch e abra PR. Não faça merge, deploy ou migração destrutiva sem autorização. Use Makefile e comandos documentados; relate testes realmente executados e lacunas.
- Não exponha credenciais, fotos, GPS ou dados pessoais reais; use fixtures sintéticas. Identificadores físicos não são autenticação.
- Execute Cross-Layer Impact Check; sincronize fontes autorizadas ou registre Prompt Handoff/PENDING_SYNC. Preserve contratos e documente mudanças.

## Definition of Done e gate local (#83)

Antes de considerar uma entrega pronta para homologação, aplique a [política versionada](docs/definition-of-done-gate-local.md) e [CONTRIBUTING.md](CONTRIBUTING.md): testes unitários e funcionais locais de software, cenários positivos/negativos, evidências no SHA exato, documentação por impacto e justificativas explícitas de N/A. Falha, skip ou não execução não é PASS. Para documentação pura, valide referências e justifique testes de software não aplicáveis. Confira revisão/CI e encaminhe à issue de publicação somente após o gate; não antecipe smoke HTTPS nem autorize merge/deploy. Registre PENDING_SYNC para Acervo, GPT_SOURCE e Source Pack enquanto a sincronização não estiver confirmada.
