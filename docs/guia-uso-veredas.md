# Manual do Usuário do VEREDAS

> Guia derivado das telas e dos roteiros locais, revisado em 11 de dezembro de 2026. A referência funcional oficial está no Google Drive.
>
> [Acessar a referência oficial](manual-usuario.md)

## Por onde começar

Abra o endereço fornecido pela sua prefeitura ou equipe de implantação. No Hub VEREDAS, selecione o portal correspondente à sua atividade. Use a conta individual aprovada para o seu perfil. Os endereços abaixo permitem testar na máquina que hospeda o ambiente local.

| Perfil ou canal | Endereço local | Uso principal |
| --- | --- | --- |
| Hub VEREDAS | <http://localhost:4400/> | Abrir os portais |
| Administração do Core | <http://localhost:8000/pt_BR/login> | Aprovar gestores e operar cadastros |
| Portal do Gestor | <http://localhost:4405/> | Gerenciar acessos e acompanhar a operação |
| Portal do Supervisor | <http://localhost:4403/> | Cadastrar e monitorar a frota |
| Portal do Motorista | <http://localhost:4402/> | Registrar a retirada e o retorno |
| Portal do Aluno | <http://localhost:4401/> | Consultar o contexto de Educação |
| PWA Paciente | <http://localhost:4404/> | Consultar o contexto de Saúde |

Em outro computador ou celular, use o endereço HTTPS fornecido para o ambiente da prefeitura. Localhost aponta para o próprio aparelho.

## Primeiro acesso e instalação

### Entrar com o perfil correto

1. Abra o Hub e selecione Motorista, Supervisor ou Gestor. Para atividades administrativas, acesse o Core e selecione Login.
2. No Motorista, informe CPF ou nome de usuário e senha. No Supervisor ou Gestor, informe usuário ou e-mail e senha. No Core, informe o usuário e a senha do acesso interno.
3. Se você ainda precisa de conta, siga o procedimento do seu perfil nas próximas páginas. Guarde a senha para o primeiro acesso após a aprovação.
4. Confira o nome exibido após entrar. Em aparelho de uso compartilhado, finalize pelo botão Sair. No Core, deixe desmarcada a opção Manter-me autenticado nesse tipo de aparelho.

### Instalar como aplicativo

1. No computador, abra o portal em um navegador compatível e procure Instalar app na barra de endereço ou no menu. Confirme a instalação.
2. No Android, abra o portal no Chrome, toque no menu e escolha Instalar app ou Adicionar à tela inicial, conforme o aparelho.
3. No iPhone ou iPad, abra o portal no Safari. Toque em Compartilhar e depois em Adicionar à Tela de Início. Se a opção Abrir como App da Web aparecer, ative-a.
4. Abra o ícone instalado e confira o nome do portal antes de entrar. Quando a instalação estiver indisponível, use o próprio navegador.

### Preparar câmera e localização

Use o navegador ou aplicativo instalado em um endereço HTTPS. Quando o celular solicitar permissão para câmera ou localização durante a tarefa, leia o aviso e conceda a permissão necessária. Se já tiver bloqueado, abra as permissões do site no navegador e as configurações do aparelho. Ative Localização precisa quando disponível.

O login e o envio de checklists precisam se comunicar com o Core. Durante a captura, mantenha o aplicativo aberto até receber a confirmação.

### Conta e senha

Se a senha do motorista for esquecida, solicite a redefinição ao supervisor ou ao gestor. Se a conta de Supervisor, Gestor ou Administração apresentar problema, informe à central o portal, o usuário e a mensagem da tela. Compartilhe a senha somente pelo canal seguro definido pela prefeitura.

## Administração municipal

### Aprovar cadastro de gestor

