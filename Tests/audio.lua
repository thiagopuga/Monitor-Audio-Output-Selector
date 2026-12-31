-- Simula apenas APIs usadas pela cópia de configuração.
local audioEvent, sets, stubborn = nil, 0, false
local timer, current, present, effects, notices = nil, nil, false, 0, 0
local device = {
  name = function() return "LG ULTRAWIDE" end,
  setDefaultOutputDevice = function(self)
    sets = sets + 1
    if not stubborn then current = self end
  end,
  setDefaultEffectDevice = function() effects = effects + 1 end
}
local function watcher()
  local obj = { screensDidUnlock = 1, systemDidWake = 2 }
  obj.new = function(callback)
    obj.fire = callback
    return {start = function() obj.started = true end}
  end
  return obj
end
local saved, menu, title = {}, nil, nil
local speaker = {
  name = function() return "Caixa Teste" end,
  setDefaultOutputDevice = function(self) current = self end
}
local speakerOn = true
local copy = {name = function() return "LG ULTRAWIDE (eqMac)" end}
local export = {name = function() return "eqMac Export " end}
hs = {
  settings = {
    get = function(key) return saved[key] end,
    set = function(key, value) saved[key] = value end
  },
  menubar = {new = function()
    return {
      setTitle = function(_, text) title = text end, setTooltip = function() end,
      setMenu = function(_, build) menu = build end
    }
  end},
  printf = function() end,
  alert = {show = function() notices = notices + 1 end},
  screen = {watcher = watcher()},
  caffeinate = {watcher = watcher()},
  distributednotifications = watcher(),
  audiodevice = {
    defaultOutputDevice = function() return current end,
    findOutputByName = function(name)
      if name == "Caixa Teste" then return speakerOn and speaker or nil end
      assert(name == "LG ULTRAWIDE")
      if present then return device end
    end,
    allOutputDevices = function()
      local list = {copy, export}
      if speakerOn then table.insert(list, 1, speaker) table.insert(list, 1, speaker) end
      if present then table.insert(list, 1, device) end
      return list
    end,
    watcher = {
      setCallback = function(callback) audioEvent = callback end,
      start = function() end
    }
  },
  timer = { doAfter = function(delay, callback)
    timer = {delay = delay, run = callback, stop = function(self) self.stopped = true end}
    return timer
  end }
}
dofile("bkp_init.lua")
assert(hs.screen.watcher.started and hs.caffeinate.watcher.started and hs.distributednotifications.started)
assert(timer.delay == 0.5)
local obsolete = timer
hs.screen.watcher.fire()
assert(obsolete.stopped)
-- Em outro monitor: confere uma vez, sem repetir, sem avisar e sem mexer no som.
local only = timer
only.run()
audioEvent("dev#")
audioEvent("dOut")
assert(timer == only and notices == 0 and sets == 0 and current == nil)
-- O monitor escolhido voltou: troca uma vez, e só na chegada.
present = true
obsolete.run()
assert(current == nil)
audioEvent("dev#")
assert(timer ~= only)
timer.run()
assert(current == device and effects == 1 and sets == 1 and timer.delay == 2)
local check = timer
check.run()
audioEvent("dev#")
assert(timer == check and sets == 1)
-- A cópia do eqMac vale como a mesma saída, então os dois não brigam.
current = copy
hs.caffeinate.watcher.fire(2)
timer.run()
assert(current == copy and sets == 1)
-- Se outro programa desfaz a troca, desiste após cinco tentativas e avisa uma vez.
current, stubborn = speaker, true
hs.distributednotifications.fire("com.apple.screenIsUnlocked")
for _ = 1, 6 do timer.run() end
assert(sets == 6 and notices == 1)
stubborn = false
hs.screen.watcher.fire()
timer.run()
assert(current == device)
-- A primeira linha diz a saída em uso, mesmo diferente da escolhida ou trocada pela cópia do eqMac.
for _, case in ipairs({{device, "LG ULTRAWIDE"}, {speaker, "Caixa Teste"}, {copy, "LG ULTRAWIDE"}, {nil, "nenhuma"}}) do
  current = case[1]
  assert(menu()[1].title == "Som agora: " .. case[2] and menu()[1].disabled and not menu()[1].checked)
