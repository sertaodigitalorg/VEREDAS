# Propostas de ADR por componente — gate MVP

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