1. Oriente a pessoa a abrir o Portal do Gestor e clicar em Solicitar cadastro como gestor.
2. No Core, entre com uma conta administrativa e abra Gestor. O painel inicial também pode oferecer o atalho Revisar cadastros.
3. Localize a solicitação pelo nome e confira Função, CPF, contato, usuário e data de envio. Valide o vínculo da pessoa com a equipe responsável antes de conceder acesso.
4. Selecione Aprovar para liberar o Portal do Gestor. Selecione Recusar quando o acesso não for autorizado.
5. Após decidir, confira a confirmação e verifique que o pedido saiu da lista de pendentes. Oriente a pessoa aprovada a usar o usuário ou e-mail e a senha definidos no formulário.

Pedidos gravados antes da inclusão do campo podem aparecer com a função Não informada. Confirme a função com o solicitante antes de decidir.

### Preparar a base operacional

1. No Core, abra Base ou o módulo administrativo correspondente. Confira o cadastro do operador municipal responsável pelo serviço de transporte.
2. Cadastre ou revise motoristas, supervisores e veículos de acordo com suas permissões. Confira placa, capacidade, acessibilidade e situação do veículo.
3. Para o GPS operacional, confira se o veículo e o perfil que acompanha a operação estão vinculados ao mesmo operador. Operador é a unidade que responde pela operação de transporte, como uma estrutura da Secretaria Municipal de Saúde.
4. Após editar, volte à listagem, localize o registro e confirme que os dados ficaram gravados. Quando possível, valide com o perfil que usará o cadastro.

### Alterar os logotipos

1. No Core, abra Módulos e selecione Logo do motorista ou Logo do supervisor.
2. Envie a imagem institucional em PNG, JPEG ou WebP, de até 2 MB e até 4.096 × 4.096 pixels.
3. Salve e reabra a tela de login correspondente para verificar a marca exibida.

## Gestor e gestão de acessos

### Solicitar acesso de gestor

1. Abra o Portal do Gestor e selecione Solicitar cadastro como gestor.
2. Preencha nome completo, Função, CPF, telefone, e-mail, usuário e senha. Em Função, informe seu cargo ou atividade na operação, por exemplo, Coordenador de transporte. O campo é obrigatório e aceita até 120 caracteres.
3. Defina uma senha com pelo menos oito caracteres e clique em Enviar para aprovação.
4. Aguarde a análise na aba Gestor do Core. Após a aprovação, entre no Portal do Gestor com o usuário ou e-mail e a senha informados.

### Aprovar ou recusar supervisores

1. Entre no Portal do Gestor e abra Gestão de acessos.
2. Em Solicitações de supervisor, localize o pedido pelo nome e usuário. Confirme a identidade e a atribuição do solicitante.
3. Clique em Aprovar para liberar o acesso ao Portal do Supervisor. Use a ação de recusa quando o pedido não for autorizado.
4. Confira o resultado e a lista de Supervisores ativos. Informe o resultado ao solicitante pelos canais da operação.

### Aprovar ou remover motoristas

1. Abra Gestão de acessos para conferir os pendentes. Depois, na aba Motoristas, localize o cadastro e revise sua situação.
2. Confira os dados do motorista e clique em Aprovar motorista quando a conta estiver autorizada. Peça que o motorista entre no próprio portal usando a credencial cadastrada.
3. Para revogar um acesso, localize a pessoa em Motoristas ou Supervisores ativos, selecione Remover acesso e confirme o nome.
4. Se o motorista estiver com veículo em uso, regularize o checklist de retorno antes de remover. A remoção desativa o acesso e encerra as sessões. O histórico fica disponível para consulta autorizada.

O gestor também pode usar Monitoramento, Motoristas e Veículos. Consulte as páginas seguintes para cadastrar, editar ou acompanhar a operação.

## Supervisor, motoristas e veículos

### Solicitar acesso de supervisor

