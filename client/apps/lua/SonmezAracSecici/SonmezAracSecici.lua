-- Sönmez Araç Seçici v1.0 | CSP Lua uygulaması
-- Sunucunun ENTRY LİSTESİNDEKİ araçları kartlar halinde gösterir; seçilen araca geçiş yapar.
-- Kurulum: "apps" klasörünü assettocorsa ana klasörüne kopyala -> assettocorsa/apps/lua/SonmezAracSecici/
-- Tema: Sönmez Modifiye ile aynı. Custom Shaders Patch gerekli.

local VERSION = '1.2'
local DIR = (type(__dirname) == 'string') and __dirname or ''
local LOGO = DIR .. '/logo.png'
local ICON = DIR .. '/icon.png'

local C = {
  red     = rgbm(0.80, 0.07, 0.08, 1),
  redHot  = rgbm(1.00, 0.24, 0.16, 1),
  white   = rgbm(0.96, 0.96, 0.96, 1),
  muted   = rgbm(0.64, 0.60, 0.61, 1),
  green   = rgbm(0.30, 0.90, 0.40, 1),
  amber   = rgbm(1.00, 0.75, 0.20, 1),
  danger  = rgbm(1.00, 0.30, 0.30, 1),
}

local H = {}

-- ============================================================ tema yardımcıları (Sönmez Modifiye ile aynı)

local function styleColorId(name)
  local ok, v = pcall(function() return ui.StyleColor[name] end)
  if ok then return v end
  return nil
end

local function pushCols(list)
  local n = 0
  for _, e in ipairs(list) do
    local id = styleColorId(e[1])
    if id ~= nil then
      local ok = pcall(ui.pushStyleColor, id, e[2])
      if ok then n = n + 1 end
    end
  end
  return n
end

local themeColors = {
  { 'Button',           rgbm(0.17, 0.10, 0.11, 1) },
  { 'ButtonHovered',    rgbm(0.55, 0.08, 0.09, 1) },
  { 'ButtonActive',     rgbm(0.90, 0.16, 0.13, 1) },
  { 'FrameBg',          rgbm(0.12, 0.09, 0.10, 1) },
  { 'FrameBgHovered',   rgbm(0.22, 0.10, 0.11, 1) },
  { 'FrameBgActive',    rgbm(0.30, 0.11, 0.12, 1) },
  { 'SliderGrab',       rgbm(0.92, 0.18, 0.14, 1) },
  { 'SliderGrabActive', rgbm(1.00, 0.38, 0.28, 1) },
  { 'CheckMark',        rgbm(1.00, 0.30, 0.22, 1) },
  { 'Header',           rgbm(0.45, 0.07, 0.08, 1) },
  { 'HeaderHovered',    rgbm(0.62, 0.09, 0.10, 1) },
  { 'HeaderActive',     rgbm(0.80, 0.13, 0.12, 1) },
  { 'Separator',        rgbm(0.45, 0.06, 0.07, 0.9) },
  { 'ScrollbarBg',      rgbm(0.05, 0.03, 0.035, 0.6) },
  { 'ScrollbarGrab',    rgbm(0.55, 0.08, 0.09, 1) },
  { 'ScrollbarGrabHovered', rgbm(0.85, 0.15, 0.12, 1) },
  { 'ScrollbarGrabActive',  rgbm(1.00, 0.30, 0.22, 1) },
}

local pushedColors, pushedVars = 0, 0

function H.push()
  pushedColors, pushedVars = pushCols(themeColors), 0
  local function var(name, v)
    local ok, id = pcall(function() return ui.StyleVar[name] end)
    if ok and id ~= nil then
      local ok2 = pcall(ui.pushStyleVar, id, v)
      if ok2 then pushedVars = pushedVars + 1 end
    end
  end
  var('FrameRounding', 6)
  var('GrabRounding', 6)
  var('ItemSpacing', vec2(8, 7))
  var('FramePadding', vec2(8, 5))
end

function H.pop()
  if pushedColors > 0 then ui.popStyleColor(pushedColors) end
  if pushedVars > 0 then ui.popStyleVar(pushedVars) end
  pushedColors, pushedVars = 0, 0
end

function H.avail()
  local ok, v = pcall(ui.availableSpaceX)
  if ok and type(v) == 'number' and v > 80 then return v end
  return ui.windowSize().x - 24
end

function H.availY()
  local ok, v = pcall(ui.availableSpaceY)
  if ok and type(v) == 'number' and v > 60 then return v end
  return ui.windowSize().y - 20
end

function H.wflag(...)
  local f = 0
  for _, n in ipairs({ ... }) do
    local ok, v = pcall(function() return ui.WindowFlags[n] end)
    if ok and type(v) == 'number' then f = bit.bor(f, v) end
  end
  return f
end

local italicFont = nil
local function getItalic()
  if italicFont == nil then
    local ok, f = pcall(function()
      local ft = ui.DWriteFont('Segoe UI', '')
      ft = ft:weight(ui.DWriteFont.Weight.Black)
      ft = ft:style(ui.DWriteFont.Style.Italic)
      return ft
    end)
    italicFont = (ok and f) or false
  end
  return italicFont
end

local function dtext(str, size, x, y, col, bold, italic)
  local pushed = false
  if italic then
    local f = getItalic()
    if f then pushed = pcall(ui.pushDWriteFont, f) end
  end
  local ok = pcall(function()
    if bold and not pushed then
      ui.dwriteDrawText(str, size, vec2(x - 0.5, y), col)
      ui.dwriteDrawText(str, size, vec2(x + 0.5, y), col)
    end
    ui.dwriteDrawText(str, size, vec2(x, y), col)
  end)
  if pushed then pcall(ui.popDWriteFont) end
  if not ok then ui.drawText(str, vec2(x, y), col) end
