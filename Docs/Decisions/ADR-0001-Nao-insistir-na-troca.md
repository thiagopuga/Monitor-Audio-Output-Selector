# ADR 0001 · Não insistir quando a saída escolhida está desligada

## Contexto

Em outro monitor, sem o LG ligado, a automação tentava trocar o som sem parar.

## Opções consideradas

Continuar tentando não ajuda, porque a saída não existe naquele momento. Desligar a automação em outro monitor dependeria de lembrar de religar. Esperar a saída aparecer resolve sem ação da pessoa.

## Decisão e justificativa

Se a saída escolhida e a segunda opção estão desligadas, nada é tentado nem avisado. Quando uma delas chega, a troca é feita uma vez, com até cinco tentativas se outro programa a desfizer.

## Consequências e reversão

O som fica onde o Mac deixou até a saída escolhida aparecer. A cópia criada pelo eqMac vale como a mesma saída. Para desfazer, copie a configuração anterior, que install.sh guarda em ~/.hammerspoon.

## Estado, data e evidências

Aceita em 25/12/2026 e em uso desde então. Coberta por testes com aparelhos simulados. Este texto foi escrito em 27/12/2026 a partir do guia, do código e do histórico do projeto. A comparação das opções também é dessa data.

## Condições para rever a decisão

Sugestão: rever se a conferência com o LG real mostrar que cinco tentativas são poucas ou demais.
