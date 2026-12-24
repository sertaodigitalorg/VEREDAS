# Manual de Suporte Técnico do VEREDAS

> **MASTER:** GitHub / Técnico  
> **Documentação funcional relacionada:** Google Drive

## Objetivo

Orientar implantação, subida, validação técnica, criação de usuários, diagnóstico inicial e sustentação operacional do VEREDAS em ambiente local com WSL e Docker. A plataforma central (Hub, Core e PWA) deve poder ser instalada e executada sem o Edge; a plataforma embarcada (VEREDAS-Edge) possui build, instalação, homologação, versionamento e distribuição próprios. A subida conjunta das stacks é cenário de desenvolvimento ou validação integrada opcional. Veja a [VEREDAS-HUB-ADR-0003](arquitetura/adr-0003-separacao-operacional-veredas-edge.md) e o [registro TDG-04](tdg-04-registro-separacao-edge.md).

## Perfil indicado

- suporte técnico;
- implantador;
- responsável por infraestrutura local;
- analista de sustentação.

## O que este manual cobre

- instalação do zero;
- subida das stacks da plataforma central (Core e PWA), sem exigir o Edge, e da plataforma embarcada (Edge) quando aplicável;
- validação técnica do ambiente;
- recuperação inicial em caso de falha;
- criação e manutenção de usuários;
- handoff para operadores funcionais.

Para registrar a execução técnica de forma padronizada, use [matriz-implantacao-tecnica.md](matriz-implantacao-tecnica.md).

## Pré-requisitos técnicos

Antes da instalação, confirme:

1. Windows com WSL habilitado.
2. Docker Desktop com integração WSL ativa.
3. Git instalado.
4. `make` funcional no WSL.
5. Portas da frente a implantar livres. Na plataforma central, o Core usa `8000` e as PWAs operacionais usam `4402` e `4403`. Somente quando houver Edge, a API e o admin embarcados usam `9080` e `4302`.

## Instalação do zero

Para desenvolvimento ou validação integrada, clone o workspace completo:

```bash
git clone --recurse-submodules https://github.com/sertaodigitalorg/VEREDAS.git
cd VEREDAS
```

Para implantar somente o produto central, clone `VEREDAS-Core` e `VEREDAS-PWA` sem exigir checkout, build ou execução do Edge. Para a plataforma embarcada, clone `VEREDAS-Edge` e siga seu processo próprio de instalação e homologação por dispositivo e arquitetura.

Se necessário inicializar os submódulos depois, no cenário integrado:

```bash
git submodule update --init --recursive
```

## Subida padrão das stacks

Para o produto central, suba individualmente as stacks `VEREDAS-Core` e `VEREDAS-PWA` pelos respectivos Makefiles, sem o Edge. Para a plataforma embarcada, suba a stack `VEREDAS-Edge` pelo seu Makefile.

Somente para desenvolvimento ou validação integrada opcional, no WSL, a partir de `/mnt/c/VEREDAS`:

```bash
make up-all
```

Para revisar o estado atual:

```bash
make status-all
```

Para ver logs consolidados:

```bash
make logs-all
```

Para derrubar tudo:

```bash
make down-all
```

## Validação técnica inicial

Depois da subida, validar:

1. Core health em `http://localhost:8000/health`
2. Login Core em `http://localhost:8000/pt_BR/login`
3. PWA Motorista em `http://localhost:4402`
4. PWA Supervisor em `http://localhost:4403`
5. Confirmar que as funcionalidades centrais validadas operam sem Edge disponível.
6. Somente na frente embarcada ou em cenário integrado: Edge local API em `http://localhost:9080/health` e Edge admin em `http://localhost:4302`.

### Validação integrada de motorista e supervisor

