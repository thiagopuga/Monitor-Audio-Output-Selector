# Monitor-Audio-Output-Selector

Automação do Hammerspoon que devolve o som ao monitor escolhido quando ele reconecta ou o Mac acorda. Está em uso neste Mac: bkp_init.lua é a cópia versionada de ~/.hammerspoon/init.lua.

Consulte as [regras locais](AGENTS.md) antes de alterações.

## Arquitetura

bkp_init.lua observa tela, energia e desbloqueio. Timers reavaliam a saída e descartam tentativas antigas. O ícone 🔊 na barra de menus lista as saídas ligadas e guarda a escolhida nas preferências do Hammerspoon, na chave saidaDeAudioEscolhida. Enquanto nada foi escolhido, vale `LG ULTRAWIDE`. O ZIP é material local.

## Requisitos

macOS e Hammerspoon compatível, aberto ao entrar no Mac.

## Execução

Para trocar de monitor, clique em 🔊 na barra de menus e escolha a saída. Para instalar uma versão nova, guarde a configuração em uso, copie bkp_init.lua para ~/.hammerspoon/init.lua e use Reload Config no menu do Hammerspoon.

## Validação

Execute `python3 Tests/run.py`. O teste simula reconexão, retomada e escolha no menu, sem tocar no áudio do Mac. Confira com `cmp ~/.hammerspoon/init.lua bkp_init.lua` se a cópia é igual à que está em uso.

## Recuperação

Guarde a configuração ativa antes de testar. Em caso de falha, recupere a cópia anterior e confira a saída selecionada. A versão de antes do menu está em ~/.hammerspoon/init-antes-do-menu.lua e no commit 4c50397.

## Backlog proposto

Conferir com o monitor real se a escolha continua valendo depois de desconectar e acordar o Mac.

## Roadmap proposto

Permitir pausar a troca automática pelo menu.