1. Abra o Portal do Supervisor e clique em Solicitar cadastro como supervisor.
2. Preencha nome completo, CPF, telefone, e-mail, nome de usuário e senha de ao menos oito caracteres. Envie para aprovação.
3. Aguarde a aprovação pelo gestor. Depois, volte ao Portal do Supervisor e entre com usuário ou e-mail e senha.

### Cadastrar um motorista

1. Abra Motoristas e clique em Cadastro para abrir a janela Cadastrar motorista.
2. Informe nome completo, CPF, CNH, validade da CNH, usuário e senha. Se disponível e aplicável, selecione o operador.
3. Use Foto de perfil para carregar uma imagem do motorista em JPG, PNG ou WebP de até 2 MB. Em celulares compatíveis, o campo pode abrir a câmera frontal.
4. Salve, confira se o motorista apareceu na lista e encaminhe o cadastro pendente ao gestor para aprovação. A foto cadastrada aparece ao lado do nome no portal do motorista.

### Corrigir dados ou redefinir senha

1. Em Motoristas, localize o cadastro e clique em Editar.
2. Atualize os dados necessários. Para redefinir a senha, preencha Nova senha. Deixe esse campo em branco para manter a senha atual.
3. Salve e confira a lista atualizada. Ao trocar a senha, as sessões anteriores do motorista são encerradas. Oriente a pessoa a entrar novamente.

### Cadastrar um veículo

1. Abra Veículos e clique em Cadastro para abrir a janela Cadastrar veículo.
2. Preencha placa, modelo e capacidade. Informe o prefixo se a frota usar um. Marque a opção de acessibilidade quando o veículo for adaptado.
3. Escolha o status operacional e salve. Confirme placa e situação na lista. Para GPS, valide o vínculo com o operador na base administrativa.

## Motorista, reserva e saída

### Selecionar e reservar

1. Entre no Portal do Motorista e abra Escolha o veículo.
2. Compare a placa e o prefixo da tela com o veículo físico. Confira se consta como disponível e selecione-o. A reserva impede outro motorista de selecionar o mesmo veículo.
3. Se escolheu o veículo errado, use Trocar veículo ou cancele a escolha antes de registrar a saída.
4. Se o veículo correto estiver indisponível, verifique a situação com a supervisão. Um veículo em uso, inativo ou fora de operação pode aparecer na lista com seleção desabilitada.

### Preencher o checklist de saída

1. No veículo parado, leia o odômetro e informe a quilometragem atual em quilômetros inteiros.
2. Tire sua selfie no campo indicado. Depois, fotografe cada parte do veículo no campo correspondente. Siga a ordem apresentada na tela.
3. Confira o contador de sete fotos e a nitidez de cada imagem. O painel e o odômetro devem estar legíveis. Cada foto do checklist aceita até 8 MB.
4. Revise a placa, a quilometragem e os anexos. Clique em Registrar saída e aguarde a confirmação. O aplicativo passa a oferecer o fluxo de retorno.

| Evidência | O que registrar |
| --- | --- |
| Selfie do motorista | Rosto de quem está retirando o veículo |
| Frente e capô | Uma foto para cada campo |
| Lateral direita e esquerda | Uma foto de cada lado |
| Porta-malas | Imagem correspondente ao campo |
| Painel e odômetro | Leitura da quilometragem |

Ao adicionar fotos, o aplicativo registra data e hora do dispositivo e tenta obter latitude, longitude e precisão. Se a posição estiver indisponível, a foto pode ser enviada com essa indicação. Revise as imagens antes de enviar se tiver escolhido o arquivo errado.

## Motorista, GPS e devolução

### Compartilhar GPS durante o serviço

1. Leia o aviso no checklist de saída. Após registrar a saída, permita que o navegador acesse a localização quando solicitado.
2. Confira o estado do GPS na área de compartilhamento. Se estiver parado, use Ativar GPS. Mantenha as permissões e a conexão disponíveis durante o serviço.
3. Se precisar interromper o envio, toque em Pausar GPS. O painel de supervisão pode receber alerta de pausa ou de falta de atualização.
4. Para retomar, toque em Ativar GPS. Se houver aviso sonoro, Silenciar lembrete interrompe o som. Para retomar o envio da posição, use o botão Ativar GPS.