end
current = device
-- Escolha pelo menu: marca, guarda, troca e continua valendo depois de recarregar.
local items = menu()
assert(#items == 9 and items[9].title == "Pausar por 1 hora" and not items[9].checked and items[6].title == "-" and not items[8].checked and title == "🔊" and items[4].title == "LG ULTRAWIDE" and items[4].checked and not items[5].checked)
items[5].fn()
timer.run()
assert(current == speaker)
assert(menu()[5].checked and not menu()[4].checked)
dofile("bkp_init.lua")
timer.run()
assert(current == speaker)
menu()[4].fn()
timer.run()
assert(current == device)
present = false
items = menu()
assert(items[#items - 4].title == "LG ULTRAWIDE (desconectado)" and items[#items - 4].checked)
-- Pausa: cancela a troca em andamento, ignora todos os eventos e mantém a escolha, mesmo depois de recarregar.
present, current = true, speaker
hs.screen.watcher.fire()
local pending = timer
menu()[8].fn()
assert(pending.stopped and title == "🔊⏸" and menu()[8].checked and menu()[4].checked)
pending.run()
dofile("bkp_init.lua")
present = false
audioEvent("dev#")
present = true
audioEvent("dev#")
hs.screen.watcher.fire()
hs.caffeinate.watcher.fire(2)
hs.distributednotifications.fire("com.apple.screenIsUnlocked")
assert(timer == pending and current == speaker and title == "🔊⏸" and menu()[4].checked and menu()[8].checked)
-- Na pausa, a escolha no menu troca o som na hora e a pausa continua.
menu()[4].fn()
timer.run()
assert(current == device and menu()[8].checked)
-- Ao sair da pausa, o som volta à saída escolhida.
current = speaker
menu()[8].fn()
timer.run()
assert(current == device and title == "🔊" and not menu()[8].checked)
present = false
for _, invalid in ipairs({"", 7, false}) do
  for key in pairs(saved) do saved[key] = invalid end
  dofile("bkp_init.lua")
  assert(menu()[5].title == "LG ULTRAWIDE (desconectado)")
end
-- Segunda opção: vale só com a escolhida desligada, e a troca acontece uma vez em cada mudança.
for key in pairs(saved) do saved[key] = nil end
present, speakerOn, current = false, true, nil
dofile("bkp_init.lua")
local function second() return menu()[#menu() - 2] end
timer.run()
assert(current == nil and second().title == "Se estiver desligada, usar: nenhuma" and second().menu[1].checked)
assert(#second().menu == 2 and second().menu[2].title == "Caixa Teste")
second().menu[2].fn()
timer.run()
assert(current == speaker and second().menu[2].checked and not second().menu[1].checked)
assert(second().title == "Se estiver desligada, usar: Caixa Teste")
dofile("bkp_init.lua")
local before = timer
before.run()
audioEvent("dev#")
assert(timer == before)
present = true
audioEvent("dev#")
timer.run()
assert(current == device)
timer.run()
present, current = false, nil
audioEvent("dev#")
timer.run()
assert(current == speaker)
timer.run()
-- Uma troca feita à mão no Mac continua valendo enquanto nada muda.
local other = {name = function() return "Fone Teste" end}
current = other
before = timer
audioEvent("dev#")
assert(timer == before and current == other)
-- As duas desligadas: nada é tentado nem avisado. A segunda aparece como desconectada.
speakerOn = false
audioEvent("dev#")
hs.screen.watcher.fire()
timer.run()
assert(current == other and notices == 1 and second().menu[2].title == "Caixa Teste (desconectado)")
-- Escolhida e segunda iguais equivalem a nenhuma segunda, e Nenhuma apaga a escolha.
speakerOn = true
menu()[4].fn()
assert(menu()[4].title == "Caixa Teste" and second().title == "Se estiver desligada, usar: nenhuma")
second().menu[1].fn()
assert(saved.segundaSaidaDeAudio == "")
-- Na pausa, a segunda opção não muda o som.
for key in pairs(saved) do saved[key] = nil end
saved.trocaDeSomPausada, saved.segundaSaidaDeAudio = true, "Caixa Teste"
before = timer
dofile("bkp_init.lua")
present = true
audioEvent("dev#")
present = false
audioEvent("dev#")
assert(timer == before and current == other)
-- Relógio fictício, inclusive durante o repouso.
local now = 10000
os.time = function() return now end
menu()[9].fn()
assert(timer.delay == 3600 and menu()[9].checked and not menu()[8].checked)
now = now + 3599
dofile("bkp_init.lua")
assert(timer.delay == 1 and title == "🔊⏸")
hs.screen.watcher.fire()
assert(timer.delay == 1 and current == other)
now = now + 1
timer.run()
assert(title == "🔊" and timer.delay == 0.5)
timer.run()
assert(current == speaker)
menu()[9].fn()
local cancelled = timer
menu()[9].fn()
assert(cancelled.stopped and title == "🔊")
menu()[9].fn()
present = true
now = now + 3700
hs.caffeinate.watcher.fire(2)
assert(title == "🔊" and timer.delay == 0.5)
timer.run()
assert(current == device)
menu()[9].fn()
local replaced = timer
menu()[8].fn()
now = now + 3600
replaced.run()
assert(replaced.stopped and menu()[8].checked and not menu()[9].checked)
print("OK • segunda opção, outro monitor, reconexão, eqMac, limite, cancelamento, retomada, escolha no menu e pausa")
