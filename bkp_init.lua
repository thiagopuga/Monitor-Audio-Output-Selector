local targetOutputName = "LG ULTRAWIDE"

local retryTimer = nil
local retryToken = 0

local function defaultOutputName()
  local device = hs.audiodevice.defaultOutputDevice()
  return device and device:name() or "nenhuma"
end

local function setOutputToLG(showAlert)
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

local function forceOutputToLG(reason)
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

    if setOutputToLG(isLastAttempt) or isLastAttempt then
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

-- Ao carregar/recarregar o Hammerspoon.
forceOutputToLG("hammerspoon carregado")

-- Quando monitor/HDMI/USB-C muda, o audio do monitor pode aparecer depois da tela.
local screenWatcher = hs.screen.watcher.new(function()
  forceOutputToLG("mudanca de tela")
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
    forceOutputToLG(eventName)
  end
end)
caffeinateWatcher:start()

-- Notificacao distribuida enviada pelo macOS quando a tela e desbloqueada.
-- Ajuda a capturar desbloqueios que nao passam pelo mesmo evento de sessao.
local unlockNotificationWatcher = hs.distributednotifications.new(function(notificationName)
  forceOutputToLG(notificationName)
end, "com.apple.screenIsUnlocked")
unlockNotificationWatcher:start()
