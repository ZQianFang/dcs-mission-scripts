--[[
  起降训练 · v8.1
  单位：DCS 脚本 API 全为米制。
  下降率评判标准参考《GJB 67.4A—2008 军用飞机结构强度规范 第4部分：地面载荷》：
    LBT（陆基着舰训练教练机） 5.2 m/s ≈ 1024 fpm
    LB（其他陆基飞机）        3.0 m/s ≈ 591 fpm
  本任务阈值取 3.0 m/s；超过按扣分制处理，不直接归零。
]]

local CFG = {
  ZONE          = "bQUAN", -- 降落判定用的圆形触发器区域名称（放在库塔伊西机场）
  PLAYER_NAME   = nil,     -- 玩家单位名；nil = 自动查找，找不到时填默认名字
  POLL          = 0.1,     -- 轮询间隔（秒）
  AIRBORNE_AGL  = 60,      -- 离地高度超过 60 米才算“已起飞”（米）
  LANDED_AGL    = 15,      -- 离地高度低于 15 米算“进入接地”（米）
  LANDED_HOLD   = 6.0,     -- 接地后需连续保持6秒才算完成（秒）
  SINK_GOOD     = 3,       -- 接地下降率不扣分阈值：3.0 m/s ≈ 591 fpm
  SINK_PENALTY  = 20,      -- 每超出阈值 1 m/s 扣 20 分
  DEBUG         = false,   -- true 时每 2 秒写一行调试日志到 dcs.log
}

local S = {
  player       = nil,
  airborne     = false,
  groundTime   = 0,
  done         = false,
  pollId       = nil,
  lastDebug    = -99,
  airVs        = 0,
  touchSink    = 0,
  startAirport = nil,
  hist         = {},      -- 最近 1 秒的高度采样 {t=, y=}
}

-- 机场英文名 → 中文显示名（识别不出来就用原名）
local AIRPORT_CN = {
  ["Mineralnye Vody"] = "矿水城",
  ["Kutaisi"]         = "库塔伊西",
  ["Senaki-Kolkhi"]   = "塞纳基",
  ["Kobuleti"]        = "科布列季",
  ["Batumi"]          = "巴统",
}

local zone = trigger.misc.getZone(CFG.ZONE)
if not zone then
  env.error("起降训练：找不到圆形区域 " .. CFG.ZONE)
  return
end

local function isAlive(u)
  if not u then return false end
  local ok, a = pcall(function() return u:isActive() end)
  if ok then return a == true end
  local ok2, l = pcall(function() return u:getLife() end)
  return ok2 and (l or 0) > 0
end

local function getLifeSafe(u)
  local ok, l = pcall(function() return u:getLife() end)
  if ok and l then return l end
  return 0
end

local function getLife0Safe(u)
  local ok, l = pcall(function() return u:getLife0() end)
  if ok and l and l > 0 then return l end
  return 1
end

local function lifeRatio(u)
  local r = getLifeSafe(u) / getLife0Safe(u)
  if r < 0 then r = 0 end
  if r > 1 then r = 1 end
  return r
end

local function getPlayer()
  if CFG.PLAYER_NAME then
    local u = Unit.getByName(CFG.PLAYER_NAME)
    if isAlive(u) then return u end
  end
  for _, side in ipairs({ coalition.side.BLUE, coalition.side.RED }) do
    local ok, players = pcall(function() return coalition.getPlayers(side) end)
    if ok and players then
      for _, u in pairs(players) do
        if isAlive(u) then return u end
      end
    end
  end
  return nil
end

-- 找离玩家最近的机场（5 km 内算从该机场起飞）
local function findStartAirport(u)
  local ok, p = pcall(function() return u:getPoint() end)
  if not ok or not p then return nil end
  local side = u:getCoalition()
  local okb, bases = pcall(function() return coalition.getAirbases(side) end)
  if not okb or not bases then return nil end

  local bestName, bestD = nil, math.huge
  for _, ab in pairs(bases) do
    local okn, n = pcall(function() return ab:getName() end)
    local okp, ap = pcall(function() return ab:getPoint() end)
    if okn and okp and n and ap then
      local dx = ap.x - p.x
      local dz = ap.z - p.z
      local d = math.sqrt(dx * dx + dz * dz)
      if d < bestD then
        bestD = d
        bestName = n
      end
    end
  end

  if bestName and bestD <= 5000 then
    return AIRPORT_CN[bestName] or bestName
  end
  return nil
end

