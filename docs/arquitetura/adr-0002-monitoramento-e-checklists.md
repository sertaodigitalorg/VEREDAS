# ADR-0002 — Monitoramento e evidências de checklists

- **Status:** proposto, com implementação disponível em PR para revisão
- **Data:** 2026-12-07
- **Relacionados:** [ADR-0001 — presença online](../../VEREDAS-Core/docs/arquitetura/0001-presenca-online-motoristas.md), [#6](https://github.com/sertaodigitalorg/VEREDAS/issues/6), [#24](https://github.com/sertaodigitalorg/VEREDAS/issues/24), [#25](https://github.com/sertaodigitalorg/VEREDAS/issues/25) e [#26](https://github.com/sertaodigitalorg/VEREDAS/issues/26)

## Contexto

O supervisor precisa identificar retiradas e devoluções registradas e consultar as evidências de cada checklist. O Technical Decision Gate prevê fotos privadas, foto do motorista no início e geolocalização por evento. O mesmo documento classifica foto final e odômetro como propostas. A implementação local já os utiliza nos checklists de saída e retorno. A revisão funcional deve ratificar essa diferença antes da homologação.

## Decisão proposta

- Usar o checklist persistido no Core como fonte do histórico. Cada saída salva conta como uma retirada. A devolução permanece pendente até o Core registrar o retorno.
- Exibir na PWA Supervisor um resumo de motoristas online, veículos cadastrados e retornos pendentes. Atualizar a lista de motoristas a cada 30 segundos e oferecer filtros de presença e retorno.
- Abrir pelo nome do motorista um histórico paginado com veículo, data, hora, quilometragem e fotos por etapa. A foto do cadastro é o retrato do perfil. A selfie de saída é uma evidência daquela retirada.
- Entregar as fotos do armazenamento privado mediante sessão válida de supervisor e conferir o vínculo entre motorista, checklist e imagem. A captura de localização das evidências fotográficas é pontual e depende da disponibilidade do dispositivo e da permissão do navegador.

## Evidências e situação em 07/12/2026

| Item | Situação |
| --- | --- |
| Cadastro e edição de motorista, foto de perfil e identidade visual dos logins | Implementado e enviado para revisão |
| Selfie de saída, fotos do veículo e odômetro por etapa | Implementado e enviado para revisão |
| Central, filtros, total de retiradas, histórico e consulta privada de fotos | Implementado e enviado para revisão |
| API de supervisão | Teste direcionado em SQLite isolado passou com 3 testes e 127 asserções. Cobriu contagem e acesso autenticado a foto sintética |
| PWA Supervisor | Build local de produção concluído e entrega do pacote verificada em `localhost:4403` |
| Publicação | [Core #8](https://github.com/sertaodigitalorg/VEREDAS-Core/pull/8) e [PWA #3](https://github.com/sertaodigitalorg/VEREDAS-PWA/pull/3) abertos. [VEREDAS #53](https://github.com/sertaodigitalorg/VEREDAS/pull/53) aberto em rascunho |

## Pontos para revisão e homologação

- A extensão do GPS acompanha a retirada ativa com aviso ao motorista, permissão do celular e opção de pausar. Ela vai além da geolocalização pontual prevista no Gate e requer revisão antes da publicação. A API mantém a última posição por retirada e restringe a consulta ao supervisor do operador vinculado ao veículo. A pausa remove as coordenadas e gera alerta. O retorno encerra o acompanhamento.
- O painel distingue pausa de perda de atualização e apresenta direção quando informada pelo dispositivo, horário e precisão. O toque de lembrete depende do navegador com a PWA aberta. A homologação em aparelho físico com HTTPS continua pendente.

- A consulta de fotos e histórico usa a sessão de supervisor. A consulta de GPS exige também o vínculo ao mesmo operador do veículo. A autorização por órgão e a consolidação municipal da issue #26 permanecem pendentes.
- A relação com a sessão operacional, o check-in e a concorrência de veículos permanecem no escopo da issue #24.
- Ratificar foto final e odômetro no documento funcional. Definir retenção e descarte das evidências e validar câmera e GPS em celular por HTTPS na issue #25.
- Revisar e aprovar este ADR pela issue #6. A leitura comparativa usou o Technical Decision Gate versionado. A confirmação e a sincronização com o documento funcional no Drive permanecem pendentes.
