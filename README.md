# Monitor-Audio-Output-Selector

Cópia de uma automação Hammerspoon. O arquivo atual seleciona a saída de áudio do monitor, com alvo configurado como `LG ULTRAWIDE`. Ativação no Mac não confirmada.

Consulte as [regras locais](AGENTS.md) antes de alterações.

## Arquitetura

bkp_init.lua observa tela, energia e desbloqueio. Timers reavaliam a saída e descartam tentativas antigas. O ZIP é material local.

## Requisitos

macOS e Hammerspoon compatível. Verifique o nome da saída esperada antes de usar.

## Execução

Compare a cópia com a configuração em uso. O arquivo não deve ser carregado automaticamente. A ativação exige escolha explícita do destino.

## Validação

Se houver luac compatível, execute luac -p bkp_init.lua. Em ambiente isolado, valide conexão, desconexão, repouso e retomada. Preserve a configuração de áudio do usuário.

## Recuperação

Guarde a configuração ativa antes de testar. Em caso de falha, recupere a cópia anterior e confira a saída selecionada.

## Backlog proposto

Confirmar se a cópia corresponde ao script ativo sem substituí-lo.

## Roadmap proposto

Parametrizar a saída caso o projeto volte ao uso ativo.
