-- Simula apenas APIs usadas pela cópia de configuração.
local timer, current, present, effects, notices = nil, nil, false, 0, 0
local device = {
  name = function() return "LG ULTRAWIDE" end,
  setDefaultOutputDevice = function(self) current = self end,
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
      return present and {device, speaker, speaker} or {speaker}
    end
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
for i = 1, 20 do
  assert(not timer.stopped)
  timer.run()
  if i < 20 then assert(notices == 0 and timer.delay == 2) end
end
assert(timer.stopped and notices == 1 and current == nil)
present = true
obsolete.run()
assert(current == nil)
hs.caffeinate.watcher.fire(2)
timer.run()
assert(timer.stopped and current == device and effects == 1)
hs.distributednotifications.fire("com.apple.screenIsUnlocked")
timer.run()
assert(timer.stopped and effects == 2 and notices == 1)
-- Escolha pelo menu: marca, guarda, troca e continua valendo depois de recarregar.
local items = menu()
assert(#items == 3 and items[2].title == "LG ULTRAWIDE" and items[2].checked and not items[3].checked)
items[3].fn()
timer.run()
assert(current == speaker and timer.stopped)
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
print("OK • reconexão, limite, cancelamento, retomada e escolha no menu")