1. Com perfil administrador, abra **Módulos** no Core e configure separadamente as logos de motorista e supervisor. Recarregue os dois logins para validar as imagens.
2. Na PWA Supervisor, valide os botões **Cadastrar motorista** e **Cadastrar veículo** e a opção **Editar** na lista de motoristas. Confirme o indicador verde para cadastro ativo e vermelho para os demais estados.
3. Com uma conta sintética, edite o cadastro sem senha nova e confirme que mantém acesso. Depois, redefina a senha e confirme que a sessão anterior é encerrada, a senha anterior é recusada e a nova permite entrar.
4. Cadastre ou edite um motorista de teste na PWA Supervisor com uma foto de perfil. Entre na PWA Motorista e confira a imagem ao lado do nome.
5. Faça os checklists de saída e retorno. Confira a quilometragem, as seis fotos do veículo por etapa e a selfie adicional na saída. Valide a data, a hora e o comportamento com localização autorizada e indisponível, incluindo um teste de câmera frontal e GPS em um celular com HTTPS. Na aba **Motoristas** do painel do supervisor, confira a placa, o horário e a indicação **Checklist de saída OK**. Após salvar a devolução, confira **Checklist de retorno OK**. A lista é atualizada a cada 30 segundos.
6. Na aba inicial **Monitoramento**, confira os totais de motoristas online, veículos cadastrados e retornos pendentes. Clique no nome do motorista para consultar o total de retiradas e o histórico. Em **Ver fotos**, abra as imagens da saída ou do retorno.
7. Ao atualizar uma base existente, revise a saída de `doctrine:schema:update --dump-sql` no Core. O esquema acrescenta as tabelas de logos e fotos de perfil, duas colunas JSON opcionais de metadados e a coluna JSON `latest_location` dos checklists. Preserve o volume PostgreSQL e o volume privado das fotos. Atualize o Core e as duas PWAs juntos para compatibilizar a selfie obrigatória, os endpoints de GPS e os alertas.

Os links acima são do ambiente local. Consulte os detalhes nos READMEs do [VEREDAS-Core](../VEREDAS-Core/README.md) e da [VEREDAS-PWA](../VEREDAS-PWA/README.md).

### Mural e Hub configuráveis — instalação e manutenção

