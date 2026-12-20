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
hs = {
  printf = function() end,
  alert = {show = function() notices = notices + 1 end},
  screen = {watcher = watcher()},
  caffeinate = {watcher = watcher()},
  distributednotifications = watcher(),
  audiodevice = {
    defaultOutputDevice = function() return current end,
    findOutputByName = function(name)
      assert(name == "LG ULTRAWIDE")
      if present then return device end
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
print("OK • reconexão, limite, cancelamento e retomada")
