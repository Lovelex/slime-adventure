-- Gera todos os sprites .aseprite nativos do Slime Adventure em art/:
--   aseprite -b --script tools/generate_art.lua
-- Paleta oficial alinhada 1:1 com docs/identidade-visual.md.

local root = app.fs.currentPath
local slimeDir = app.fs.joinPath(root, "art", "slime")
local matagalDir = app.fs.joinPath(root, "art", "matagal")
app.fs.makeAllDirectories(slimeDir)
app.fs.makeAllDirectories(matagalDir)

local function hex(h, a)
  local s = h:gsub("#", "")
  local r = tonumber(s:sub(1, 2), 16)
  local g = tonumber(s:sub(3, 4), 16)
  local b = tonumber(s:sub(5, 6), 16)
  return app.pixelColor.rgba(r, g, b, a or 255)
end

-- Paleta Oficial
local PAL = {
  -- Slime
  O = hex("#4a182c"), -- SLIME_OUTLINE
  D = hex("#b33660"), -- SLIME_SHADOW
  M = hex("#e85d88"), -- SLIME_MID
  L = hex("#ff94b4"), -- SLIME_LIGHT
  S = hex("#ffd6e2"), -- SLIME_SPECULAR
  -- Olhos
  K = hex("#241722"), -- EYE_OUTLINE / PUPIL
  W = hex("#fffdf5"), -- EYE_WHITE
  -- Matagal Vegetacao
  BO = hex("#193829"), -- BUSH_OUTLINE
  BD = hex("#26593e"), -- BUSH_DARK
  BM = hex("#3e8746"), -- BUSH_MID
  BL = hex("#6ec952"), -- BUSH_LIGHT
  R1 = hex("#d94e5a"), -- BERRY_RED
  R2 = hex("#ff9691"), -- BERRY_LIGHT
  GT = hex("#86de59"), -- GRASS_TOP
  GM = hex("#52b04b"), -- GRASS_MID
  GD = hex("#2f7038"), -- GRASS_DARK
  -- Terra / Madeira / Pedra / Ouro
  DL = hex("#a86b47"), -- DIRT_LIGHT
  DM = hex("#8a5236"), -- DIRT_MID
  DD = hex("#633926"), -- DIRT_DARK
  DP = hex("#45261a"), -- DIRT_DEEP
  WL = hex("#ba7d49"), -- WOOD_LIGHT
  WM = hex("#8f5932"), -- WOOD_MID
  WD = hex("#59341d"), -- WOOD_DARK
  WO = hex("#382012"), -- UI_WOOD_OUTER
  SL = hex("#b5bdb3"), -- STONE_LIGHT
  SM = hex("#838f84"), -- STONE_MID
  SD = hex("#505c54"), -- STONE_DARK
  GL = hex("#f2c641"), -- GOLD_SHRINE
  GK = hex("#b57f22"), -- GOLD_DARK
}

-- Desenha uma grade ASCII centrada na base (anchorX, anchorY = centro-inferior)
local function paintGrid(img, rows, map, anchorX, anchorY)
  local h = #rows
  local w = #rows[1]
  local x0 = anchorX - math.floor(w / 2)
  local y0 = anchorY - h + 1
  for ry = 1, h do
    local line = rows[ry]
    for rx = 1, w do
      local ch = line:sub(rx, rx)
      local col = map[ch]
      if col then
        local px = x0 + rx - 1
        local py = y0 + ry - 1
        if px >= 0 and px < img.width and py >= 0 and py < img.height then
          img:drawPixel(px, py, col)
        end
      end
    end
  end
end

local function putPoint(spr, layer, frameIdx, x, y)
  local p = Image(1, 1, ColorMode.RGB)
  p:drawPixel(0, 0, hex("#ff00ff"))
  spr:newCel(layer, frameIdx, p, Point(x, y))
end

