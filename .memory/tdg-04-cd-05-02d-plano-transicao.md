# CD-05.2D — Plano de transição operacional (não executar)

## Pré-condições bloqueantes

1. Branch revisada e publicada em `community` por autorização futura.
2. Congelamento de promoções/deploys e ausência de lock/estado pendente.
3. CD-05.2B: backup recente coordenado de PostgreSQL, checklists e configurações, checksum, cópia externa e restauração isolada aprovados.
4. Reconfirmação somente leitura do registro Doctrine, ledger, volumes e imagens.
5. Inventário dos hashes do conjunto instalado anterior e plano de retorno.

## Transição atômica

Instalar juntos publicador, identidade, orquestrador, operações, backup, verificador, Compose base/overlay/PWA e Gateway. Conferir dono, modos, LF, sintaxe e identidade operacional. Não alterar `homologacao.env` sem comparar explicitamente volumes/redes/imagens. Workflow v3 e conjunto v3 devem entrar na mesma janela; v2↔v3 é incompatível por desenho.

Após instalação, executar somente validações sem deploy. A primeira promoção para `integration` exige autorização própria ciente do deploy automático. Acompanhar run/tentativa, pacote, recibo, manifesto, mounts, migrations, image ID, Gateway e PWAs.

## Interrupção e recuperação

- Antes da migration: restaurar coordenadamente o conjunto anterior; não gerar recibo.
- Falha de migration: preservar journal/ledger/logs; correção forward ou restauração autorizada.
- Falha pós-migration: manter Gateway fechado; não presumir compatibilidade da imagem anterior; recuperar em novos volumes ou restaurar backup mediante autorização.
- Falha de PWA: publicação do Core não os recria e o Gateway não é liberado.
- Restauração do banco ativo é destrutiva e pode perder escritas; exige decisão específica.

## Gates

CD-05.2B, CD-05.2D e CD-06 permanecem NO-GO operacional nesta etapa local.
