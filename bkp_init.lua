-- A escolha feita no menu fica guardada no Hammerspoon. O nome abaixo vale enquanto nada foi escolhido.
local settingsKey = "saidaDeAudioEscolhida"
local initialOutputName = "LG ULTRAWIDE"

local function savedOutputName()
  local saved = hs.settings.get(settingsKey)
  return type(saved) == "string" and saved ~= "" and saved or initialOutputName
end

local targetOutputName = savedOutputName()

local retryTimer = nil
local retryToken = 0

local function defaultOutputName()
  local device = hs.audiodevice.defaultOutputDevice()
  return device and device:name() or "nenhuma"
end

local function setOutputToTarget(showAlert)
  local device = hs.audiodevice.findOutputByName(targetOutputName)

  if not device then
    hs.printf("Audio: '%s' nao encontrado. Saida atual: %s", targetOutputName, defaultOutputName())
    if showAlert then
      hs.alert.show("Audio '" .. targetOutputName .. "' nao encontrado")
    end
    return false
  end

  local before = defaultOutputName()
  device:setDefaultOutputDevice()

  if device.setDefaultEffectDevice then
    device:setDefaultEffectDevice()
  end

  local after = defaultOutputName()
  hs.printf("Audio: antes=%s, depois=%s, alvo=%s", before, after, targetOutputName)

  if after == targetOutputName then
    if showAlert and before ~= targetOutputName then
      hs.alert.show("Saida de audio: " .. targetOutputName)
    end
    return true
  end

  return false
end

local function forceOutputToTarget(reason)
  retryToken = retryToken + 1
  local token = retryToken
  local attempt = 0
  local maxAttempts = 20
  local intervalSeconds = 2

  if retryTimer then
    retryTimer:stop()
    retryTimer = nil
  end

  hs.printf("Audio: agendando troca para '%s'. Motivo: %s", targetOutputName, reason or "desconhecido")

  local function try()
    if token ~= retryToken then
      return
    end

    attempt = attempt + 1
    local isLastAttempt = attempt >= maxAttempts

    if setOutputToTarget(isLastAttempt) or isLastAttempt then
      if retryTimer then
        retryTimer:stop()
        retryTimer = nil
      end
      return
    end

    retryTimer = hs.timer.doAfter(intervalSeconds, try)
  end

  retryTimer = hs.timer.doAfter(0.5, try)
end

local function chooseOutput(name)
  targetOutputName = name
  hs.settings.set(settingsKey, name)
  forceOutputToTarget("escolha no menu")
end

-- Lista as saidas ligadas agora. A escolhida aparece mesmo desconectada.
local function outputMenu()
  local items = { { title = "Enviar o som para:", disabled = true } }
  local found = false
  local listed = {}

  for _, device in ipairs(hs.audiodevice.allOutputDevices()) do
    local name = device:name()
    if name and not listed[name] then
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
  return items
end

-- Global para nao ser descartado pela limpeza de memoria do Lua.
audioOutputMenu = hs.menubar.new()
if audioOutputMenu then
  audioOutputMenu:setTitle("🔊")
  audioOutputMenu:setTooltip("Escolher para onde vai o som")
  audioOutputMenu:setMenu(outputMenu)
end

-- Ao carregar/recarregar o Hammerspoon.
forceOutputToTarget("hammerspoon carregado")

-- Quando monitor/HDMI/USB-C muda, o audio do monitor pode aparecer depois da tela.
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
