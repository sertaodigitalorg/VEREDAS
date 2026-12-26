# Propostas de ADR por componente — gate MVP

> **Atualização de 25/12/2026 — CD-06.03:** o perfil operacional mínimo e a publicação coordenada foram implementados nos ADRs [0004](adr-0004-publicador-transacional-contrato-v3.md) (histórico) e [0005](adr-0005-publicador-transacional-contrato-v4-gestor.md) (contrato v4). O Edge permanece independente e opcional. A publicação real comprovada está registrada na [atualização das evidências do gate](../technical-decision-gate-validacao-2026-12-13.md#atualização-de-25122026--cd-0603). Os textos abaixo preservam as propostas de dezembro e não devem ser interpretados como descrição corrente do runtime, nem como aprovação das propostas de RBAC, hierarquia, sessões ou sincronização offline. O próximo aceite é funcional (CD-07), com dados sintéticos. Cópia externa, retenção e expurgo seguem adiados; GOV-04 permanece PARTIAL e a sincronização institucional PENDING_SYNC.

**Estado:** rascunhos para revisão, sem decisão aprovada ou autorização de implementação. Os ADRs definitivos devem ser revisados nos repositórios responsáveis. Referências: [gate #2](https://github.com/sertaodigitalorg/VEREDAS/issues/2), [revisão #6](https://github.com/sertaodigitalorg/VEREDAS/issues/6) e [validação local](../technical-decision-gate-validacao-2026-12-13.md). Não substituem o [ADR de monitoramento e checklists](adr-0002-monitoramento-e-checklists.md).

## Workspace — perfil mínimo, HTTPS e recuperação

- **Problema:** executar Core e PWA sem exigir Edge ou IA, com evidências privadas recuperáveis.
- **Proposta:** Core, PostgreSQL, proxy HTTPS e PWA compõem a instalação mínima; imagens e configuração são versionadas por release, segredos ficam fora do Git e o banco não é público. Edge e Ollama são opcionais, sujeitos às funcionalidades efetivamente utilizadas.
- **Alternativas:** manter toda a stack de desenvolvimento obrigatória aumenta dependências; hospedar Core e PWA em origens diferentes exige política CORS e proteção adicionais. A topologia e a publicação do PWA precisam de validação específica.
- **Consequências e aceite:** validar certificado, proxy e origens, login e fluxos em celular; coordenar backup de banco e evidências, testar restauração isolada e cópia externa; definir retenção, RPO e RTO com o responsável. A simulação sintética não comprova recuperação de produção.
- **Backlog:** [VEREDAS #2](https://github.com/sertaodigitalorg/VEREDAS/issues/2) e [#9](https://github.com/sertaodigitalorg/VEREDAS/issues/9).

## Core — sessão operacional e autorização organizacional

- **Problema:** sessão de autenticação não comprova exclusividade operacional nem autorização por órgão; há referências textuais de veículos a migrar.
- **Proposta:** decidir a representação da sessão e suas transições; avaliar transações e restrições no PostgreSQL para exclusividade. Cada acesso deve depender de concessão válida que cubra integralmente ação, órgão, módulo e recurso, sem combinar fragmentos de vínculos. Planejar migração reversível e revisada das referências e das contas existentes.
- **Alternativas:** checagem apenas na interface não protege a API; checagem de disponibilidade sem controle transacional está sujeita a corrida. A estratégia concreta de bloqueio, migração e preservação de acessos requer revisão.
- **Consequências e aceite:** testar concorrência real, repetição e conflito de payload, vigência/revogação, segregação e migração de dados sintéticos; proteger consultas, detalhes e evidências. Dependências: organizações #16, APIs #11 e gate #2/#6; sem presumir permissões de contas atuais.
- **Backlog:** [Core #26](https://github.com/sertaodigitalorg/VEREDAS-Core/issues/26), [VEREDAS #17](https://github.com/sertaodigitalorg/VEREDAS/issues/17) e [#24](https://github.com/sertaodigitalorg/VEREDAS/issues/24).

## Core — organizações e hierarquia

- **Problema:** [#16](https://github.com/sertaodigitalorg/VEREDAS/issues/16) precisa representar órgãos, autarquias e unidades na mesma instância municipal. No Core `ea7d4276`, não foi identificado modelo de organização ou de hierarquia; operador de transporte não substitui órgão. A estrutura administrativa é distinta das instalações físicas.
- **Proposta para revisão:** cada organização tem no máximo um superior direto, podendo não ter superior; essa cardinalidade foi escolhida pelo solicitante em 13/12/2026. Tipos organizacionais devem ser configuráveis. A relação deve impedir ciclos diretos e indiretos, inclusive em alterações concorrentes. Saúde e Educação podem coexistir sem que compartilhar uma instalação conceda acesso entre elas.
- **Alternativas e decisões pendentes:** múltiplos superiores aumentariam a complexidade da hierarquia e não foram escolhidos. Definir no ADR do Core a forma de persistência e a proteção transacional contra ciclos, detalhes restantes de inativação e alteração de superior, representação da raiz municipal e efeitos de mudanças nos vínculos históricos. Não inferir órgão ou permissões a partir de dados atuais.
- **Aceite:** com dados sintéticos, criar Saúde e Educação e suas unidades; validar tipos configuráveis, navegação dos vínculos, rejeição de autorreferência e ciclos indiretos, concorrência de alterações e preservação dos dados históricos conforme política aprovada. Testar também acesso administrativo autorizado e recusa aos demais perfis. Esses testes ainda não foram implementados.
- **Dependências:** concessões e escopos pertencem à [#17](https://github.com/sertaodigitalorg/VEREDAS/issues/17), instalações à [#18](https://github.com/sertaodigitalorg/VEREDAS/issues/18) e lotação de motoristas à [#20](https://github.com/sertaodigitalorg/VEREDAS/issues/20). A proposta não implementa autorização nem migra cadastros existentes. Revisão pelo gate #2/#6 e PR no Core continuam necessários.

### Detalhamento para revisão

- **Histórico e inativação:** o solicitante concordou em preservar as mudanças de superior com período e autor e em bloquear a inativação enquanto houver filhas ativas. O registro histórico não deve ser reescrito ao mudar a hierarquia atual. A política para mudanças retroativas, raízes e outros vínculos ainda precisa de definição.
- **Concorrência:** avaliar um ponto único de escrita que, em transação PostgreSQL, obtenha o mesmo bloqueio exclusivo para todas as alterações de hierarquia *antes* de reler e validar a cadeia de superiores; manter o bloqueio até a gravação da relação e do histórico. A implementação deve impedir caminhos alternativos de escrita que contornem essa regra. Apenas validar na interface ou verificar a cadeia antes do bloqueio não impede duas alterações concorrentes de formar ciclo.
- **Teste de corrida:** iniciar com A e B sem relação; executar em paralelo as tentativas de colocar A sob B e B sob A. No máximo uma pode ser confirmada; a outra deve retornar conflito e o banco deve permanecer acíclico. Testar também ciclos mais profundos, histórico de reparentamento, tentativa de inativação com filha ativa e integridade após falha de transação.
- **Estado:** essas regras são propostas para o ADR do Core, não uma aprovação técnica nem uma implementação. O desenho de bloqueio e a garantia contra escrita fora do caminho autorizado exigem revisão e testes PostgreSQL antes de integrar #17, #18 e #20.

## PWA — origem HTTPS e comportamento offline

- **Problema:** endereço `localhost` não representa a API acessível pelo celular; uma fila offline não equivale a uma operação aceita pelo Core.
- **Proposta:** avaliar configuração por instalação ou proxy na mesma origem HTTPS; tornar indisponibilidade e operações pendentes visíveis, preservando a decisão autoritativa do Core.
- **Alternativas:** origem fixa por build dificulta instalação; múltiplas origens exigem CORS revisado. A política concreta de fila, ordem e resolução de conflito permanece aberta.
- **Consequências e aceite:** testar origens ausentes/inválidas, autenticação, câmera e saída/retorno em aparelho físico HTTPS, além de perda de rede, repetição e conflitos com Core e Edge quando aplicável.
- **Backlog:** [PWA #14](https://github.com/sertaodigitalorg/VEREDAS-PWA/issues/14) e [VEREDAS #23](https://github.com/sertaodigitalorg/VEREDAS/issues/23).

## Edge — identidade e reconciliação

- **Problema:** dispositivo e eventos offline precisam de identidade verificável, autorização e reconciliação sem duplicação.
- **Proposta:** estudar credenciais individuais por instalação/dispositivo com provisionamento, rotação e revogação auditáveis; definir envelope, idempotência e resposta a conflitos com o Core. O Edge não é requisito da trilha mínima online.
- **Alternativas:** identificador informado pelo cliente não é credencial; segredos compartilhados dificultam revogação individual. A tecnologia de credencial e a política offline não estão decididas.
- **Consequências e aceite:** testar expiração/revogação, reenvio, payload divergente, conflitos de ordem e recuperação de conexão com dados sintéticos; validar contratos com Core e PWA antes de integrar.
- **Backlog:** [Edge #8](https://github.com/sertaodigitalorg/VEREDAS-Edge/issues/8), [VEREDAS #11](https://github.com/sertaodigitalorg/VEREDAS/issues/11) e [#24](https://github.com/sertaodigitalorg/VEREDAS/issues/24).

## Governança e impacto entre camadas

- [SD-Knowledge #41](https://github.com/sertaodigitalorg/SD-Knowledge/issues/41): revisar catálogo, adaptadores e roteamento; manter a Skill `veredas` inativa até revisão e aprovação próprias.
- Após revisão técnica, verificar impacto em documentação funcional, manuais e GPT_SOURCE. A sincronização derivada permanece [PENDING_SYNC na #6](https://github.com/sertaodigitalorg/VEREDAS/issues/6); não publicar dados pessoais ou segredos.
- Cada proposta exige PR e revisão humana; o gate e este documento não autorizam merge, deploy ou alteração em produção.

### Revisão técnica da persistência — 14/12/2026

- **Caminho de escrita.** Formular criação, troca de superior e inativação como comandos do Core com autorização no backend e autor obtido da identidade autenticada. Interface administrativa, API, importação e rotinas em lote devem usar os mesmos comandos. Na base de produção, reservar DDL ao papel de migração e impedir que o papel de execução altere diretamente as tabelas de hierarquia e vigências. Propor funções de escrita com privilégios restritos e autorização de execução explícita. Cada comando usa uma transação PostgreSQL em Read Committed, obtém o mesmo bloqueio exclusivo da hierarquia antes de qualquer leitura de validação e relê os vínculos em instrução posterior ao bloqueio. A transação grava a relação, o histórico e a auditoria ou reverte tudo.
- **Vigência.** Usar intervalos semiabertos de tempo com fuso, com início inclusivo e fim exclusivo. O fim da vigência anterior e o início da nova usam o mesmo instante do banco, obtido após o bloqueio. Exigir duração positiva para períodos fechados e restrição de exclusão no PostgreSQL por organização e intervalo para impedir qualquer sobreposição, inclusive entre períodos fechados. Garantir que a organização ativa tem um período em aberto e que a alteração para o mesmo superior não gera novo período. A implementação deve verificar a disponibilidade de btree_gist para combinar igualdade de organização e sobreposição temporal.
- **Organizações sem superior e inativação.** Representar superior ausente como nulo e registrar a vigência com essa condição, inclusive ao remover vínculo de superior. Uma organização ativa não pode ser vinculada a um superior inativo. Inativar encerra a vigência atual com auditoria e exige ausência de filhas ativas. Reativação e alterações retroativas ficam fora da primeira entrega. Uma correção entra como nova alteração auditada, preservando a sequência anterior.
- **Vínculos existentes.** Inventariar dados e dependências antes de migrar. Criar vigências iniciais apenas a partir de vínculos validados e a partir do instante de migração, com autoria da operação registrada. Não deduzir vínculos históricos a partir de nomes, campos textuais de operador ou papéis globais. Tratar registros ambíguos em prévia de migração e manter seus históricos operacionais. A alteração de superior não deve conceder automaticamente permissões nem transferir lotação, instalações ou sessões existentes.
- **Evidência reproduzida.** Core f9c77490, PostgreSQL 16 descartável e PHP 8.4.28. Comando: `php /app/vendor/bin/phpunit --no-configuration /audit/organizations/tests/OrganizationPrototypeTest.php`. Resultado: 6 testes e 40 asserções, incluindo mudanças opostas de superior, inativação concorrente com vínculo de filha e rollback. A fixture usa índice único para períodos abertos e não impede sobreposição entre períodos fechados nem escrita direta por outros caminhos.
- **Aceite da implementação.** Executar ambos os ordenamentos controlados das duas corridas e verificar os resultados após commit e rollback. Testar também que o papel da aplicação não escreve nas tabelas por fora dos comandos, que o banco recusa sobreposição de períodos fechados, que o mesmo instante fecha e abre os períodos adjacentes e que vínculos anteriores continuam consultáveis após reparentamento e inativação. Revisar a migração e os contratos com #17, #18 e #20.

A revisão recomenda o desenho acima para deliberação na [issue #6](https://github.com/sertaodigitalorg/VEREDAS/issues/6). O [protótipo](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/28) demonstra a estratégia de concorrência em ambiente descartável. A aprovação permanece sujeita a revisão independente. Acervo e GPT_SOURCE seguem PENDING_SYNC após aceitação do ADR.

[Isolamento de transações no PostgreSQL 16](https://www.postgresql.org/docs/16/transaction-iso.html#XACT-READ-COMMITTED) · [Restrições de intervalos no PostgreSQL 16](https://www.postgresql.org/docs/16/rangetypes.html#RANGETYPES-CONSTRAINT)
