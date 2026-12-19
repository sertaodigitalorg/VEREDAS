# Matriz de Implantacao Tecnica e Smoke Test do VEREDAS

## Objetivo

Padronizar a implantacao tecnica do VEREDAS e o smoke test inicial de infraestrutura em formato de planilha Markdown. A plataforma central (Hub, Core e PWA) deve ser implantavel e validavel sem o Edge; a plataforma embarcada (VEREDAS-Edge) possui instalacao, homologacao e distribuicao proprias. Os itens que sobem Core e Edge juntos valem apenas para desenvolvimento ou validacao integrada opcional. Veja a [VEREDAS-HUB-ADR-0003](arquitetura/adr-0003-separacao-operacional-veredas-edge.md) e o [registro TDG-04](tdg-04-registro-separacao-edge.md).

## Como usar

1. Execute os itens na ordem das tabelas.
2. Preencha `Evidencia` com comando executado, print, URL, log, usuario criado ou observacao objetiva.
3. Preencha `Status` com `Pendente`, `Aprovado`, `Aprovado com ressalvas` ou `Falhou`.
4. Se um item falhar, registre a acao corretiva antes de seguir.

## Matriz de implantacao do zero

| ID | Area | Passo | Resultado esperado | Evidencia | Status |
| --- | --- | --- | --- | --- | --- |
| TEC-01 | Pre-requisito | Confirmar Windows com WSL funcional e Docker Desktop integrado ao WSL. | Ambiente base apto para subir a frente central e, quando aplicavel, a embarcada. |  | Pendente |
| TEC-02 | Pre-requisito | Confirmar Git instalado e `make` disponivel no WSL. | Ferramentas minimas de operacao disponiveis. |  | Pendente |
| TEC-03 | Portas | Validar disponibilidade das portas da frente a implantar: central (`8000` e PWAs) e, somente se houver Edge, `9080` e `4302`. | Nenhum conflito critico de porta na frente implantada. |  | Pendente |
| TEC-04 | Workspace | Clonar os repositorios da frente a implantar; usar `--recurse-submodules` apenas para desenvolvimento ou validacao integrada. | Repositorios necessarios disponiveis, sem exigir checkout do Edge para o produto central. |  | Pendente |
| TEC-05 | Estrutura | Confirmar existencia de `VEREDAS-Core` e `VEREDAS-PWA` para a frente central; `VEREDAS-Edge` apenas para a frente embarcada ou cenario integrado. | Estrutura minima da frente implantada presente. |  | Pendente |

## Matriz de subida das stacks

| ID | Area | Passo | Resultado esperado | Evidencia | Status |
| --- | --- | --- | --- | --- | --- |
| TEC-06 | Subida central | Subir Core e PWA pelos respectivos Makefiles, sem Edge; `make up-all` na raiz apenas para cenario integrado opcional. | Produto central iniciado sem erro fatal de compose e sem dependencia do Edge. |  | Pendente |
| TEC-07 | Status da frente implantada | Executar o status das stacks da frente implantada; `make status-all` apenas para cenario integrado opcional. | Containers da frente implantada listados com estado coerente; produto central validavel sem Edge. |  | Pendente |
| TEC-08 | Logs da frente implantada | Revisar os logs das stacks da frente implantada; `make logs-all` apenas para cenario integrado opcional. | Sem erro bloqueante imediato na frente implantada. |  | Pendente |
| TEC-09 | Core | Executar `make -C /mnt/c/VEREDAS/VEREDAS-Core status`. | Servicos principais do Core visiveis na stack `veredas-core`. |  | Pendente |
| TEC-10 | Edge (embarcado/integrado) | Executar `make -C /mnt/c/VEREDAS/VEREDAS-Edge status` somente quando o Edge fizer parte da implantacao. | Servicos principais do Edge visiveis na stack `veredas-edge`; item nao aplicavel a instalacao central. |  | Pendente |

## Smoke test de infraestrutura

| ID | Area | Passo | Resultado esperado | Evidencia | Status |
| --- | --- | --- | --- | --- | --- |
| TEC-11 | Core health | Abrir `http://localhost:8000/health`. | Core responde com health positivo. |  | Pendente |
| TEC-12 | Edge health (embarcado/integrado) | Abrir `http://localhost:9080/health` somente quando o Edge fizer parte da implantacao. | Local API do Edge responde com health positivo; item nao aplicavel a instalacao central. |  | Pendente |
| TEC-13 | Login Core | Abrir `http://localhost:8000/pt_BR/login`. | Tela de login do Core renderiza sem erro de frontend ou backend. |  | Pendente |
| TEC-14 | Portais centrais e edge-admin | Abrir as PWAs centrais nas portas configuradas (`4402` e `4403` no ambiente local) e, somente na frente embarcada ou integrada, o edge-admin em `http://localhost:4302`. | PWAs centrais carregam sem Edge; edge-admin carrega sem indisponibilidade imediata quando aplicavel. |  | Pendente |
| TEC-15 | Core stack | Confirmar disponibilidade basica de `core-web`, `db`, `redis`, `mqtt` e demais servicos necessarios. | Servicos centrais do Core ativos ou saudaveis. |  | Pendente |
| TEC-16 | Edge stack (embarcado/integrado) | Confirmar disponibilidade basica de `local-api`, edge-admin e MQTT local. | Servicos do Edge ativos ou acessiveis; item nao aplicavel a instalacao central. |  | Pendente |