--------------------------------------------------------------------------------
-- 1. art/slime/slime.aseprite (9 estágios: stage8 = 16 px cheia até stage0 = 1 pixel!)
-- Cada estágio tem 6 quadros, sempre nesta ordem:
--   1 idle | 2 estica (rastejar, corpo avança) | 3 contrai (rastejar, puxa a traseira)
--   4 sobe (pulo, esticada na vertical) | 5 cai | 6 pousa (achatada)
-- O sprite olha para a direita; o jogo espelha quando ela vira.
--------------------------------------------------------------------------------
do
  local W, H = 24, 24
  local FOOT_X, FOOT_Y = 12, 21
  local FRAMES_PER_STAGE = 6

  -- Bola quase esférica, base levemente achatada (apoiada no chão).
  -- lean > 0 inclina o topo para a frente (direita).
  local function sphereMask(w, h, lean)
    local mask = {}
    local top = FOOT_Y - h + 1
    local flat = math.max(0, math.floor(h * 0.14 + 0.5))
    local rx = w / 2
    local ry = (h + flat) / 2
    local cx = FOOT_X + ((w % 2 == 1) and 0.5 or 0)
    local cy = top + ry
    for y = top, FOOT_Y do
      mask[y] = {}
      local t = (FOOT_Y + 1 - (y + 0.5)) / h -- 0 na base, 1 no topo
      local shift = lean * t
      for x = 0, W - 1 do
        local nx = (x + 0.5 - cx - shift) / rx
        local ny = (y + 0.5 - cy) / ry
        if nx * nx + ny * ny <= 0.97 then
          mask[y][x] = true
        end
      end
    end
    return mask, top, cx, cy, rx, ry
  end

  local function inMask(mask, x, y)
    return mask[y] ~= nil and mask[y][x] == true
  end

  -- Luz vindo do alto à esquerda, levemente de frente
  local LX, LY, LZ = -0.45, -0.6, 0.66

  local function paintSphere(img, w, h, lean, puddle)
    local mask, top, cx, cy, rx, ry = sphereMask(w, h, lean)
    for y = top, FOOT_Y do
      for x = 0, W - 1 do
        if inMask(mask, x, y) then
          local edge = not (inMask(mask, x - 1, y) and inMask(mask, x + 1, y)
            and inMask(mask, x, y - 1) and (y == FOOT_Y or inMask(mask, x, y + 1)))
          local c
          if edge then
            c = PAL.O
          elseif y == FOOT_Y then
            -- base encostada no chão: sem contorno escuro, só o tom de sombra
            c = PAL.D
          else
            local t = (FOOT_Y + 1 - (y + 0.5)) / h
            local nx = (x + 0.5 - cx - lean * t) / rx
            local ny = (y + 0.5 - cy) / ry
            local nz = math.sqrt(math.max(0, 1 - nx * nx - ny * ny))
            local d = nx * LX + ny * LY + nz * LZ
            if d > 0.72 then
              c = PAL.L
            elseif d > 0.25 then
              c = PAL.M
            else
              c = PAL.D
            end
            -- reflexo de luz ricocheteando do chão na borda inferior esquerda
            if ny > 0.55 and nx < -0.35 and h >= 8 then c = PAL.M end
          end
          img:drawPixel(x, y, c)
        end
      end
    end
    -- Brilho oval grande no alto à esquerda
    if h >= 6 then
      local hx = math.floor(cx - rx * 0.45 + lean * 0.8)
      local hy = math.floor(top + h * 0.22 + 0.5)
      if w >= 12 then
        img:drawPixel(hx, hy, PAL.S)
        img:drawPixel(hx + 1, hy, PAL.S)
        img:drawPixel(hx + 2, hy - 1, PAL.S)
        img:drawPixel(hx - 1, hy + 1, PAL.S)
        img:drawPixel(hx, hy + 1, PAL.S)
        -- pontinho de brilho secundário
        img:drawPixel(hx - 1, hy + 3, PAL.S)
      elseif w >= 8 then
        img:drawPixel(hx, hy, PAL.S)
        img:drawPixel(hx + 1, hy, PAL.S)
        img:drawPixel(hx, hy + 1, PAL.S)
      else
        img:drawPixel(hx + 1, hy, PAL.S)
      end
    end
    -- Poçinha de gosma na base, um pouco mais larga que o corpo
    if puddle and w >= 6 then
      local minX, maxX
      for x = 0, W - 1 do
        if inMask(mask, x, FOOT_Y) then minX = minX or x; maxX = x end
      end
      if minX then
        img:drawPixel(minX - 1, FOOT_Y, PAL.O)
        img:drawPixel(maxX + 1, FOOT_Y, PAL.O)
        img:drawPixel(minX - 2, FOOT_Y, PAL.O)
        img:drawPixel(maxX + 2, FOOT_Y, PAL.O)
        img:drawPixel(minX, FOOT_Y - 1, PAL.D)
        img:drawPixel(maxX, FOOT_Y - 1, PAL.D)
      end
    end
    return top
  end

  -- {nome, largura, altura}
  local stages = {
    { "stage8", 16, 14 },
    { "stage7", 14, 12 },
    { "stage6", 12, 11 },
    { "stage5", 10, 9 },
    { "stage4", 8, 7 },
    { "stage3", 6, 6 },
    { "stage2", 4, 4 },
    { "stage1", 2, 2 },
    { "stage0", 1, 1 },
  }

  local function framesFor(w, h)
    local dw = math.max(1, math.floor(w / 6))
    local dh = math.max(1, math.floor(h / 6))
    local small = math.max(1, dh - 1)
    local function c(v) return math.max(3, v) end
    local function cw(v) return math.max(4, v) end
    return {
      { w, h, 0 },                          -- idle
      { w + dw, c(h - small), dw },         -- estica
      { cw(w - dw), h + small, 0 },         -- contrai
      { cw(w - dw), h + dh, 0 },            -- sobe
      { cw(w - math.max(1, dw - 1)), h + small, 0 }, -- cai
      { w + dw + 1, c(h - dh), 0 },         -- pousa
    }
  end

  local spr = Sprite(W, H, ColorMode.RGB)
  local corpo = spr.layers[1]
  corpo.name = "corpo"

  local totalFrames = #stages * FRAMES_PER_STAGE
  for _ = 2, totalFrames do spr:newFrame() end

  local pe = spr:newLayer()
  pe.name = "@pe"
  pe.isVisible = false

  local olhos = spr:newLayer()
  olhos.name = "@olhos"
  olhos.isVisible = false

  for i, st in ipairs(stages) do
    local name, w, h = st[1], st[2], st[3]
    local first = (i - 1) * FRAMES_PER_STAGE + 1
    local variants = framesFor(w, h)

    for k = 1, FRAMES_PER_STAGE do
      local fi = first + k - 1
      local img = Image(W, H, ColorMode.RGB)
      local eyeX, eyeY

      if w == 1 then
        img:drawPixel(FOOT_X, FOOT_Y, PAL.M)
        eyeX, eyeY = FOOT_X, FOOT_Y - 2
      elseif w == 2 then
        img:drawPixel(FOOT_X - 1, FOOT_Y - 1, PAL.L)
        img:drawPixel(FOOT_X, FOOT_Y - 1, PAL.M)
        img:drawPixel(FOOT_X - 1, FOOT_Y, PAL.M)
        img:drawPixel(FOOT_X, FOOT_Y, PAL.D)
        eyeX, eyeY = FOOT_X, FOOT_Y - 3
      else
        local v = variants[k]
        local fw, fh, lean = v[1], v[2], v[3]
        local top = paintSphere(img, fw, fh, lean, false)
        eyeX = FOOT_X + lean + (fw >= 10 and 1 or 0)
        if fh >= 8 then
          eyeY = top + math.floor(fh * 0.45) + 2
        elseif fh >= 5 then
          eyeY = top + 1
        else
          eyeY = top - 1
        end
      end

      spr:newCel(corpo, fi, img, Point(0, 0))
      spr.frames[fi].duration = 0.12
      putPoint(spr, pe, fi, FOOT_X, FOOT_Y)
      putPoint(spr, olhos, fi, eyeX, eyeY)
    end

    local tag = spr:newTag(first, first + FRAMES_PER_STAGE - 1)
    tag.name = name
  end

  spr:saveCopyAs(app.fs.joinPath(slimeDir, "slime.aseprite"))
  spr:close()
