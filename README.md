# Monitor-Audio-Output-Selector

Automação do Hammerspoon que devolve o som ao monitor escolhido quando ele reconecta ou o Mac acorda. Está em uso neste Mac: bkp_init.lua é a cópia versionada de ~/.hammerspoon/init.lua.

Consulte as [regras locais](AGENTS.md) antes de alterações.

## Arquitetura

bkp_init.lua observa tela, energia, desbloqueio e a chegada de saídas de som. Se a saída escolhida não está ligada, como em outro monitor, nada é tentado nem avisado. Quando ela chega, a troca é feita uma vez, com até cinco tentativas se outro programa a desfizer. A cópia criada pelo eqMac, com o sufixo (eqMac), vale como a mesma saída. O ícone 🔊 na barra de menus lista as saídas ligadas e guarda a escolhida nas preferências do Hammerspoon, na chave saidaDeAudioEscolhida. Enquanto nada foi escolhido, vale `LG ULTRAWIDE`. O item Pausar a troca automática guarda a pausa na chave trocaDeSomPausada, mostra 🔊⏸ na barra e mantém a saída escolhida. Na pausa, só uma escolha no menu muda o som. Ao desligar a pausa, o som volta à saída escolhida. O ZIP é material local.

## Requisitos

macOS e Hammerspoon compatível, aberto ao entrar no Mac.

## Execução

Para trocar de monitor, clique em 🔊 na barra de menus e escolha a saída. Para instalar uma versão nova, guarde a configuração em uso, copie bkp_init.lua para ~/.hammerspoon/init.lua e use Reload Config no menu do Hammerspoon.

## Validação

Execute `python3 Tests/run.py`. O teste simula outro monitor, reconexão, eqMac, retomada, escolha no menu e pausa, sem tocar no áudio do Mac. Confira com `cmp ~/.hammerspoon/init.lua bkp_init.lua` se a cópia é igual à que está em uso.

## Recuperação

Guarde a configuração ativa antes de testar. Em caso de falha, recupere a cópia anterior e confira a saída selecionada. A versão de antes do menu está em ~/.hammerspoon/init-antes-do-menu.lua e no commit 4c50397.

## Backlog proposto

Conferir com o LG ULTRAWIDE real se o som volta uma vez ao reconectar e ao acordar o Mac, com o eqMac aberto.

## Roadmap proposto

Guardar uma segunda saída preferida, para valer quando a primeira não estiver ligada.