## Smoke test tecnico do Core

| ID | Area | Passo | Resultado esperado | Evidencia | Status |
| --- | --- | --- | --- | --- | --- |
| TEC-17 | Usuario demo | Validar login com `jane_admin / kitten`. | Acesso administrativo inicial confirmado. |  | Pendente |
| TEC-18 | Fixtures | Se necessario, executar `make -C /mnt/c/VEREDAS/VEREDAS-Core fixtures-load`. | Dados demo disponiveis para bootstrap funcional. |  | Pendente |
| TEC-19 | Schema | Se necessario, executar `make -C /mnt/c/VEREDAS/VEREDAS-Core schema-update`. | Banco do Core alinhado ao schema atual. |  | Pendente |
| TEC-20 | Cache | Se necessario, executar `make -C /mnt/c/VEREDAS/VEREDAS-Core cache-clear`. | Cache Symfony renovado sem erro. |  | Pendente |
| TEC-21 | Hubs | Abrir `/pt_BR/admin/education`, `/pt_BR/admin/health` e `/pt_BR/admin/base-operacional`. | Hubs administrativos carregam sem erro 403, 404 ou 500. |  | Pendente |

## Gestao tecnica de usuarios

| ID | Area | Passo | Resultado esperado | Evidencia | Status |
| --- | --- | --- | --- | --- | --- |
| TEC-22 | Usuario admin | Criar usuario administrativo definitivo com `app:add-user ... --admin`. | Novo usuario admin criado com sucesso. |  | Pendente |
| TEC-23 | Usuario comum | Criar usuario comum sem `--admin`. | Novo usuario de operacao criado com sucesso. |  | Pendente |
| TEC-24 | Handoff login | Validar login com um usuario definitivo. | Ambiente pronto para entrega ao operador funcional. |  | Pendente |

## Recuperacao inicial em caso de falha

| ID | Area | Passo | Resultado esperado | Evidencia | Status |
| --- | --- | --- | --- | --- | --- |
| TEC-25 | Core indisponivel | Executar `make -C /mnt/c/VEREDAS/VEREDAS-Core logs` e `make -C /mnt/c/VEREDAS/VEREDAS-Core up-core-web`. | Core recuperado ou falha isolada com log documentado. |  | Pendente |
| TEC-26 | Edge indisponivel | Confirmar que o produto central segue operante sem Edge; se a frente embarcada estiver implantada, executar `make -C /mnt/c/VEREDAS/VEREDAS-Edge logs` e subir o servico afetado. | Central preservado; Edge recuperado ou falha isolada com log documentado. |  | Pendente |
| TEC-27 | Revalidacao | Repetir os checks de `health` e abertura das URLs principais da frente implantada; na frente central, confirmar operacao sem Edge. | Ambiente volta ao estado minimo aceitavel de implantacao. |  | Pendente |

## Encerramento e entrega

| ID | Area | Passo | Resultado esperado | Evidencia | Status |
| --- | --- | --- | --- | --- | --- |
| TEC-28 | Consolidacao | Revisar todos os itens e preencher status final. | Nenhuma etapa tecnica fica sem registro. |  | Pendente |
| TEC-29 | Evidencias | Consolidar logs, prints, comandos e observacoes de falhas ou ressalvas. | Historico tecnico de implantacao preservado. |  | Pendente |
| TEC-30 | Handoff funcional | Encaminhar o operador para `manual-operador-funcional.md` e `matriz-teste-funcional.md`. | Implantacao tecnica encerrada com transicao clara para QA funcional. |  | Pendente |

## Referencias de apoio

1. Manual de suporte tecnico: [manual-suporte-tecnico.md](manual-suporte-tecnico.md)
2. Manual do operador funcional: [manual-operador-funcional.md](manual-operador-funcional.md)
3. Matriz funcional: [matriz-teste-funcional.md](matriz-teste-funcional.md)
4. Operacao do workspace: [operacao.md](operacao.md)
5. README principal: [../README.md](../README.md)