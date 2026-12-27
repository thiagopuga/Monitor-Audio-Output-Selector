# Monitor-Audio-Output-Selector

Automação do Hammerspoon que devolve o som ao monitor escolhido quando ele reconecta ou o Mac acorda. Está em uso neste Mac: bkp_init.lua é a cópia versionada de ~/.hammerspoon/init.lua.

Consulte as [regras locais](AGENTS.md) antes de alterações.

## Arquitetura

bkp_init.lua observa tela, energia, desbloqueio e a chegada de saídas de som. Se nem a saída escolhida nem a segunda opção estão ligadas, como em outro monitor, nada é tentado nem avisado. Quando uma delas chega ou sai, a troca é feita uma vez, com até cinco tentativas se outro programa a desfizer. A cópia criada pelo eqMac, com o sufixo (eqMac), vale como a mesma saída. O ícone 🔊 na barra de menus mostra no alto a saída em uso agora, em Som agora, e lista as saídas ligadas e guarda a escolhida nas preferências do Hammerspoon, na chave saidaDeAudioEscolhida. Enquanto nada foi escolhido, vale `LG ULTRAWIDE`. O item Se estiver desligada, usar guarda a segunda opção na chave segundaSaidaDeAudio. Ela começa vazia, vale só enquanto a escolhida está desligada e devolve o som à escolhida quando ela volta. O item Pausar a troca automática guarda a pausa na chave trocaDeSomPausada, mostra 🔊⏸ na barra e mantém a saída escolhida. Na pausa, só uma escolha no menu muda o som. Ao desligar a pausa, o som volta à saída escolhida. O ZIP é material local.

## Requisitos

macOS e Hammerspoon compatível, aberto ao entrar no Mac.

## Execução

Para trocar de monitor, clique em 🔊 na barra de menus e escolha a saída. Para instalar uma versão nova:

```bash
./install.sh
```

Ele testa bkp_init.lua, guarda a configuração em uso em ~/.hammerspoon com a data no nome, instala a nova e reabre o Hammerspoon. As escolhas do menu continuam valendo. Se a configuração em uso não for uma versão deste projeto, ele para sem mudar nada; compare as duas antes de usar `--replace`. `--check` só diz qual está em uso.

## Validação

Execute `python3 -B -m unittest discover -s Tests`. Tests/audio.lua simula outro monitor, reconexão, eqMac, retomada, escolha no menu, segunda opção e pausa, sem tocar no áudio do Mac, e Tests/test_install.py ensaia o instalador em uma pasta temporária. Confira com `cmp ~/.hammerspoon/init.lua bkp_init.lua` se a cópia é igual à que está em uso.

## Recuperação

Guarde a configuração ativa antes de testar. Em caso de falha, copie a versão guardada por install.sh para ~/.hammerspoon/init.lua, reabra o Hammerspoon e confira a saída selecionada. A versão de antes do menu está em ~/.hammerspoon/init-antes-do-menu.lua e no commit 4c50397.

## Backlog proposto

Conferir com o LG ULTRAWIDE real se o som volta uma vez ao reconectar e ao acordar o Mac, com o eqMac aberto. Conferir também a segunda opção com o LG desligado.

## Roadmap proposto

Mostrar a saída em uso também na dica do ícone 🔊, sem abrir o menu.