end

local function dwidth(str, size)
  local ok, v = pcall(ui.measureDWriteText, str, size)
  if ok and v then return v.x end
  return #str * size * 0.55
end

local function fitSize(label, size, maxW)
  local w = dwidth(label, size)
  if w > maxW then size = math.max(9, size * maxW / w) end
  return size
end

-- Kısaltılmış yazı (sığmazsa sonuna ... koyar)
local function ellipsize(str, size, maxW)
  if dwidth(str, size) <= maxW then return str end
  local s = str
  while #s > 1 and dwidth(s .. '...', size) > maxW do
    s = s:sub(1, #s - 1)
  end
  return s .. '...'
end

-- Düğme zemini: seçiliyse kırmızı parlayan, değilse siyah (Sönmez Modifiye düğme stili)
local function drawBtnBg(p, p2, selected, hov, rr)
  if selected then
    pcall(function()
      ui.drawRectFilled(vec2(p.x - 3, p.y - 3), vec2(p2.x + 3, p2.y + 3), rgbm(1, 0.12, 0.08, 0.12), rr + 3)
      ui.drawRectFilled(vec2(p.x - 1, p.y - 1), vec2(p2.x + 1, p2.y + 1), rgbm(1, 0.15, 0.10, 0.22), rr + 1)
    end)
    ui.drawRectFilled(p, p2, hov and rgbm(0.78, 0.07, 0.08, 1) or rgbm(0.66, 0.05, 0.06, 1), rr)
    pcall(function() ui.drawRectFilled(vec2(p.x + 2, p.y + 2), vec2(p2.x - 2, p.y + (p2.y - p.y) * 0.45), rgbm(1, 0.35, 0.28, 0.12), rr - 2) end)
    ui.drawRect(p, p2, C.redHot, rr, ui.CornerFlags.All, 1.6)
  else
    ui.drawRectFilled(p, p2, hov and rgbm(0.17, 0.07, 0.08, 1) or rgbm(0.06, 0.06, 0.07, 1), rr)
    ui.drawRect(p, p2, hov and rgbm(0.80, 0.14, 0.14, 1) or rgbm(0.30, 0.28, 0.30, 1), rr, ui.CornerFlags.All, 1.2)
  end
end

-- Düğme (selected=true kırmızı, değilse siyah)
function H.btn(id, label, w, h, selected, textSize)
  local p = ui.getCursor()
  local clicked = ui.invisibleButton('btn' .. id, vec2(w, h))
  local hov = ui.itemHovered()
  local p2 = vec2(p.x + w, p.y + h)
  local rr = math.min(10, h * 0.32)
  drawBtnBg(p, p2, selected, hov, rr)
  local size = fitSize(label, textSize or 14, w - 14)
  dtext(label, size, p.x + (w - dwidth(label, size)) * 0.5, p.y + (h - size * 1.25) * 0.5, C.white, true)
  return clicked
end

-- Üst başlık (logo + "SÖNMEZ GAME WORLD" + parlayan "ARAÇ SEÇİMİ")
function H.title(mw)
  local p = ui.getCursor()
  local h = 74
  pcall(function()
    for k = 0, 5 do
      local x = p.x + mw - 270 + k * 34
      local wd = 10 + (k % 3) * 6
      local al = math.min(0.62, 0.16 + 0.09 * k)
      local q1, q2, q3, q4 = vec2(x + 42 + wd, p.y + 2), vec2(x + 42, p.y + 2), vec2(x + 2, p.y + h - 8), vec2(x + 2 + wd, p.y + h - 8)
      ui.drawQuadFilled(vec2(q1.x + 6, q1.y), vec2(q2.x - 6, q2.y), vec2(q3.x - 6, q3.y), vec2(q4.x + 6, q4.y), rgbm(1, 0.06, 0.04, al * 0.22))
      ui.drawQuadFilled(q1, q2, q3, q4, rgbm(0.95, 0.08, 0.06, al))
      ui.drawLine(q2, q3, rgbm(1, 0.35, 0.25, math.min(0.9, al + 0.2)), 1.4)
    end
  end)
  local lh = 66
  local lw = math.floor(lh * 0.75)
  pcall(function() ui.drawImage(LOGO, vec2(p.x + 4, p.y + 2), vec2(p.x + 4 + lw, p.y + 2 + lh)) end)
  local ox = lw + 14
  dtext('SÖNMEZ GAME WORLD', 24, p.x + ox, p.y, C.white, true, true)
  local tx, ty = p.x + ox, p.y + 24
  pcall(function()
    local glow = rgbm(1, 0.10, 0.06, 0.10)
    for r = 2, 6, 2 do
      for _, o in ipairs({ { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r }, { r, r }, { -r, -r }, { r, -r }, { -r, r } }) do
        dtext('ARAÇ SEÇİMİ', 36, tx + o[1], ty + o[2], glow, false, true)
      end
    end
  end)
  dtext('ARAÇ SEÇİMİ', 36, tx, ty, C.redHot, true, true)
  ui.dummy(vec2(mw, h))
end

-- Alt durum çubuğu: solda mesaj, sağda POWERED BY SÖNMEZ GROUP
function H.status(mw, msg, kind)
  local h = 38
  local p = ui.getCursor()
  local p2 = vec2(p.x + mw, p.y + h)
  ui.drawRectFilled(p, p2, rgbm(0.06, 0.03, 0.035, 1), 12)
  ui.drawRect(p, p2, rgbm(0.85, 0.10, 0.10, 0.85), 12, ui.CornerFlags.All, 1.5)
  local dot = (kind == 'err') and rgbm(1, 0.55, 0.10, 1) or rgbm(0.85, 0.08, 0.08, 1)
  ui.drawCircleFilled(vec2(p.x + 26, p.y + h * 0.5), 12, dot, 24)
  dtext((kind == 'err') and '!' or 'i', 16, p.x + 23.5, p.y + (h - 20) * 0.5, C.white, true)
  ui.drawLine(vec2(p.x + 48, p.y + 8), vec2(p.x + 48, p2.y - 8), rgbm(1, 1, 1, 0.2), 1)
  local a, b = 'POWERED BY', 'SÖNMEZ GROUP'
  local function iw(str, size)
    local f = getItalic()
    local pushed = f and pcall(ui.pushDWriteFont, f)
    local w = dwidth(str, size)
    if pushed then pcall(ui.popDWriteFont) end
    return w + 2
  end
  local wa, wb = iw(a, 15), iw(b, 15)
  local gap = 10
  local x = p2.x - 20 - wa - gap - wb
  local maxMsg = math.max(80, x - (p.x + 58) - 16)
  dtext(ellipsize(msg or '', 13, maxMsg), 13, p.x + 58, p.y + (h - 17) * 0.5, (kind == 'err') and C.amber or C.white, false)
  if x > p.x + 340 then
    dtext(a, 15, x, p.y + (h - 19) * 0.5, C.white, true, true)
    dtext(b, 15, x + wa + gap, p.y + (h - 19) * 0.5, C.redHot, true, true)
  end
  ui.dummy(vec2(mw, h))
end

-- ============================================================ araç verisi (entry list)

-- Sunucudaki küçük eklenti (SonmezCarSwitchPlugin) ile ortak veri: araç değiştirme isteği,
-- trafik araç modelleri ve sunucu adı buradan gelir.
local bridge = nil
do
  local ok, b = pcall(function()
    return ac.connect({
      ac.StructItem.key('sonmezCarSwitchBridge1'),
      ready = ac.StructItem.int(),
      counter = ac.StructItem.int(),
      carID = ac.StructItem.string(64),
      serverName = ac.StructItem.string(96),
      hidden = ac.StructItem.string(1500),
    }, true)
  end)
  if ok then bridge = b else ac.log('SonmezAracSecici kopru HATA: ' .. tostring(b)) end
end

-- Yedek yol: sunucu scripti paylaşımlı olay (shared event) ile de haber verir; ac.connect köprüsü
-- çalışmazsa bu yol devreye girer.
local evReady, evName, evHidden = false, '', ''
pcall(function()
  ac.onSharedEvent('sonmezCarSwitch.status', function(data)
    if type(data) ~= 'table' then return end
    evReady = true
    evName = tostring(data.serverName or '')
    evHidden = tostring(data.hidden or '')
  end)
end)
pcall(function() ac.broadcastSharedEvent('sonmezCarSwitch.hello', { t = os.clock() }) end)

-- Trafik araçlarını elle de gizlemek istersen buraya araç klasörü adından bir parça ekle
local HIDE_PATTERNS = { 'traffic' }

local hiddenSet, hiddenRaw = {}, nil
local function updateHidden()
  local raw = ''
  if bridge then pcall(function() raw = tostring(bridge.hidden or '') end) end
  if raw == '' then raw = evHidden end
  if raw ~= hiddenRaw then
    hiddenRaw = raw
    hiddenSet = {}
    for id in raw:gmatch('[^,]+') do hiddenSet[id:lower()] = true end
  end
end

local function isHiddenCar(id)
  local l = id:lower()
  if hiddenSet[l] then return true end
  for _, pt in ipairs(HIDE_PATTERNS) do
    if l:find(pt, 1, true) then return true end
  end
  return false
end

local function serverInfo()
  local name = ''
  if bridge then pcall(function() name = tostring(bridge.serverName or '') end) end
  if name == '' then name = evName end
  if name == '' then pcall(function() name = tostring(ac.getServerName() or '') end) end
  local ip, port, track = '', nil, ''
  pcall(function() ip = tostring(ac.getServerIP() or '') end)
  pcall(function() port = ac.getServerPortTCP() end)
  if not port or port == 0 then pcall(function() port = ac.getServerPortHTTP() end) end
  pcall(function() track = tostring(ac.getTrackName() or '') end)
  return name, ip, port, track
end

local CARS = {}          -- liste (benzersiz araç modelleri, entry list sırasıyla)
local specCache = {}
local ownId = ''
local slotInfo = ''      -- durum çubuğu için kısa özet
local online, totalSlots = nil, 0
local loggedEntries = false

local function carsFolder()
  local ok, f = pcall(function() return ac.getFolder(ac.FolderID.ContentCars) end)
  if ok and f then return f end
  return nil
end

local function num(s)
  if not s then return nil end
  local n = tostring(s):match('[%d%.]+')
  return n and tonumber(n) or nil
end

-- content/cars/<id>/ui/ui_car.json içinden güç, hız, ivme, ağırlık
local function loadSpecs(id)
  if specCache[id] ~= nil then return specCache[id] end
  local sp = { }
  local root = carsFolder()
  if root then
    local ok, txt = pcall(io.load, root .. '/' .. id .. '/ui/ui_car.json')
    if ok and type(txt) == 'string' then
      local function field(k) return txt:match('"' .. k .. '"%s*:%s*"([^"]*)"') end
      sp.bhp = num(field('bhp'))
      sp.topspeed = num(field('topspeed'))
      sp.acc = num(field('acceleration'))
      sp.weight = num(field('weight'))
      sp.uiName = field('name')
      sp.uiBrand = field('brand')
    end
  end
  specCache[id] = sp
  return sp
end

local function refreshCars()
  local ok, err = pcall(function()
    local sim = ac.getSim()
    local n = sim.carsCount or 1
    local get = ac.getCar
    local useSlot = false
    pcall(function() useSlot = (type(ac.getCar.serverSlot) == 'function') end)
    updateHidden()
    local byId, list = {}, {}
    local conCount, anyKnown, total = 0, false, 0
    for i = 0, n - 1 do
      local c
      if useSlot then c = ac.getCar.serverSlot(i) else c = get(i) end
      if c then
        local okc, id = pcall(function() return c:id() end)
        if okc and id and id ~= '' and not loggedEntries then
          local dn = ''
          pcall(function() dn = c:driverName() end)
          ac.log('SonmezAracSecici ENTRY ' .. i .. ': ' .. id .. ' | ' .. tostring(dn) .. (isHiddenCar(id) and ' | GIZLI' or ''))
        end
        if okc and id and id ~= '' and not isHiddenCar(id) then
          total = total + 1
          local e = byId[id]
          if not e then
            local name, brand, skin = id, '', ''
            pcall(function() name = c:name() end)
            pcall(function() brand = c:brand() end)
            pcall(function() skin = c:skin() end)
            e = { id = id, name = name, brand = brand, skin = skin, slots = 0, free = 0, known = true }
            byId[id] = e
            list[#list + 1] = e
          end
          e.slots = e.slots + 1
          local conn = nil
          pcall(function() conn = c.isConnected end)
          if conn == false then e.free = e.free + 1 end
          if conn == nil then e.known = false else anyKnown = true end
          if conn == true then conCount = conCount + 1 end
        end
      end
    end
    ownId = ''
    pcall(function() ownId = ac.getCar(0):id() end)
    CARS = list
    loggedEntries = true
    online, totalSlots = (anyKnown and conCount or nil), total
    slotInfo = tostring(#list) .. ' ARAÇ · ' .. tostring(total) .. ' SLOT'
  end)
  if not ok then ac.log('SonmezAracSecici liste HATA: ' .. tostring(err)) end
end

local function previewPath(car)
  local root = carsFolder()
  if not root then return nil end
  return root .. '/' .. car.id .. '/skins/' .. car.skin .. '/preview.jpg'
end

-- Resmi yuvarlak üst köşelerle çiz (olmazsa düz çiz)
local function drawPreview(car, a, b, rounding)
  local pth = previewPath(car)
  ui.drawRectFilled(a, b, rgbm(0.03, 0.02, 0.025, 1), rounding)
  if not pth then return end
  local ok = pcall(function()
    ui.drawImageRounded(pth, a, b, rgbm(1, 1, 1, 1), vec2(0, 0), vec2(1, 1), rounding, ui.CornerFlags.Top)
  end)
  if not ok then pcall(function() ui.drawImage(pth, a, b) end) end
end
local SMX = { open = true, min = false, x = nil, y = nil, fsSeen = false, t0 = os.clock(), logged = false }

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

function SMX.screen()
  local ok, v = pcall(function() return ac.getUI().windowSize end)
  if ok and v and v.x and v.x > 100 then return v end
  return vec2(1920, 1080)
end

function SMX.mouseDelta()
  local ok, v = pcall(ui.mouseDelta)
  if ok and v then return v end
  local ok2, v2 = pcall(function() return ac.getUI().mouseDelta end)
  if ok2 and v2 then return v2 end
  return vec2(0, 0)
end

-- transparentWindow imzası sürüme göre değişebilir: sırayla dene
function SMX.window(id, pos, size, fn)
  local entered = false
  local function wrapped() entered = true; fn() end
  local variants = {
    function() ui.transparentWindow(id, pos, size, true, true, wrapped) end,
    function() ui.transparentWindow(id, pos, size, true, wrapped) end,
    function() ui.transparentWindow(id, pos, size, wrapped) end,
  }
  local start = SMX.variant or 1
  for k = start, #variants do
    local ok = pcall(variants[k])
    if ok or entered then SMX.variant = k; return end
  end
end

function SMX.winBtn(id, p, kind)
  ui.setCursor(p)
  local clicked = ui.invisibleButton(id, vec2(46, 38))
  local hov = ui.itemHovered()
  local b = vec2(p.x + 46, p.y + 38)
  ui.drawRectFilled(p, b, hov and rgbm(0.40, 0.06, 0.07, 1) or rgbm(0.09, 0.05, 0.055, 1), 8)
  ui.drawRect(p, b, rgbm(0.50, 0.40, 0.42, 1), 8, ui.CornerFlags.All, 1.4)
  local cx, cy = p.x + 23, p.y + 19
  if kind == 'min' then
    ui.drawLine(vec2(cx - 8, cy), vec2(cx + 8, cy), C.redHot, 3.5)
  elseif kind == 'max' then
    ui.drawRect(vec2(cx - 7, cy - 7), vec2(cx + 7, cy + 7), C.redHot, 2, ui.CornerFlags.All, 2.5)
  else
    ui.drawLine(vec2(cx - 7, cy - 7), vec2(cx + 7, cy + 7), C.redHot, 3.5)
    ui.drawLine(vec2(cx - 7, cy + 7), vec2(cx + 7, cy - 7), C.redHot, 3.5)
  end
  return clicked
end

function SMX.frame(p, w, h)
  local p2 = vec2(p.x + w, p.y + h)
  pcall(function()
    ui.drawRectFilled(vec2(p.x - 5, p.y - 5), vec2(p2.x + 5, p2.y + 5), rgbm(1, 0.08, 0.05, 0.10), 26)
    ui.drawRectFilled(vec2(p.x - 2, p.y - 2), vec2(p2.x + 2, p2.y + 2), rgbm(1, 0.12, 0.08, 0.18), 24)
  end)
  ui.drawRectFilled(p, p2, rgbm(0.022, 0.010, 0.013, 0.97), 22)
  pcall(function()
    for k = 0, 4 do
      local x = p2.x - 190 + k * 30
      ui.drawQuadFilled(vec2(x + 70, p.y + 4), vec2(x + 84, p.y + 4), vec2(x + 24, p.y + 90), vec2(x + 10, p.y + 90),
        rgbm(0.95, 0.10, 0.08, 0.05 + 0.03 * k))
    end
  end)
  ui.drawRect(p, p2, rgbm(1, 0.20, 0.12, 0.95), 22, ui.CornerFlags.All, 2.5)
end


-- v1.39: köşelerde parlayan kırmızı neon, çapraz çizgiler ve kayan yıldızlar (fotoğraftaki tasarım)
function SMX.fx(p, w, h)
  local t = os.clock()
  local p2 = vec2(p.x + w, p.y + h)
  local R = 22
  -- 1) köşe çapraz çizgi demetleri
  pcall(function()
    local function stripes(cx, cy, sx, sy, n)
      for k = 0, n - 1 do
        local d1 = 34 + k * 15
        local d2 = d1 + 6 + (k % 2) * 5
        local a = 0.60 - k * 0.09
        local A1, A2 = vec2(cx + sx * d1, cy), vec2(cx + sx * d2, cy)
        local B2, B1 = vec2(cx, cy + sy * d2), vec2(cx, cy + sy * d1)
        ui.drawQuadFilled(vec2(A1.x - sx * 3, A1.y), vec2(A2.x + sx * 3, A2.y), vec2(B2.x, B2.y + sy * 3), vec2(B1.x, B1.y - sy * 3), rgbm(1, 0.06, 0.04, a * 0.18))
        ui.drawQuadFilled(A1, A2, B2, B1, rgbm(0.95, 0.08, 0.06, a * 0.55))
        ui.drawLine(A1, B1, rgbm(1, 0.40, 0.30, a), 1.3)
      end
    end
    stripes(p.x, p2.y, 1, -1, 5)
    stripes(p2.x, p2.y, -1, -1, 5)
    stripes(p.x, p.y, 1, 1, 3)
  end)
  -- 2) köşe parlama braketleri (kenarda yumuşak ışıma + parlak çizgi)
  pcall(function()
    local L = 56
    local function bracket(cx, cy, sx, sy)
      local layers = { { 9, 0.07 }, { 6, 0.14 }, { 3.6, 0.40 }, { 1.8, 1.0 } }
      for _, ly in ipairs(layers) do
        local col = (ly[2] >= 1) and rgbm(1, 0.55, 0.45, 1) or rgbm(1, 0.10, 0.06, ly[2])
        ui.drawLine(vec2(cx + sx * R, cy), vec2(cx + sx * (R + L), cy), col, ly[1])
        ui.drawLine(vec2(cx, cy + sy * R), vec2(cx, cy + sy * (R + L)), col, ly[1])
        pcall(function()
          local a0 = (sx > 0 and sy > 0) and math.pi or (sx < 0 and sy > 0) and (math.pi * 1.5) or (sx > 0 and sy < 0) and (math.pi * 0.5) or 0
          ui.pathClear()
          ui.pathArcTo(vec2(cx + sx * R, cy + sy * R), R, a0, a0 + math.pi * 0.5, 12)
          ui.pathStroke(col, false, ly[1])
        end)
      end
    end
    bracket(p.x, p.y, 1, 1)
    bracket(p2.x, p.y, -1, 1)
    bracket(p.x, p2.y, 1, -1)
    bracket(p2.x, p2.y, -1, -1)
  end)
  -- 3) her kenarın ortasında SABİT kuyruklu kırmızı ışık çizgisi (kayan yıldız görünümlü, hareket etmez)
  pcall(function()
    local function comet(hx, hy, dx, dy, len)
      -- (hx,hy) parlak baş, (dx,dy) kuyruğun yönü
      for i = 0, 13 do
        local f0, f1 = i / 14, (i + 1) / 14
        local a = (1 - f0) ^ 1.7
        local q0 = vec2(hx + dx * len * f0, hy + dy * len * f0)
        local q1 = vec2(hx + dx * len * f1, hy + dy * len * f1)
        ui.drawLine(q0, q1, rgbm(1, 0.10, 0.06, a * 0.20), 8 * (1 - f0) + 1)
        ui.drawLine(q0, q1, rgbm(1, 0.45, 0.35, a * 0.95), 2.8 * (1 - f0) + 0.6)
      end
      ui.drawCircleFilled(vec2(hx, hy), 9, rgbm(1, 0.12, 0.08, 0.28), 16)
      ui.drawCircleFilled(vec2(hx, hy), 3, rgbm(1, 0.92, 0.88, 1), 12)
      ui.drawLine(vec2(hx - 9, hy), vec2(hx + 9, hy), rgbm(1, 0.7, 0.6, 0.9), 1.2)
      ui.drawLine(vec2(hx, hy - 9), vec2(hx, hy + 9), rgbm(1, 0.7, 0.6, 0.9), 1.2)
    end
    local mx, my = p.x + w * 0.5, p.y + h * 0.5
    comet(mx - 40, p.y + 1, 1, 0, 190)       -- üst kenar
    comet(mx + 40, p2.y - 1, -1, 0, 190)     -- alt kenar
    if h > 200 then
      comet(p.x + 1, my + 40, 0, -1, math.min(190, h * 0.28))      -- sol kenar
      comet(p2.x - 1, my - 40, 0, 1, math.min(190, h * 0.28))      -- sağ kenar
    end
  end)