end

--------------------------------------------------------------------------------
-- 2. art/slime/olhos.aseprite (2 olhos expressivos que nao encolhem!)
--------------------------------------------------------------------------------
do
  local W, H = 16, 10
  local CX, CY = 8, 7
  local eyeMap = { K = PAL.K, W = PAL.W }

  local poses = {
    {
      name = "normal",
      rows = {
        ".KK...KK.",
        "KWWK.KWWK",
        "KWKK.KWKK",
        "KWWK.KWWK",
        ".KK...KK.",
      },
    },
    {
      name = "blink",
      rows = {
        ".........",
        ".........",
        "KKK...KKK",
        ".KK...KK.",
      },
    },
    {
      -- Zoiao comico quando o corpo encolhe!
      name = "wide",
      rows = {
        ".KKK...KKK.",
        "KWWWK.KWWWK",
        "KWWKK.KWWKK",
        "KWWKK.KWWKK",
        "KWWWK.KWWWK",
        ".KKK...KKK.",
      },
    },
    {
      -- Super zoiao em panico quando sobra 1-2 pixels!
      name = "panic",
      rows = {
        ".KKKK.KKKK.",
        "KWWWWKWWWWK",
        "KWWWWKWWWWK",
        "KWWKKKWWWWK",
        "KWWWWKWWWWK",
        "KWWWWKWWWWK",
        ".KKKK.KKKK.",
      },
    },
    {
      name = "happy",
      rows = {
        ".KK...KK.",
        "K..K.K..K",
        "K..K.K..K",
        ".........",
      },
    },
  }

  -- Super zoiao simetrico com pupilas 1x2 pontuais cercadas de branco:
  poses[4].rows = {
    ".KKKK.KKKK.",
    "KWWWW.WWWWK",
    "KWWWW.WWWWK",
    "KWWKK.WWKKK",
    "KWWWW.WWWWK",
    "KWWWW.WWWWK",
    ".KKKK.KKKK.",
  }
  poses[4].rows = {
    ".KKK...KKK.",
    "KWWWK.KWWWK",
    "KWWWK.KWWWK",
    "KWWKK.KWWKK",
    "KWWWK.KWWWK",
    "KWWWK.KWWWK",
    "KWWWK.KWWWK",
    ".KKK...KKK.",
  }

  local spr = Sprite(W, H, ColorMode.RGB)
  local layer = spr.layers[1]
  layer.name = "olhos"

  for _ = 2, #poses do spr:newFrame() end

  local centro = spr:newLayer()
  centro.name = "@centro"
  centro.isVisible = false

  for i, p in ipairs(poses) do
    local img = Image(W, H, ColorMode.RGB)
    paintGrid(img, p.rows, eyeMap, CX, CY)
    spr:newCel(layer, i, img, Point(0, 0))
    spr.frames[i].duration = 0.2
    putPoint(spr, centro, i, CX, CY)
    local tag = spr:newTag(i, i)
    tag.name = p.name
  end

  spr:saveCopyAs(app.fs.joinPath(slimeDir, "olhos.aseprite"))
  spr:close()
