-- A escolha feita no menu fica guardada no Hammerspoon. O nome abaixo vale enquanto nada foi escolhido.
local settingsKey = "saidaDeAudioEscolhida"
local initialOutputName = "LG ULTRAWIDE"

local function savedOutputName()
  local saved = hs.settings.get(settingsKey)
  return type(saved) == "string" and saved ~= "" and saved or initialOutputName
end

local targetOutputName = savedOutputName()

-- A segunda opcao vale so enquanto a escolhida esta desligada. Vazia, o som fica onde esta.
local secondKey = "segundaSaidaDeAudio"
local savedSecond = hs.settings.get(secondKey)
local secondOutputName = type(savedSecond) == "string" and savedSecond ~= "" and savedSecond or nil

-- A pausa tambem fica guardada e nao muda a saida escolhida.
local pausedKey = "trocaDeSomPausada"
local deadlineKey = "trocaDeSomPausadaAte"
local deadline = hs.settings.get(deadlineKey)
local paused = hs.settings.get(pausedKey) == true
if paused or type(deadline) ~= "number" or not (deadline > os.time() and deadline <= os.time() + 3600) then
  deadline = nil
else
  paused = true
end
local pauseTimer

local eqMacSuffix = " (eqMac)"
local retryTimer = nil
local retryToken = 0
local lastWantedName = nil

local function defaultOutputName()
  local device = hs.audiodevice.defaultOutputDevice()
  return device and device:name() or "nenhuma"
end

-- O eqMac troca a saida escolhida por uma copia dele, com o mesmo nome e um sufixo. Vale como a mesma saida.
local function isSameOutput(name, wanted)
  return name == wanted or name == wanted .. eqMacSuffix
end

-- A escolhida, se estiver ligada. Senao, a segunda opcao, se estiver ligada.
local function wantedDevice()
  for _, name in ipairs({ targetOutputName, secondOutputName }) do
    local device = hs.audiodevice.findOutputByName(name)
    if device then
      return device, name
    end
  end
end

local function wantedName()
  local _, name = wantedDevice()
  return name
end

local function stopRetry()
  retryToken = retryToken + 1
  if retryTimer then
    retryTimer:stop()
    retryTimer = nil
  end
end

-- Sem a saida escolhida nem a segunda ligada, nao tenta nem avisa: o som fica onde esta.
-- Na pausa, so uma escolha feita no menu muda o som.
local function forceOutputToTarget(reason, chosen)
  if paused and not chosen then
    return
  end
  stopRetry()
  local token = retryToken
  local attempt = 0
  local maxAttempts = 5
  local intervalSeconds = 2

  local function try()
    if token ~= retryToken then
      return
    end
    retryTimer = nil

    local device, wanted = wantedDevice()
    if not device then
      hs.printf("Audio: '%s' desconectado. Nada a fazer. Saida atual: %s", targetOutputName, defaultOutputName())
      return
    end
    local before = defaultOutputName()
    if isSameOutput(before, wanted) then
      return
    end
    attempt = attempt + 1
    if attempt > maxAttempts then
      hs.alert.show("Nao consegui enviar o som para " .. wanted)
      return
    end

    device:setDefaultOutputDevice()
    if device.setDefaultEffectDevice then
      device:setDefaultEffectDevice()
    end
    hs.printf("Audio: antes=%s, depois=%s, alvo=%s, motivo=%s", before, defaultOutputName(), wanted,
      reason or "desconhecido")
    -- Confere de novo depois, porque outro programa pode desfazer a troca.
    retryTimer = hs.timer.doAfter(intervalSeconds, try)
  end

  retryTimer = hs.timer.doAfter(0.5, try)
end

local function chooseOutput(name)
  targetOutputName = name
  hs.settings.set(settingsKey, name)
  lastWantedName = wantedName()
  forceOutputToTarget("escolha no menu", true)
end

local function chooseSecond(name)
  secondOutputName = name
  hs.settings.set(secondKey, name or "")
  lastWantedName = wantedName()
  forceOutputToTarget("segunda opcao")
end

-- Global para nao ser descartado pela limpeza de memoria do Lua.
audioOutputMenu = hs.menubar.new()

local function showState()
  if audioOutputMenu then
    audioOutputMenu:setTitle(paused and "🔊⏸" or "🔊")
    audioOutputMenu:setTooltip(paused and "Troca automatica de som pausada" or "Escolher para onde vai o som")
  end
end

local function setPause(active, untilTime)
  if pauseTimer then
    pauseTimer:stop()
    pauseTimer = nil
  end
  paused, deadline = active, untilTime
  hs.settings.set(pausedKey, paused and deadline == nil)
  hs.settings.set(deadlineKey, deadline or 0)
  showState()
  if paused then
    stopRetry()
  else
    forceOutputToTarget("fim da pausa")
  end