A posição vem dos serviços de localização do celular. A precisão pode variar em áreas cobertas ou com sinal fraco. Tela bloqueada, economia de bateria e navegador em segundo plano podem interromper atualizações. Ao receber um alerta, confira o GPS com o veículo parado.

### Registrar a devolução

1. Ao terminar o serviço, abra o Portal do Motorista e confira o veículo reservado.
2. Abra Checklist de retorno. Informe a leitura do odômetro na devolução. Confira se a leitura é coerente com a apresentada na saída.
3. Anexe as seis fotos do veículo nos campos do retorno. Confira a imagem de cada ângulo e o contador.
4. Envie pelo botão de registro do retorno e espere a confirmação. O aplicativo libera o veículo para nova seleção. Em caso de falha, mantenha a tela aberta, confira a conexão e verifique se o retorno continua pendente antes de repetir o envio.
5. Para iniciar outro serviço, selecione um veículo e faça um novo checklist de saída.

### Conferir a entrega

A supervisão pode confirmar o registro pelo nome do motorista, a placa e o status do checklist. Se o retorno continuar pendente após o envio, informe esses dados, a hora aproximada e a mensagem mostrada no aplicativo à central.

## Central de monitoramento e histórico

### Acompanhar a operação

1. Entre no Portal do Gestor ou do Supervisor e abra Monitoramento.
2. Consulte os totais de motoristas online, veículos e retornos pendentes. Use os filtros de presença e retorno pendente para localizar a situação desejada.
3. Em Motoristas, confira a situação cadastral, a presença da sessão, o veículo e o último checklist. O indicador Ativo fica verde. Os demais estados cadastrais aparecem em vermelho.
4. Use Atualizar quando precisar reconsultar a lista. Online e Offline indicam atividade recente da sessão. Para confirmar um deslocamento, abra GPS e verifique o horário da posição.

### Consultar GPS e alertas

1. Clique em GPS ao lado do motorista, em Monitoramento ou Motoristas.
2. Leia a última posição, horário da coleta e precisão. Quanto menor o valor em metros, mais precisa é a estimativa. A direção aparece quando o aparelho a fornece.
3. Se a posição estiver desatualizada, verifique Alertas de GPS. Consulte o horário antes de usar a localização para uma decisão operacional.
4. Com alerta de pausa ou falta de atualização, confirme com o motorista, quando ele puder responder com segurança, se o GPS está ativo. Se a posição continuar indisponível, confira o cadastro do operador com a administração.

O painel costuma consultar a posição a cada 15 segundos. O alerta de falta de atualização usa uma janela superior a 90 segundos. A indicação de presença expira após cerca de dois minutos sem atividade.

### Abrir checklists e fotos

1. Clique no nome do motorista para abrir o histórico. Confira o Total de retiradas e a relação de veículos utilizados.
2. Identifique o checklist pela placa, data, hora e quilometragem. Se houver saída sem devolução gravada, o retorno fica pendente.
3. Clique em Ver fotos. Selecione a etapa Saída ou Retorno e depois o campo da foto. A selfie da saída aparece quando houver evidência registrada.
4. Use os registros para conferir a operação e mantenha fotos, CPF e localização restritos à equipe autorizada.

## Saúde, Educação e portais públicos

### Operar o módulo Saúde no Core

1. Abra Módulos e entre em Saúde. Cadastre primeiro a unidade com nome, CNES, endereço, gestor e tipo, conforme os campos disponíveis.
2. Em Profissionais de saúde, preencha registro profissional, especialidade, unidade de referência e escala, quando solicitada.
3. Em Pacientes, registre identificação, nascimento, unidade e contato. Pesquise antes de cadastrar para evitar duplicidade.
4. Em Agendamentos, selecione paciente e profissional, informe especialidade, data, hora, tipo e status. Salve e confira a grade.
5. Em Transporte sanitário, selecione o paciente e informe origem, destino, data, veículo e prioridade. Após salvar, pesquise pelo paciente ou destino e confira o registro.