end

--------------------------------------------------------------------------------
-- 3. art/matagal/matagal-tiles.aseprite (16x16 estilo Reventure Matagal)
--------------------------------------------------------------------------------
do
  local spr = Sprite(16, 16, ColorMode.RGB)
  local layer = spr.layers[1]
  layer.name = "pecas"

  local frames = {}
  local function addTile(tagName, variants)
    local startIdx = #frames + 1
    for _, fn in ipairs(variants) do
      table.insert(frames, { tag = tagName, draw = fn })
    end
    return startIdx, #frames
  end

  local function fillRect(img, x0, y0, x1, y1, c)
    for y = y0, y1 do
      for x = x0, x1 do
        if x >= 0 and x < 16 and y >= 0 and y < 16 then
          img:drawPixel(x, y, c)
        end
      end
    end
  end

  -- Terra lisa, sem textura (simplificação pedida pelo autor)
  local function drawSoilBase(img, _seed)
    fillRect(img, 0, 0, 15, 15, PAL.DM)
  end

  local function makeGrassTop(hangPattern, seed)
    return function(img)
      drawSoilBase(img, seed)
      -- Linha superior iluminada pelo sol
      fillRect(img, 0, 0, 15, 0, PAL.BO)
      fillRect(img, 0, 1, 15, 1, PAL.GT)
      fillRect(img, 0, 2, 15, 3, PAL.GM)
      for x = 0, 15 do
        local depth = hangPattern[x + 1]
        -- Toques de luz na crista
        if (x + seed) % 3 == 0 then
          img:drawPixel(x, 2, PAL.GT)
        end
        for y = 3, 2 + depth do
          img:drawPixel(x, y, PAL.GM)
        end
        img:drawPixel(x, 3 + depth, PAL.GD)
        img:drawPixel(x, 4 + depth, PAL.DD)
      end
    end
  end

  local tagRanges = {}
  local function reg(name, list)
    local a, b = addTile(name, list)
    table.insert(tagRanges, { name = name, from = a, to = b })
  end

  reg("grama.topo", {
    makeGrassTop({ 2, 3, 2, 1, 2, 4, 3, 2, 1, 2, 3, 2, 2, 4, 2, 1 }, 1),
    makeGrassTop({ 1, 2, 4, 3, 2, 1, 2, 3, 2, 4, 2, 1, 3, 2, 1, 2 }, 2),
    makeGrassTop({ 2, 1, 2, 3, 4, 2, 1, 2, 3, 2, 1, 3, 4, 2, 2, 3 }, 3),
  })

  reg("grama.borda.esq", {
    function(img)
      makeGrassTop({ 3, 4, 3, 2, 2, 3, 2, 1, 2, 3, 2, 1, 2, 3, 2, 2 }, 4)(img)
      fillRect(img, 0, 0, 0, 15, PAL.BO)
      fillRect(img, 1, 1, 1, 9, PAL.GT)
      fillRect(img, 1, 10, 1, 15, PAL.DD)
    end,
  })

  reg("grama.borda.dir", {
    function(img)
      makeGrassTop({ 2, 2, 3, 2, 1, 2, 3, 2, 1, 2, 3, 2, 2, 3, 4, 3 }, 5)(img)
      fillRect(img, 15, 0, 15, 15, PAL.BO)
      fillRect(img, 14, 1, 14, 9, PAL.GD)
      fillRect(img, 14, 10, 14, 15, PAL.DP)
    end,
  })

  reg("terra.miolo", {
    function(img) drawSoilBase(img, 10) end,
    function(img) drawSoilBase(img, 21) end,
    function(img) drawSoilBase(img, 35) end,
  })

  reg("terra.fundo", {
    function(img) fillRect(img, 0, 0, 15, 15, PAL.DD) end,
  })

  reg("pedra.musgo", {
    function(img)
      fillRect(img, 0, 0, 15, 15, PAL.SD)
      fillRect(img, 1, 1, 7, 6, PAL.SM)
      fillRect(img, 2, 1, 6, 2, PAL.SL)
      fillRect(img, 9, 1, 14, 7, PAL.SM)
      fillRect(img, 10, 2, 13, 3, PAL.SL)
      fillRect(img, 1, 8, 10, 14, PAL.SM)
      fillRect(img, 2, 9, 6, 10, PAL.SL)
      fillRect(img, 12, 9, 14, 14, PAL.SM)
      -- Musgo apenas no topo do paredao
      fillRect(img, 0, 0, 15, 1, PAL.GM)
      fillRect(img, 2, 0, 6, 0, PAL.GT)
      fillRect(img, 10, 0, 13, 0, PAL.GT)
      img:drawPixel(4, 2, PAL.GD)
      img:drawPixel(11, 2, PAL.GD)
    end,
  })

  reg("pedra.bloco", {
    function(img)
      fillRect(img, 0, 0, 15, 15, PAL.SD)
      fillRect(img, 1, 1, 7, 6, PAL.SM)
      fillRect(img, 2, 1, 6, 2, PAL.SL)
      fillRect(img, 9, 1, 14, 7, PAL.SM)
      fillRect(img, 10, 2, 13, 3, PAL.SL)
      fillRect(img, 1, 8, 10, 14, PAL.SM)
      fillRect(img, 2, 9, 6, 10, PAL.SL)
      fillRect(img, 12, 9, 14, 14, PAL.SM)
    end,
    function(img)
      fillRect(img, 0, 0, 15, 15, PAL.SD)
      fillRect(img, 1, 1, 9, 7, PAL.SM)
      fillRect(img, 2, 2, 7, 3, PAL.SL)
      fillRect(img, 11, 1, 14, 6, PAL.SM)
      fillRect(img, 1, 9, 6, 14, PAL.SM)
      fillRect(img, 8, 8, 14, 14, PAL.SM)
      fillRect(img, 9, 9, 12, 10, PAL.SL)
    end,
  })

  for _ = 2, #frames do spr:newFrame() end
  for i, item in ipairs(frames) do
    local img = Image(16, 16, ColorMode.RGB)
    item.draw(img)
    spr:newCel(layer, i, img, Point(0, 0))
    spr.frames[i].duration = 0.25
  end
  for _, tr in ipairs(tagRanges) do
    local tag = spr:newTag(tr.from, tr.to)
    tag.name = tr.name
  end

  spr:saveCopyAs(app.fs.joinPath(matagalDir, "matagal-tiles.aseprite"))
  spr:close()
