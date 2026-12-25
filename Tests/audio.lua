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
local saved, menu = {}, nil
local speaker = {
  name = function() return "Caixa Teste" end,
  setDefaultOutputDevice = function(self) current = self end
}
local copy = {name = function() return "LG ULTRAWIDE (eqMac)" end}
local export = {name = function() return "eqMac Export " end}
hs = {
  settings = {
    get = function(key) return saved[key] end,
    set = function(key, value) saved[key] = value end
  },
  menubar = {new = function()
    return {
      setTitle = function() end, setTooltip = function() end,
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
      if name == "Caixa Teste" then return speaker end
      assert(name == "LG ULTRAWIDE")
      if present then return device end
    end,
    allOutputDevices = function()
      return present and {device, speaker, speaker, copy, export} or {speaker, copy, export}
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
-- Escolha pelo menu: marca, guarda, troca e continua valendo depois de recarregar.
local items = menu()
assert(#items == 3 and items[2].title == "LG ULTRAWIDE" and items[2].checked and not items[3].checked)
items[3].fn()
timer.run()
assert(current == speaker)
assert(menu()[3].checked and not menu()[2].checked)
dofile("bkp_init.lua")
timer.run()
assert(current == speaker)
menu()[2].fn()
timer.run()
assert(current == device)
present = false
items = menu()
assert(items[#items].title == "LG ULTRAWIDE (desconectado)" and items[#items].checked)
for _, invalid in ipairs({"", 7, false}) do
  for key in pairs(saved) do saved[key] = invalid end
  dofile("bkp_init.lua")
  assert(menu()[3].title == "LG ULTRAWIDE (desconectado)")
end
print("OK • outro monitor, reconexão, eqMac, limite, cancelamento, retomada e escolha no menu")