local function inZone(pt)
  local dx = pt.x - zone.point.x
  local dz = pt.z - zone.point.z
  return dx * dx + dz * dz <= zone.radius * zone.radius
end

local function aglOf(u)
  local ok, p = pcall(function() return u:getPoint() end)
  if not ok or not p then return nil end
  local ok2, h = pcall(function() return land.getHeight({ x = p.x, y = p.z }) end)
  local ground = (ok2 and h) or 0
  return p.y - ground, p
end

local function stopPoll()
  if S.pollId then timer.removeFunction(S.pollId) end
  S.pollId = nil
end

local function finish(msg, flag)
  stopPoll()
  S.done = true
  trigger.action.outText(msg, 30)
  if flag then trigger.action.setUserFlag(flag, 1) end
  env.info("[起降训练] " .. msg)
end

local function poll()
  S.pollId = nil
  if S.done then return end

  if not S.player then
    local u = getPlayer()
    if not u then
      S.pollId = timer.scheduleFunction(poll, nil, timer.getTime() + CFG.POLL)
      return
    end
    S.player = u
    S.startAirport = findStartAirport(u) or "起飞机场"
    -- 欢迎语合并进开场提示
    trigger.action.outText(
      "欢迎使用高加索简易起降脚本（制作者：千方_彩虹 ）\n" ..
      string.format("起降训练开始：从%s起飞，飞往库塔伊西机场降落。\n", S.startAirport) ..
      "库塔伊西机场坐标：经纬度（十进制分位）: N 42°10.655'   E 42°28.879'",
      15)
    env.info(string.format("[起降训练] 玩家单位: %s  起飞机场: %s  life=%.2f life0=%.2f",
      tostring(u:getName()), S.startAirport, getLifeSafe(u), getLife0Safe(u)))
  end

  local u = S.player
  if not isAlive(u) then
    finish("作业失败：机体已被摧毁", "I_TRAIN_FAIL")
    return
  end

  local agl, pt = aglOf(u)
  if agl and pt then
    local now = timer.getTime()

    -- 用最近约 1 秒的高度采样估算下降率（m/s，正数=下降）
    table.insert(S.hist, { t = now, y = pt.y })
    while #S.hist > 0 and now - S.hist[1].t > 1.0 do
      table.remove(S.hist, 1)
    end
    local vs = 0
    if #S.hist >= 2 then
      local first = S.hist[1]
      local dt = now - first.t
      if dt > 0 then
        vs = (first.y - pt.y) / dt
        if vs < 0 then vs = 0 end
      end
    end

    if not S.airborne and agl > CFG.AIRBORNE_AGL then
      S.airborne = true
      trigger.action.outText(
        string.format("起飞成功！从%s起飞，飞往库塔伊西机场并安全降落。", S.startAirport), 10)
      env.info(string.format("[起降训练] 已起飞 agl=%.1f", agl))
    end

    if agl >= CFG.LANDED_AGL then
      S.airVs = vs
    end

    local inz = inZone(pt)

    if CFG.DEBUG and now - S.lastDebug > 2 then
      S.lastDebug = now
      env.info(string.format("[起降训练] agl=%.1f inZone=%s vs=%.2f airVs=%.2f",
        agl, tostring(inz), vs, S.airVs))
    end

    if S.airborne and inz and agl < CFG.LANDED_AGL then
      if S.groundTime == 0 then
        S.groundTime = now
        S.touchSink = S.airVs
        env.info(string.format("[起降训练] 接地下沉率 %.2f m/s", S.touchSink))
      elseif now - S.groundTime >= CFG.LANDED_HOLD then
        local ratio = lifeRatio(u)
        local bodyScore = math.floor(ratio * 100 + 0.5)
        local sink = S.touchSink or 0
        local penalty = 0
        if sink > CFG.SINK_GOOD then
          penalty = math.floor((sink - CFG.SINK_GOOD) * CFG.SINK_PENALTY + 0.5)
        end
        local score = bodyScore - penalty
        if score < 0 then score = 0 end
        finish(string.format(
          "作业完成！机体损伤 %.2f%%  接地 %.1f m/s（扣 %d）  得分 %d / 100",
          (1 - ratio) * 100, sink, penalty, score), "I_TRAIN_DONE")
        return
      end
    else
      S.groundTime = 0
    end
  end

  S.pollId = timer.scheduleFunction(poll, nil, timer.getTime() + CFG.POLL)
end

env.info("[起降训练] 脚本已加载")
S.pollId = timer.scheduleFunction(poll, nil, timer.getTime() + 0.5)