end

--------------------------------------------------------------------------------
-- 4. art/matagal/matagal-props.aseprite (Ambientacao Matagal Reventure)
--------------------------------------------------------------------------------
do
  local W, H = 48, 48
  local BX, BY = 24, 47

  local propList = {}
  local function addProp(name, fn)
    table.insert(propList, { name = name, draw = fn })
  end

  local function rect(img, x0, y0, x1, y1, c)
    for y = y0, y1 do
      for x = x0, x1 do
        if x >= 0 and x < W and y >= 0 and y < H then
          img:drawPixel(x, y, c)
        end
      end
    end
  end

  -- Linha de pixels (para lâminas de capim)
  local function line(img, xa, ya, xb, yb, c)
    local n = math.max(math.abs(xb - xa), math.abs(yb - ya))
    for t = 0, n do
      local x = math.floor(xa + (xb - xa) * (t / math.max(1, n)) + 0.5)
      local y = math.floor(ya + (yb - ya) * (t / math.max(1, n)) + 0.5)
      if x >= 0 and x < W and y >= 0 and y < H then img:drawPixel(x, y, c) end
    end
  end

  -- Touceira de capim: cada lâmina = {x base, x ponta, altura}. Contorno escuro por trás.
  local function grassClump(img, blades)
    for _, b in ipairs(blades) do
      line(img, b[1] + 1, 47, b[2] + 1, 47 - b[3], PAL.BO)
      line(img, b[1] - 1, 47, b[2] - 1, 47 - b[3] + 1, PAL.BO)
    end
    for _, b in ipairs(blades) do
      line(img, b[1], 47, b[2], 47 - b[3], PAL.GM)
      img:drawPixel(b[2], 47 - b[3], PAL.GT)
      img:drawPixel(b[1], 47, PAL.GD)
    end
  end

  addProp("capim_alto", function(img)
    grassClump(img, {
      { 19, 17, 7 }, { 21, 20, 10 }, { 23, 23, 12 }, { 25, 26, 9 }, { 27, 29, 7 }, { 24, 25, 5 },
    })
  end)

  addProp("capim_medio", function(img)
    grassClump(img, {
      { 21, 20, 5 }, { 23, 23, 8 }, { 25, 26, 6 }, { 27, 28, 4 },
    })
  end)

  addProp("capim_baixo", function(img)
    grassClump(img, { { 22, 21, 3 }, { 24, 24, 4 }, { 26, 27, 3 } })
  end)

  -- Pedra arredondada com contorno grosso e duas tonalidades
  addProp("pedra", function(img)
    rect(img, 16, 38, 32, 47, PAL.SD)
    rect(img, 18, 36, 30, 37, PAL.SD)
    rect(img, 17, 39, 31, 46, PAL.SM)
    rect(img, 19, 37, 29, 38, PAL.SM)
    rect(img, 19, 38, 25, 40, PAL.SL)
    rect(img, 17, 45, 31, 46, PAL.SD)
    img:drawPixel(28, 42, PAL.SD)
    img:drawPixel(27, 43, PAL.SD)
    -- capim brotando na base
    img:drawPixel(16, 46, PAL.GM)
    img:drawPixel(15, 47, PAL.GM)
    img:drawPixel(32, 46, PAL.GT)
  end)

  addProp("pedrinha", function(img)
    rect(img, 20, 43, 28, 47, PAL.SD)
    rect(img, 21, 42, 27, 42, PAL.SD)
    rect(img, 21, 43, 27, 46, PAL.SM)
    rect(img, 22, 43, 24, 44, PAL.SL)
  end)

  -- Toco de árvore cortada
  addProp("toco", function(img)
    rect(img, 17, 36, 31, 47, PAL.WO)
    rect(img, 18, 37, 30, 47, PAL.WM)
    rect(img, 18, 37, 21, 47, PAL.WL)
    rect(img, 28, 37, 30, 47, PAL.WD)
    -- tampo com anéis
    rect(img, 17, 34, 31, 36, PAL.WO)
    rect(img, 18, 35, 30, 35, PAL.DL)
    rect(img, 22, 35, 26, 35, PAL.WL)
    -- raízes
    rect(img, 15, 45, 17, 47, PAL.WO)
    rect(img, 31, 45, 33, 47, PAL.WO)
    rect(img, 16, 46, 17, 47, PAL.WM)
    rect(img, 31, 46, 32, 47, PAL.WD)
  end)

  -- Cogumelo de chapéu vermelho
  addProp("cogumelo", function(img)
    rect(img, 22, 42, 26, 47, PAL.WO)
    rect(img, 23, 42, 25, 47, PAL.W)
    rect(img, 18, 37, 30, 42, PAL.WO)
    rect(img, 20, 36, 28, 36, PAL.WO)
    rect(img, 19, 38, 29, 41, PAL.R1)
    rect(img, 21, 37, 27, 37, PAL.R1)
    img:drawPixel(21, 38, PAL.W)
    img:drawPixel(22, 38, PAL.W)
    img:drawPixel(26, 39, PAL.W)
    rect(img, 19, 41, 29, 41, PAL.WD)
  end)

  -- Flor amarela
  addProp("flor_amarela", function(img)
    rect(img, 24, 42, 24, 47, PAL.GD)
    img:drawPixel(23, 45, PAL.GM)
    img:drawPixel(25, 44, PAL.GM)
    rect(img, 23, 39, 25, 41, PAL.GL)
    img:drawPixel(24, 38, PAL.GL)
    img:drawPixel(22, 40, PAL.GL)
    img:drawPixel(26, 40, PAL.GL)
    img:drawPixel(24, 40, PAL.GK)
  end)

  -- Flor branca
  addProp("flor_branca", function(img)
    rect(img, 24, 43, 24, 47, PAL.GD)
    img:drawPixel(23, 45, PAL.GM)
    rect(img, 23, 41, 25, 43, PAL.W)
    img:drawPixel(22, 42, PAL.W)
    img:drawPixel(26, 42, PAL.W)
    img:drawPixel(24, 42, PAL.GL)
  end)

  -- Placa de madeira simples
  addProp("placa", function(img)
    rect(img, 23, 38, 25, 47, PAL.WO)
    rect(img, 24, 38, 24, 47, PAL.WD)
    rect(img, 16, 29, 32, 38, PAL.WO)
    rect(img, 17, 30, 31, 37, PAL.WM)
    rect(img, 17, 30, 31, 30, PAL.WL)
    rect(img, 19, 32, 29, 32, PAL.WD)
    rect(img, 19, 34, 26, 34, PAL.WD)
  end)

  local spr = Sprite(W, H, ColorMode.RGB)
  local layer = spr.layers[1]
  layer.name = "objeto"

  for _ = 2, #propList do spr:newFrame() end

  local base = spr:newLayer()
  base.name = "@base"
  base.isVisible = false

  for i, p in ipairs(propList) do
    local img = Image(W, H, ColorMode.RGB)
    p.draw(img)
    spr:newCel(layer, i, img, Point(0, 0))
    spr.frames[i].duration = 0.3
    putPoint(spr, base, i, BX, BY)
    local tag = spr:newTag(i, i)
    tag.name = p.name
  end

  spr:saveCopyAs(app.fs.joinPath(matagalDir, "matagal-props.aseprite"))
  spr:close()
end

print("Sprites gerados com sucesso em art/!")