O cadastro de transporte sanitário e os checklists de frota são operações diferentes. Use o cadastro de Saúde para planejar o atendimento e o Portal do Motorista para registrar a retirada e a devolução do veículo.

### Operar o módulo Educação no Core

1. Abra Módulos e entre em Educação. Cadastre Turnos e Escolas e depois crie Turmas vinculadas. Mantenha o Calendário letivo atualizado.
2. Cadastre Responsáveis e Alunos. Vincule escola, turma e turno ao aluno e registre a Matrícula no ano letivo correspondente.
3. Cadastre Linhas escolares e Paradas escolares. Em Vínculos de transporte, associe aluno, responsável, linha, parada e tipo de atendimento.
4. Em Solicitações, crie ou localize o pedido, confira o solicitante e atualize a situação. Use os filtros por protocolo ou aluno, quando disponíveis.

### Portais públicos e outros módulos

O Portal do Aluno e a PWA Paciente exibem informações e ações conforme o contexto disponível no ambiente. Quando a tela só oferecer uma visão contextual, use o canal orientado pela escola ou pela unidade de saúde para efetivar o atendimento.

No Core, Administração, Assistência Social, Defesa Civil e Obras aparecem conforme os módulos e permissões habilitados. Abra o cartão do módulo e confira as opções de consulta ou manutenção exibidas para seu perfil.

## Resolução de problemas

| Problema | O que conferir |
| --- | --- |
| Acesso negado ou cadastro pendente | Confira o portal e a aprovação. Motorista e supervisor recorrem ao gestor. Gestor recorre à administração. |
| Cadastro sumiu da lista | Pesquise pelo usuário, retire os filtros e confira a lista no ambiente em que o cadastro foi feito. No painel de solicitações, visualize os pedidos que ainda aguardam decisão. |
| Veículo indisponível | Confira reserva, situação operacional e retorno anterior. Informe placa e status à supervisão. |
| Botão de checklist desabilitado | Preencha os quilômetros e confira todos os campos de foto. Na saída, inclua a selfie. |
| GPS vazio ou impreciso | Confira permissão do site e localização precisa, conexão, horário da última posição e operador vinculado. |
| Retorno pendente após envio | Atualize o painel, confira a confirmação no celular e informe placa, horário e mensagem à central. |
| Página não abre no celular | Use o endereço HTTPS fornecido para o ambiente e confirme com a central se a rede tem acesso. |

### Roteiro de homologação

1. Com dados fictícios, solicite um gestor, confira o campo Função na fila administrativa e aprove. Teste o primeiro acesso.
2. Solicite um supervisor e aprove pelo gestor. Cadastre um motorista e um veículo. Aprove o motorista e confirme o login.
3. Reserve o veículo, registre a saída com as sete fotos e confira o checklist no supervisor. Teste GPS, pausa e retomada com o veículo parado.
4. Registre o retorno com seis fotos. Confirme a conclusão no histórico e verifique se o veículo volta a ficar disponível.
5. Registre o resultado com ambiente, data, perfil, etapa, mensagem apresentada e evidências sem dados pessoais.

### Referências

- [Manual oficial no Google Drive](https://docs.google.com/document/d/1Qz5FKruMFAfu6XgFbEFeb5F335fozN1o8owqgW0hWEY/edit)
- [Documentação técnica do VEREDAS-PWA](https://github.com/sertaodigitalorg/VEREDAS-PWA)
Cópia de trabalho baseada no código e nos roteiros de teste locais. Confirme os recursos habilitados na implantação utilizada.
