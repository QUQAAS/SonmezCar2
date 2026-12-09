namespace SonmezCarSwitchPlugin;

internal static class ScriptSource
{
    public const string Lua = """
local cfg = ac.configValues({ serverName = '', hiddenModels = '' })
ac.log('SonmezCarSwitch: sunucu scripti yuklendi')

-- DİKKAT: bu yapı Sönmez Araç Seçici uygulamasındakiyle birebir aynı olmalı
local bridge = nil
pcall(function()
  bridge = ac.connect({
    ac.StructItem.key('sonmezCarSwitchBridge1'),
    ready = ac.StructItem.int(),
    counter = ac.StructItem.int(),
    carID = ac.StructItem.string(64),
    serverName = ac.StructItem.string(96),
    hidden = ac.StructItem.string(1500),
  }, true)
end)

if bridge then
  pcall(function()
    bridge.serverName = tostring(cfg.serverName or '')
    bridge.hidden = tostring(cfg.hiddenModels or '')
    bridge.ready = 1
  end)
end

local function switchTo(id)
  id = tostring(id or '')
  if id ~= '' and id ~= ac.getCarID(0) then
    ac.log('SonmezCarSwitch: reconnectTo ' .. id)
    ac.reconnectTo({ carID = id })
  end
end

local function announce()
  ac.broadcastSharedEvent('sonmezCarSwitch.status', {
    serverName = tostring(cfg.serverName or ''),
    hidden = tostring(cfg.hiddenModels or ''),
  })
end

ac.onSharedEvent('sonmezCarSwitch.request', function(data)
  if type(data) == 'table' then switchTo(data.carID) end
end)
ac.onSharedEvent('sonmezCarSwitch.hello', announce)

local last = bridge and bridge.counter or 0
local timer = 0
function script.update(dt)
  timer = timer - dt
  if timer <= 0 then timer = 2; announce() end
  if bridge and bridge.counter ~= last then
    last = bridge.counter
    switchTo(bridge.carID)
  end
end
""";
}