Estas orientações se aplicam à candidata da [issue #82](https://github.com/sertaodigitalorg/VEREDAS/issues/82); o Hub depende da integração e publicação do [PR #23 do Core](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/23).

1. Antes de atualizar, identifique a versão instalada e a candidata, confirme backup recente e restauração isolada do PostgreSQL e preserve o volume existente. As revisões em `public_content_revision`, inclusive imagens institucionais do Hub, são dados municipais; não apague a tabela, o volume nem recarregue fixtures em uma base com dados.
2. Examine o SQL de atualização Doctrine e o plano de migração e retorno revisado antes de aplicá-lo. Na primeira instalação, crie o esquema somente em banco vazio; na atualização, não use procedimento de criação de banco vazio sobre dados existentes. A troca da aplicação não restaura automaticamente o banco.
3. Configure os quatro destinos do Hub por ambiente, sem alterar templates. No perfil remoto, siga as instruções de [configuração e retorno](../deploy/core/README.md) e o [roteiro de homologação](homologacao-icontainer.md). Confirme que o Compose efetivamente instalado encaminha as variáveis e preserve a configuração anterior.
4. Após a publicação autorizada, confira em HTTPS o mural, o Hub e os quatro destinos, bem como login, permissões e apresentação. Com dados sintéticos e conta autorizada, valide prévia, salvamento, auditoria, restauração e persistência das personalizações. Não restaure os padrões sobre dados municipais sem autorização.
5. Se o cartão indicar indisponibilidade, confira a configuração e o roteamento reais; não habilite endereços locais em homologação ou produção. Para retorno, use imagem e configuração anteriores e confirme compatibilidade com o banco; restauração de backup exige procedimento e autorização próprios e pode descartar alterações posteriores.

Os fluxos de uso por Gestor e Time Técnico Operacional estão no [manual funcional oficial](https://docs.google.com/document/d/1Qz5FKruMFAfu6XgFbEFeb5F335fozN1o8owqgW0hWEY/edit). A homologação e o aceite permanecem pendentes.

### Acompanhamento de GPS e alertas

1. No cadastro do Core, vincule o supervisor e o veículo ao mesmo **operador de transporte**. O operador é a organização responsável pela frota, como a Secretaria Municipal de Saúde. A rede móvel do celular pode fornecer a conexão de dados.
2. No aplicativo do motorista, selecione o veículo e registre o checklist de saída. O aviso no checklist informa o compartilhamento. A PWA solicita a localização após salvar a saída e exibe o status do GPS. Permita a localização precisa no celular e use o aplicativo em HTTPS.
3. Em **Monitoramento** ou **Motoristas**, clique em **GPS** na linha do motorista. Confira placa, horário, precisão e direção do movimento quando o celular fornecer esse dado. **Abrir posição no Google Maps** abre o ponto recebido. O painel consulta o ponto a cada 15 segundos e sinaliza uma margem de erro acima de 50 m. O app pede uma posição nova em alta precisão e dá preferência às leituras mais precisas.
4. Toque em **Pausar GPS** no app do motorista. Após o Core receber a pausa, o painel passa a mostrar **GPS pausado pelo motorista** na atualização da lista, que ocorre a cada 30 segundos. A pausa remove as coordenadas armazenadas. A PWA aberta toca um aviso breve a cada 30 segundos quando o navegador permite áudio. Use **Silenciar lembrete** ou **Ativar GPS**. Após a próxima posição válida, o alerta desaparece.
5. Para testar perda de comunicação, interrompa as atualizações durante uma retirada com ponto registrado. Depois de 90 segundos sem uma posição nova, o painel sinaliza **GPS sem atualização** e mantém a indicação de horário da última posição. Ao registrar o retorno, o Core encerra a consulta daquela retirada e remove a última posição armazenada.

O GPS acompanha o dispositivo usado pelo motorista durante a retirada ativa. A precisão e a disponibilidade variam com o aparelho, a permissão e o sinal. A validação em campo deve incluir PWA em primeiro plano, perda de rede, tela bloqueada, pausa, retomada, devolução e tentativa de acesso por supervisor de outro operador. Para testar pelo celular, configure as URLs do Core e as origens permitidas para o ambiente HTTPS. As PWAs locais apontam para `localhost:8000`.

### Evidências de validação e publicação

- O teste direcionado da API de motorista e supervisor passou com 9 testes e 270 asserções em SQLite isolado. Foram verificadas a consulta autenticada de fotos, a autorização do GPS, a validação da direção e o alerta de pausa.
- As duas PWAs compilaram em modo de produção e os pacotes atualizados foram servidos localmente nas portas `4402` e `4403`. Câmera, precisão e lembrete sonoro em celular físico com HTTPS aguardam homologação.
- O [PR #54](https://github.com/sertaodigitalorg/VEREDAS/pull/54) reúne cadastro, checklists, histórico e a Central de Monitoramento. O [PR #55](https://github.com/sertaodigitalorg/VEREDAS/pull/55) acrescenta o GPS e os alertas sobre a mesma candidata. As issues [#25](https://github.com/sertaodigitalorg/VEREDAS/issues/25) e [#26](https://github.com/sertaodigitalorg/VEREDAS/issues/26) acompanham evidências e monitoramento.
- O [ADR-0002](arquitetura/adr-0002-monitoramento-e-checklists.md) registra as diferenças em relação ao Gate. A revisão do ADR e a sincronização das mudanças com o manual funcional no Drive estão pendentes.

## Operação por stack

### Core

Dentro de `VEREDAS-Core`:

- `make up-all`
- `make down-all`
- `make status`
- `make logs`
- `make up-core-web`
- `make schema-update`
- `make fixtures-load`
- `make cache-clear`

### Edge

Dentro de `VEREDAS-Edge`:

- `make up-all`
- `make down-all`
- `make status`
- `make logs`
- `make up-local-api`
- `make up-pwa-motorista`
- `make up-pwa-monitor`
- `make up-edge-admin`

## Usuários iniciais e transição para produção funcional

### Credenciais demo

O Core sobe com:

- `jane_admin / kitten`
- `tom_admin / kitten`
- `john_user / kitten`

### Criar usuários definitivos

No Core, criar um novo administrador:

```bash
cd /mnt/c/VEREDAS/VEREDAS-Core
docker compose exec core-web php bin/console app:add-user operador_core SenhaSegura123 operador@prefeitura.gov.br "Operador Core" --admin
```

Criar usuário comum:

```bash
cd /mnt/c/VEREDAS/VEREDAS-Core
docker compose exec core-web php bin/console app:add-user usuario_base SenhaSegura123 usuario@prefeitura.gov.br "Usuario Base"
```

### Handoff para o operador funcional

Antes de entregar o ambiente ao operador:

1. confirmar login com o usuário definitivo;
2. orientar troca de senha no primeiro acesso;
3. confirmar abertura dos hubs de Educação, Saúde e Base Operacional;
4. encaminhar o operador aos manuais funcionais oficiais no Google Drive.

## Troubleshooting inicial

### Core não responde

1. Executar `make -C /mnt/c/VEREDAS/VEREDAS-Core status`
2. Executar `make -C /mnt/c/VEREDAS/VEREDAS-Core logs`
3. Recriar o `core-web` com `make -C /mnt/c/VEREDAS/VEREDAS-Core up-core-web`

### Edge não responde

1. Confirmar que o produto central segue operante sem o Edge e registrar o impacto apenas nas funções embarcadas ou integradas.
2. Executar `make -C /mnt/c/VEREDAS/VEREDAS-Edge status`
3. Executar `make -C /mnt/c/VEREDAS/VEREDAS-Edge logs`
4. Subir o serviço afetado com o alvo específico do Makefile.

### Falta de dados demo no Core

```bash
cd /mnt/c/VEREDAS/VEREDAS-Core
make fixtures-load
```

### Alteração de entidade ou schema desatualizado

```bash
cd /mnt/c/VEREDAS/VEREDAS-Core
make schema-update
```

### Cache Symfony desatualizado

```bash
cd /mnt/c/VEREDAS/VEREDAS-Core
make cache-clear
```

## Sequência recomendada de implantação

1. Clonar os repositórios da frente a implantar; usar o workspace com submódulos apenas para desenvolvimento ou validação integrada.
2. Inicializar submódulos somente quando o cenário integrado exigir a composição completa.
3. Subir Core e PWA para o produto central, sem Edge; subir o Edge separadamente apenas para a frente embarcada ou cenário integrado.
4. Validar os endpoints de health da frente implantada e, no produto central, a operação sem Edge.
5. Confirmar login com usuário demo.
6. Criar usuários definitivos quando necessário.
7. Entregar o ambiente ao operador funcional.
8. Solicitar execução dos roteiros de Educação e Saúde.
9. Recolher evidências e tratar falhas apontadas.

## Entrega para validação funcional

A documentação funcional oficial está no Google Drive:

1. [Manual do Usuário](https://docs.google.com/document/d/1Qz5FKruMFAfu6XgFbEFeb5F335fozN1o8owqgW0hWEY/edit)
2. [Manual do Operador Funcional](https://docs.google.com/document/d/1iEV7CaIQ7bvXc1xUtzO_zu9ZYvmywi8S6sPZuIxVytg/edit)
3. [Pasta de Manuais de Usuário do VEREDAS](https://drive.google.com/drive/folders/1zhqUM-DPXSdPqYs_dhIvPbp69KXHxWmJ)

Os roteiros de teste técnico-funcional continuam versionados neste repositório enquanto não forem reclassificados pela governança documental.

## Referências técnicas

1. [Operação do workspace](operacao.md)
2. [README principal](../README.md)
3. [Core](https://github.com/sertaodigitalorg/VEREDAS-Core/blob/main/README.md)
4. [Edge](https://github.com/sertaodigitalorg/VEREDAS-Edge/blob/main/README.md)
5. [Matriz técnica](matriz-implantacao-tecnica.md)

## Cross-Layer Impact Check

Alterações técnicas que modifiquem comportamento percebido por gestores ou operadores devem provocar revisão dos manuais funcionais no Google Drive. Se a atualização direta não for possível, registrar `PENDING_SYNC` e gerar Prompt Handoff.