end

-- O temporizador pode ficar suspenso durante o repouso do Mac.
local function scheduleResume()
  if not deadline then return end
  local remaining = deadline - os.time()
  if remaining <= 0 then
    setPause(false)
    return
  end
  if pauseTimer then pauseTimer:stop() end
  pauseTimer = hs.timer.doAfter(remaining, scheduleResume)
end

local function pauseForHour()
  if deadline then
    setPause(false)
  else
    setPause(true, os.time() + 3600)
    scheduleResume()
  end
end

-- Acrescenta as saidas ligadas agora. A marcada aparece mesmo desconectada.
local function addOutputs(items, marked, hidden, choose)
  local listed = {}

  for _, device in ipairs(hs.audiodevice.allOutputDevices()) do
    local name = device:name()
    local fromEqMac = name and (name:sub(-#eqMacSuffix) == eqMacSuffix or name:sub(1, 12) == "eqMac Export")
    if name and name ~= hidden and not fromEqMac and not listed[name] then
      listed[name] = true
      table.insert(items, { title = name, checked = name == marked, fn = function() choose(name) end })
    end
  end

  if marked and not listed[marked] then
    table.insert(items, { title = marked .. " (desconectado)", checked = true, disabled = true })
  end
  return items
end

local function outputMenu()
  -- O menu e montado ao abrir, entao mostra a saida em uso naquele momento. A copia do eqMac aparece com o nome da saida.
  local current = defaultOutputName()
  if current:sub(-#eqMacSuffix) == eqMacSuffix then
    current = current:sub(1, -#eqMacSuffix - 1)
  end
  local items = addOutputs({
    { title = "Som agora: " .. current, disabled = true },
    { title = "-" },
    { title = "Enviar o som para:", disabled = true }
  }, targetOutputName, nil, chooseOutput)
  -- A mesma saida nas duas opcoes equivale a nenhuma segunda.
  local second = secondOutputName ~= targetOutputName and secondOutputName or nil
  local none = { title = "Nenhuma", checked = second == nil, fn = function() chooseSecond(nil) end }
  table.insert(items, { title = "-" })
  table.insert(items, {
    title = "Se estiver desligada, usar: " .. (second or "nenhuma"),
    menu = addOutputs({ none }, second, targetOutputName, chooseSecond)
  })
  table.insert(items, { title = "Pausar a troca automática", checked = paused and not deadline,
    fn = function() setPause(not paused or deadline ~= nil) end })
  table.insert(items, { title = "Pausar por 1 hora", checked = deadline ~= nil, fn = pauseForHour })
  return items
end

if audioOutputMenu then
  audioOutputMenu:setMenu(outputMenu)
end
showState()

-- Ao carregar/recarregar o Hammerspoon.
scheduleResume()
forceOutputToTarget("hammerspoon carregado")

-- O audio do monitor pode aparecer depois da tela: troca uma vez, quando a saida escolhida chega.
-- Quando ela sai, troca uma vez para a segunda opcao.
lastWantedName = wantedName()
hs.audiodevice.watcher.setCallback(function(event)
  if event ~= "dev#" then
    return
  end
  local wanted = wantedName()
  if wanted and wanted ~= lastWantedName then
    forceOutputToTarget("saida conectada ou desligada")
  end
  lastWantedName = wanted
end)
hs.audiodevice.watcher.start()

local screenWatcher = hs.screen.watcher.new(function()
  forceOutputToTarget("mudanca de tela")
end)
screenWatcher:start()

-- Eventos de energia e sessao. O screensDidUnlock e o principal para desbloqueio.
local caffeinateWatcher = hs.caffeinate.watcher.new(function(event)
  local eventName = hs.caffeinate.watcher.eventToString and hs.caffeinate.watcher.eventToString(event) or tostring(event)
  hs.printf("Caffeinate: %s", eventName)

  if event == hs.caffeinate.watcher.screensDidUnlock
    or event == hs.caffeinate.watcher.sessionDidBecomeActive
    or event == hs.caffeinate.watcher.systemDidWake
    or event == hs.caffeinate.watcher.screensDidWake
  then
    if deadline then scheduleResume() else forceOutputToTarget(eventName) end
  end
end)
caffeinateWatcher:start()

-- Notificacao distribuida enviada pelo macOS quando a tela e desbloqueada.
-- Ajuda a capturar desbloqueios que nao passam pelo mesmo evento de sessao.
local unlockNotificationWatcher = hs.distributednotifications.new(function(notificationName)
  forceOutputToTarget(notificationName)
end, "com.apple.screenIsUnlocked")
unlockNotificationWatcher:start()
