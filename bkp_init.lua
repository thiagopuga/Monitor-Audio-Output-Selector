-- A escolha feita no menu fica guardada no Hammerspoon. O nome abaixo vale enquanto nada foi escolhido.
local settingsKey = "saidaDeAudioEscolhida"
local initialOutputName = "LG ULTRAWIDE"

local function savedOutputName()
  local saved = hs.settings.get(settingsKey)
  return type(saved) == "string" and saved ~= "" and saved or initialOutputName
end

local targetOutputName = savedOutputName()

-- A pausa tambem fica guardada e nao muda a saida escolhida.
local pausedKey = "trocaDeSomPausada"
local paused = hs.settings.get(pausedKey) == true

local eqMacSuffix = " (eqMac)"
local retryTimer = nil
local retryToken = 0
local targetWasPresent = false

local function defaultOutputName()
  local device = hs.audiodevice.defaultOutputDevice()
  return device and device:name() or "nenhuma"
end

-- O eqMac troca a saida escolhida por uma copia dele, com o mesmo nome e um sufixo. Vale como a mesma saida.
local function isTarget(name)
  return name == targetOutputName or name == targetOutputName .. eqMacSuffix
end

local function targetDevice()
  return hs.audiodevice.findOutputByName(targetOutputName)
end

local function stopRetry()
  retryToken = retryToken + 1
  if retryTimer then
    retryTimer:stop()
    retryTimer = nil
  end
end

-- Sem a saida escolhida ligada, nao tenta nem avisa: o som fica onde esta.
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

    local device = targetDevice()
    if not device then
      hs.printf("Audio: '%s' desconectado. Nada a fazer. Saida atual: %s", targetOutputName, defaultOutputName())
      return
    end
    local before = defaultOutputName()
    if isTarget(before) then
      return
    end
    attempt = attempt + 1
    if attempt > maxAttempts then
      hs.alert.show("Nao consegui enviar o som para " .. targetOutputName)
      return
    end

    device:setDefaultOutputDevice()
    if device.setDefaultEffectDevice then
      device:setDefaultEffectDevice()
    end
    hs.printf("Audio: antes=%s, depois=%s, alvo=%s, motivo=%s", before, defaultOutputName(), targetOutputName,
      reason or "desconhecido")
    -- Confere de novo depois, porque outro programa pode desfazer a troca.
    retryTimer = hs.timer.doAfter(intervalSeconds, try)
  end

  retryTimer = hs.timer.doAfter(0.5, try)
end

local function chooseOutput(name)
  targetOutputName = name
  hs.settings.set(settingsKey, name)
  targetWasPresent = targetDevice() ~= nil
  forceOutputToTarget("escolha no menu", true)
end

-- Global para nao ser descartado pela limpeza de memoria do Lua.
audioOutputMenu = hs.menubar.new()

local function showState()
  if audioOutputMenu then
    audioOutputMenu:setTitle(paused and "🔊⏸" or "🔊")
    audioOutputMenu:setTooltip(paused and "Troca automatica de som pausada" or "Escolher para onde vai o som")
  end
end

local function togglePause()
  paused = not paused
  hs.settings.set(pausedKey, paused)
  showState()
  if paused then
    stopRetry()
  else
    forceOutputToTarget("fim da pausa")
  end
end

-- Lista as saidas ligadas agora. A escolhida aparece mesmo desconectada.
local function outputMenu()
  local items = { { title = "Enviar o som para:", disabled = true } }
  local found = false
  local listed = {}

  for _, device in ipairs(hs.audiodevice.allOutputDevices()) do
    local name = device:name()
    local fromEqMac = name and (name:sub(-#eqMacSuffix) == eqMacSuffix or name:sub(1, 12) == "eqMac Export")
    if name and not fromEqMac and not listed[name] then
      listed[name] = true
      found = found or name == targetOutputName
      table.insert(items, {
        title = name,
        checked = name == targetOutputName,
        fn = function() chooseOutput(name) end
      })
    end
  end

  if not found then
    table.insert(items, { title = targetOutputName .. " (desconectado)", checked = true, disabled = true })
  end
  table.insert(items, { title = "-" })
  table.insert(items, { title = "Pausar a troca automática", checked = paused, fn = togglePause })
  return items
end

if audioOutputMenu then
  audioOutputMenu:setMenu(outputMenu)
end
showState()

-- Ao carregar/recarregar o Hammerspoon.
forceOutputToTarget("hammerspoon carregado")

-- O audio do monitor pode aparecer depois da tela: troca uma vez, quando a saida escolhida chega.
targetWasPresent = targetDevice() ~= nil
hs.audiodevice.watcher.setCallback(function(event)
  if event ~= "dev#" then
    return
  end
  local present = targetDevice() ~= nil
  if present and not targetWasPresent then
    forceOutputToTarget("saida conectada")
  end
  targetWasPresent = present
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
    forceOutputToTarget(eventName)
  end
end)
caffeinateWatcher:start()

-- Notificacao distribuida enviada pelo macOS quando a tela e desbloqueada.
-- Ajuda a capturar desbloqueios que nao passam pelo mesmo evento de sessao.
local unlockNotificationWatcher = hs.distributednotifications.new(function(notificationName)
  forceOutputToTarget(notificationName)
end, "com.apple.screenIsUnlocked")
unlockNotificationWatcher:start()