end


SMX.open = false

-- ============================================================ durum / eylemler

local S = { sel = nil, search = '', msg = nil, kind = 'info', msgT = 0, refreshT = 0 }

local function setMsg(m, kind)
  S.msg, S.kind, S.msgT = m, kind or 'info', os.clock()
end

local function findCar(id)
  for _, c in ipairs(CARS) do if c.id == id then return c end end
  return nil
end

local function filtered()
  local out, q = {}, (S.search or ''):lower()
  for _, c in ipairs(CARS) do
    do
      if q == '' or c.name:lower():find(q, 1, true) or c.id:lower():find(q, 1, true)
         or (c.brand or ''):lower():find(q, 1, true) then
        out[#out + 1] = c
      end
    end
  end
  return out
end

local function slotText(car)
  if car.known then
    return string.format('%d SLOT · %d BOŞ', car.slots, car.free)
  end
  return string.format('%d SLOT', car.slots)
end

-- Seçilen araca geç (tek basış): önce doğrudan, olmazsa sunucu eklentisi köprüsü üzerinden
local function doSwitch(car)
  if car.id == ownId then
    setMsg('ZATEN BU ARACI KULLANIYORSUN', 'err'); return
  end
  if car.known and car.free == 0 then
    setMsg('BU ARAÇ İÇİN BOŞ SLOT YOK', 'err'); return
  end
  local ok = false
  if type(ac.reconnectTo) == 'function' then
    ok = pcall(ac.reconnectTo, { carID = car.id })
  end
  if not ok then
    local ready = evReady
    if bridge then pcall(function() if bridge.ready == 1 then ready = true end end) end
    ac.log('SonmezAracSecici: kopru=' .. tostring(bridge ~= nil) .. ' olayHazir=' .. tostring(evReady))
    if not ready then
      setMsg('SUNUCUDA ARAÇ DEĞİŞTİRME EKLENTİSİ YOK (SonmezCarSwitchPlugin)', 'err')
      ac.log('SonmezAracSecici: sunucu scripti cevap vermedi (eklenti yuklu degil ya da script oyuncuya inmedi)')
      return
    end
    pcall(function() ac.broadcastSharedEvent('sonmezCarSwitch.request', { carID = car.id }) end)
    ok = pcall(function()
      if bridge then
        bridge.carID = car.id
        bridge.counter = (bridge.counter or 0) + 1
      end
    end)
    ok = true
  end
  if ok then
    setMsg('ARAÇ DEĞİŞTİRİLİYOR: ' .. string.upper(car.name))
    ac.log('SonmezAracSecici: arac degistirme istendi -> ' .. car.id)
  else
    setMsg('ARAÇ DEĞİŞTİRİLEMEDİ', 'err')
  end
end

-- ============================================================ kartlar

local function drawCard(car, cw, ch, selected)
  local p = ui.getCursor()
  local clicked = ui.invisibleButton('card' .. car.id, vec2(cw, ch))
  local hov = ui.itemHovered()
  local p2 = vec2(p.x + cw, p.y + ch)
  local imgH = math.floor((cw - 6) * 9 / 16)
  if selected then
    pcall(function()
      ui.drawRectFilled(vec2(p.x - 3, p.y - 3), vec2(p2.x + 3, p2.y + 3), rgbm(1, 0.12, 0.08, 0.12), 13)
      ui.drawRectFilled(vec2(p.x - 1, p.y - 1), vec2(p2.x + 1, p2.y + 1), rgbm(1, 0.15, 0.10, 0.22), 11)
    end)
  end
  ui.drawRectFilled(p, p2, hov and rgbm(0.12, 0.05, 0.06, 1) or rgbm(0.07, 0.04, 0.045, 1), 10)
  drawPreview(car, vec2(p.x + 3, p.y + 3), vec2(p2.x - 3, p.y + 3 + imgH), 8)
  dtext(ellipsize(car.name, 13, cw - 16), 13, p.x + 8, p.y + imgH + 9, C.white, true)
  dtext(ellipsize(slotText(car), 11, cw - 16), 11, p.x + 8, p.y + imgH + 27, C.muted, false)
  if selected then
    ui.drawRect(p, p2, C.redHot, 10, ui.CornerFlags.All, 2)
  else
    ui.drawRect(p, p2, hov and rgbm(0.80, 0.14, 0.14, 1) or rgbm(0.32, 0.12, 0.13, 1), 10, ui.CornerFlags.All, 1.2)
  end
  if car.id == ownId then
    local lbl = 'AKTİF'
    local bw = dwidth(lbl, 10) + 16
    ui.drawRectFilled(vec2(p.x + 9, p.y + 9), vec2(p.x + 9 + bw, p.y + 27), rgbm(0.80, 0.07, 0.08, 1), 9)
    dtext(lbl, 10, p.x + 17, p.y + 11, C.white, true)
  end
  return clicked
end

local function statRow(label, valueText, frac, w)
  local p = ui.getCursor()
  dtext(label, 12, p.x, p.y, C.muted, false)
  local vw = dwidth(valueText, 13)
  dtext(valueText, 13, p.x + w - vw, p.y - 1, C.white, true)
  local by = p.y + 21
  ui.drawRectFilled(vec2(p.x, by), vec2(p.x + w, by + 7), rgbm(0.15, 0.10, 0.11, 1), 4)
  if frac and frac > 0 then
    local fw = math.max(8, w * math.min(1, frac))
    pcall(function() ui.drawRectFilled(vec2(p.x - 1, by - 2), vec2(p.x + fw + 1, by + 9), rgbm(1, 0.10, 0.06, 0.18), 6) end)
    ui.drawRectFilled(vec2(p.x, by), vec2(p.x + fw, by + 7), rgbm(0.92, 0.14, 0.12, 1), 4)
  end
  ui.dummy(vec2(w, 31))
end

local function clamp01(v) return math.max(0, math.min(1, v)) end

local function detailPanel(car)
  local W = H.avail()
  local p0 = ui.getCursor()
  local imgH = math.floor(W * 9 / 16)
  local p1 = vec2(p0.x + W, p0.y + imgH)
  drawPreview(car, p0, p1, 10)
  ui.drawRect(p0, p1, rgbm(0.70, 0.08, 0.08, 0.8), 10, ui.CornerFlags.All, 1.3)
  ui.dummy(vec2(W, imgH + 8))

  local c = ui.getCursor()
  dtext(ellipsize(car.name, 20, W), 20, c.x, c.y, C.white, true)
  ui.dummy(vec2(W, 26))
  c = ui.getCursor()
  local sub = ((car.brand and car.brand ~= '') and (string.upper(car.brand) .. '  ·  ') or '') .. slotText(car)
  dtext(ellipsize(sub, 12, W), 12, c.x, c.y, C.muted, false)
  ui.dummy(vec2(W, 24))

  local sp = loadSpecs(car.id)
  statRow('GÜÇ', sp.bhp and string.format('%d BG', sp.bhp) or '—', sp.bhp and clamp01(sp.bhp / 900) or 0, W)
  statRow('AZAMİ HIZ', sp.topspeed and string.format('%d KM/S', sp.topspeed) or '—', sp.topspeed and clamp01(sp.topspeed / 400) or 0, W)
  statRow('0-100 İVMELENME', sp.acc and string.format('%.1f SN', sp.acc) or '—', sp.acc and clamp01(1 - (sp.acc - 2) / 8) or 0, W)
  statRow('AĞIRLIK', sp.weight and string.format('%d KG', sp.weight) or '—', sp.weight and clamp01(sp.weight / 2500) or 0, W)

  local rem = H.availY()
  if rem > 54 then ui.offsetCursorY(rem - 54) end

  local label = (car.id == ownId) and 'AKTİF ARAÇ' or 'BU ARACI SEÇ'
  if H.btn('pick', label, W, 46, true, 16) then doSwitch(car) end
end

-- ============================================================ panel gövdesi

function SMX.shell(W, avY, opts)
  local mini = opts and opts.min
  local noScroll = H.wflag('NoScrollbar', 'NoScrollWithMouse')
  local nc = pushCols({ { 'ChildBg', rgbm(0, 0, 0, 0) } })

  ui.childWindow('asmain', vec2(W, avY), false, noScroll, function()
    local iw = H.avail()
    local t0 = ui.getCursor()
    if opts then
      ui.invisibleButton('asdrag', vec2(math.max(40, iw - 130), 70))
      if ui.itemActive() then opts.drag(SMX.mouseDelta()) end
      ui.setCursor(t0)
    end
    H.title(iw)
    local after = ui.getCursor()
    if opts then
      if SMX.winBtn('asmin', vec2(t0.x + iw - 108, t0.y + 8), mini and 'max' or 'min') then opts.toggleMin() end
      if SMX.winBtn('ascls', vec2(t0.x + iw - 54, t0.y + 8), 'x') then opts.close() end
      ui.setCursor(after)
    end
    if mini then return end

    -- üst şerit: sunucu bilgisi
    local ry = ui.getCursor().y
    ui.setCursorY(ry)
    local bw = math.max(120, iw)
    local sp = ui.getCursor()
    ui.dummy(vec2(bw, 36))
    ui.drawRectFilled(sp, vec2(sp.x + bw, sp.y + 36), rgbm(0.06, 0.03, 0.035, 1), 10)
    ui.drawRect(sp, vec2(sp.x + bw, sp.y + 36), rgbm(0.85, 0.10, 0.10, 0.85), 10, ui.CornerFlags.All, 1.3)
    local sname = serverInfo()
    local live = (#CARS > 0)
    ui.drawCircleFilled(vec2(sp.x + 18, sp.y + 18), 5, live and C.green or rgbm(0.5, 0.2, 0.2, 1), 16)
    local title = (sname ~= '') and string.upper(sname) or 'SUNUCU'
    dtext(ellipsize(title, 15, bw - 48), 15, sp.x + 34, sp.y + 9, C.white, true)
    ui.setCursorY(ry + 42)

    -- içerik: solda kart ızgarası, sağda seçili aracın ayrıntısı
    local ch = math.max(140, H.availY() - 38 - 14)
    local gap = 10
    local gw = math.floor((iw - gap) * 0.64)
    local dw = iw - gap - gw
    local list = filtered()

    if not S.sel or not findCar(S.sel) then S.sel = (findCar(ownId) and ownId) or (CARS[1] and CARS[1].id) or nil end

    local cp = ui.getCursor()
    ui.drawRectFilled(cp, vec2(cp.x + gw, cp.y + ch), rgbm(0.045, 0.03, 0.035, 0.96), 10)
    ui.drawRect(cp, vec2(cp.x + gw, cp.y + ch), rgbm(0.70, 0.08, 0.08, 0.8), 10, ui.CornerFlags.All, 1.3)
    ui.childWindow('asgridbox', vec2(gw, ch), false, noScroll, function()
      local c0 = ui.getCursor()
      ui.setCursor(vec2(c0.x + 12, c0.y + 10))
      ui.childWindow('asgrid', vec2(gw - 24, ch - 20), false, 0, function()
        if #list == 0 then
          local q = ui.getCursor()
          local msg = (#CARS == 0) and 'ENTRY LİSTESİ BULUNAMADI (SUNUCUYA BAĞLI MISIN?)' or 'SONUÇ YOK'
          dtext(msg, 14, q.x + 6, q.y + 6, C.muted, true)
          return
        end
        local cols = 3
        local g = 10
        local avail = H.avail() - 8
        local cw = math.floor((avail - g * (cols - 1)) / cols)
        local chh = math.floor((cw - 6) * 9 / 16) + 48
        for i, car in ipairs(list) do
          if (i - 1) % cols > 0 then ui.sameLine(0, g) end
          if drawCard(car, cw, chh, S.sel == car.id) then
            S.sel = car.id
          end
        end
      end)
    end)

    ui.sameLine(0, gap)
    local dp = ui.getCursor()
    ui.drawRectFilled(dp, vec2(dp.x + dw, dp.y + ch), rgbm(0.045, 0.03, 0.035, 0.96), 10)
    ui.drawRect(dp, vec2(dp.x + dw, dp.y + ch), rgbm(0.70, 0.08, 0.08, 0.8), 10, ui.CornerFlags.All, 1.3)
    ui.childWindow('asdetailbox', vec2(dw, ch), false, noScroll, function()
      local c0 = ui.getCursor()
      ui.setCursor(vec2(c0.x + 12, c0.y + 10))
      ui.childWindow('asdetail', vec2(dw - 24, ch - 20), false, noScroll, function()
        local car = S.sel and findCar(S.sel)
        if car then
          detailPanel(car)
        else
          dtext('ARAÇ SEÇ', 14, ui.getCursor().x + 6, ui.getCursor().y + 6, C.muted, true)
        end
      end)
    end)

    ui.offsetCursorY(4)
    local msg, kind = slotInfo, 'info'
    if S.msg and os.clock() - S.msgT < 7 then msg, kind = S.msg, S.kind end
    H.status(iw, msg, kind)
  end)
  if nc > 0 then ui.popStyleColor(nc) end
end

function SMX.panel()
  local scr = SMX.screen()
  local ph = math.min(scr.y * 0.84, 760)
  local pw = math.min(ph * 1.72, scr.x * 0.94)
  ph = math.min(ph, pw / 1.72)
  pw, ph = math.floor(pw), math.floor(ph)
  local rh = SMX.min and 104 or ph
  if not SMX.x then SMX.x = (scr.x - pw) * 0.5; SMX.y = (scr.y - ph) * 0.5 end
  SMX.x = clamp(SMX.x, 0, math.max(0, scr.x - pw))
  SMX.y = clamp(SMX.y, 0, math.max(0, scr.y - rh))
  local opts = {
    min = SMX.min,
    drag = function(d) SMX.x = SMX.x + d.x; SMX.y = SMX.y + d.y end,
    toggleMin = function() SMX.min = not SMX.min end,
    close = function() SMX.open = false end,
  }
  SMX.window('asPanel', vec2(SMX.x, SMX.y), vec2(pw, rh), function()
    H.push()
    local ok, err = pcall(function()
      local p = ui.getCursor()
      SMX.frame(p, pw, rh)
      ui.setCursor(vec2(p.x + 10, p.y + 10))
      SMX.shell(pw - 20, rh - 20, opts)
      SMX.fx(p, pw, rh)
    end)
    H.pop()
    if not ok then ac.log('SonmezAracSecici PANEL HATA: ' .. tostring(err)) end
  end)
end

-- Ekranın solundaki düğme (ARAÇ MODİFİYE düğmesinin hemen altında)
function SMX.launcher()
  local scr = SMX.screen()
  local w, h = 218, 48
  SMX.window('asLauncher', vec2(0, math.floor(scr.y * 0.30) + 58), vec2(w, h), function()
    local p = ui.getCursor()
    local p2 = vec2(p.x + w, p.y + h)
    if ui.invisibleButton('aslaunch', vec2(w, h)) then
      SMX.open = not SMX.open
      if SMX.open then refreshCars() end
    end
    local hov = ui.itemHovered()
    local on = SMX.open
    pcall(function()
      ui.drawRectFilled(vec2(p.x - 2, p.y - 2), vec2(p2.x + 3, p2.y + 3), rgbm(1, 0.1, 0.06, on and 0.28 or 0.14), 14)
    end)
    ui.drawRectFilled(p, p2, on and rgbm(0.62, 0.05, 0.06, 0.97) or (hov and rgbm(0.30, 0.06, 0.07, 0.97) or rgbm(0.07, 0.03, 0.035, 0.95)), 12)
    ui.drawRect(p, p2, rgbm(1, 0.22, 0.14, 0.95), 12, ui.CornerFlags.All, 2)
    pcall(function() ui.drawImage(ICON, vec2(p.x + 8, p.y + 8), vec2(p.x + 8 + 32, p.y + 8 + 32)) end)
    local label = 'ARAÇ DEĞİŞTİR'
    local size = fitSize(label, 16, w - 60)
    dtext(label, size, p.x + 48, p.y + (h - size * 1.3) * 0.5, C.white, true, true)
  end)
end

local reported = {}
local function guarded(name, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok and reported[name] ~= tostring(err) then
    reported[name] = tostring(err)
    ac.log('SonmezAracSecici ' .. name .. ' HATA: ' .. tostring(err))
  end
end

function SMX.overlay()
  if not SMX.logged then
    SMX.logged = true
    ac.log('SonmezAracSecici v' .. VERSION .. ': ekran paneli calisiyor')
  end
  guarded('launcher', SMX.launcher)
  if SMX.open then guarded('panel', SMX.panel) end
end

function script.fullscreenUI(dt)
  SMX.fsSeen = true
  SMX.overlay()
end

function script.update(dt)
  S.refreshT = S.refreshT + dt
  local every = SMX.open and 2.5 or 15
  if S.refreshT > every or #CARS == 0 and S.refreshT > 1 then
    S.refreshT = 0
    guarded('refresh', refreshCars)
  end
end

-- Uygulama listesindeki pencere görünmez (24x24); panel ve düğme pencereden bağımsız çizilir.
function script.windowMain(dt)
end

ac.log('SonmezAracSecici v' .. VERSION .. ': yuklendi')
