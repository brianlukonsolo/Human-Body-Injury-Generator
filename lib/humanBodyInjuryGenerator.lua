local catalog = require("lib.humanBodyInjuryCatalog")

local M = {
  _VERSION = "2.0.0",
}

local RNG_MODULUS = 2147483647
local RNG_MULTIPLIER = 48271

local function timeSeed()
  if type(os) == "table" and type(os.time) == "function" then
    return os.time()
  end
  return 1
end

local function clone(value, seen)
  if type(value) ~= "table" then
    return value
  end

  seen = seen or {}
  if seen[value] then
    return seen[value]
  end

  local copy = {}
  seen[value] = copy
  for key, item in pairs(value) do
    copy[clone(key, seen)] = clone(item, seen)
  end
  return copy
end

local function copyArray(values)
  local result = {}
  for index = 1, #values do
    result[index] = values[index]
  end
  return result
end

local function expectTable(value, name)
  if value == nil then
    return {}
  end
  if type(value) ~= "table" then
    error((name or "value") .. " must be a table", 3)
  end
  return value
end

local function probability(value, name, default)
  if value == nil then
    return default
  end
  if type(value) ~= "number" or value < 0 or value > 1 then
    error((name or "probability") .. " must be a number between 0 and 1", 3)
  end
  return value
end

local function normalizeSeed(seed)
  if seed == nil then
    seed = timeSeed()
  end
  if type(seed) ~= "number" then
    error("seed must be a number", 3)
  end

  seed = math.floor(seed) % RNG_MODULUS
  if seed <= 0 then
    seed = 1
  end
  return seed
end

function M.newRandom(seed)
  local state = normalizeSeed(seed)
  local rng = {}

  function rng:random()
    state = (state * RNG_MULTIPLIER) % RNG_MODULUS
    return state / RNG_MODULUS
  end

  function rng:integer(minimum, maximum)
    if type(minimum) ~= "number" or type(maximum) ~= "number" then
      error("minimum and maximum must be numbers", 2)
    end
    minimum = math.floor(minimum)
    maximum = math.floor(maximum)
    if minimum > maximum then
      error("minimum must not be greater than maximum", 2)
    end
    return minimum + math.floor(self:random() * (maximum - minimum + 1))
  end

  function rng:boolean(chance)
    chance = probability(chance, "chance", 0.5)
    return self:random() < chance
  end

  function rng:getState()
    return state
  end

  function rng:setState(newState)
    state = normalizeSeed(newState)
    return state
  end

  return rng
end

local defaultRng = M.newRandom(timeSeed())

local function asRng(candidate, fallback)
  if candidate == nil then
    return fallback
  end
  if type(candidate) == "function" then
    local callback = candidate
    return {
      random = function()
        local value = callback()
        if type(value) ~= "number" or value < 0 or value >= 1 then
          error("custom random function must return a number in [0, 1)", 3)
        end
        return value
      end,
    }
  end
  if type(candidate) ~= "table" or type(candidate.random) ~= "function" then
    error("rng must be a random function or an object with a random method", 3)
  end
  return candidate
end

local function nextRandom(rng)
  local value = rng:random()
  if type(value) ~= "number" or value < 0 or value >= 1 then
    error("rng:random() must return a number in [0, 1)", 3)
  end
  return value
end

function M.seedRandomGenerator(seed)
  defaultRng = M.newRandom(seed)
  return defaultRng:getState()
end

function M.randomBoolean(chance, rng)
  chance = probability(chance, "chance", 0.5)
  return nextRandom(asRng(rng, defaultRng)) < chance
end

-- Compatibility helper. For n > 0, true has a 1 / (n + 1) chance; n = 0 is false.
function M.generateRandomTrueOrFalse(unlikelyhoodChanceOfBoolTrueAsInt, rng)
  local chance = 0.5
  if unlikelyhoodChanceOfBoolTrueAsInt ~= nil then
    local value = unlikelyhoodChanceOfBoolTrueAsInt
    if type(value) ~= "number" or value < 0 or value ~= math.floor(value) then
      error("unlikelyhoodChanceOfBoolTrueAsInt must be a non-negative integer", 2)
    end
    chance = value == 0 and 0 or 1 / (value + 1)
  end
  return M.randomBoolean(chance, rng)
end

local function regionFor(value)
  if catalog.regions[value] then
    return value
  end
  return catalog.bodyPartToRegion[value]
end

function M.getBodyParts(profile)
  profile = profile or "classic"
  if not catalog.profiles[profile] then
    error("unknown body profile: " .. tostring(profile), 2)
  end
  return copyArray(catalog.profiles[profile])
end

function M.getInjuryCatalog(bodyPartOrRegion)
  if bodyPartOrRegion == nil then
    return clone(catalog.regions)
  end

  local region = regionFor(bodyPartOrRegion)
  if not region then
    error("unknown body part or region: " .. tostring(bodyPartOrRegion), 2)
  end
  return clone(catalog.regions[region])
end

local function severityMatches(filter, severity)
  if filter == nil then
    return true
  end
  if type(filter) == "string" then
    return filter == severity
  end
  if type(filter) ~= "table" then
    error("severity must be a string or table", 3)
  end
  if filter[severity] == true then
    return true
  end
  for index = 1, #filter do
    if filter[index] == severity then
      return true
    end
  end
  return false
end

local function selectTemplate(region, options, rng)
  local templates = options.catalog or catalog.regions[region]
  if type(templates) ~= "table" or #templates == 0 then
    error("injury catalog for " .. region .. " must be a non-empty array", 3)
  end

  local totalWeight = 0
  local matchCount = 0
  if options.name ~= nil and (type(options.name) ~= "string" or options.name == "") then
    error("injury name must be a non-empty string", 3)
  end
  for index = 1, #templates do
    local template = templates[index]
    if type(template) ~= "table" or type(template.name) ~= "string" or template.name == "" then
      error("every injury template must have a non-empty name", 3)
    end
    if
      template.severity ~= nil
      and (type(template.severity) ~= "string" or template.severity == "")
    then
      error("injury template severity must be a non-empty string", 3)
    end
    local weight = template.weight == nil and 1 or template.weight
    if type(weight) ~= "number" or weight < 0 then
      error("injury weights must be non-negative numbers", 3)
    end
    if
      weight > 0
      and (options.name == nil or options.name == template.name)
      and severityMatches(options.severity, template.severity or "unspecified")
    then
      totalWeight = totalWeight + weight
      matchCount = matchCount + 1
    end
  end

  if matchCount == 0 then
    local detail = options.name and (" named '" .. tostring(options.name) .. "'") or ""
    error("no matching " .. region .. " injury" .. detail, 3)
  end

  local roll = nextRandom(rng) * totalWeight
  local upperBound = 0
  local lastMatch
  for index = 1, #templates do
    local template = templates[index]
    local weight = template.weight == nil and 1 or template.weight
    if
      weight > 0
      and (options.name == nil or options.name == template.name)
      and severityMatches(options.severity, template.severity or "unspecified")
    then
      lastMatch = template
      upperBound = upperBound + weight
      if roll < upperBound then
        return template
      end
    end
  end
  return lastMatch
end

local function resolveFlag(value, rng)
  if value == nil then
    return false
  end
  if type(value) == "boolean" then
    return value
  end
  return nextRandom(rng) < probability(value, "injury flag probability")
end

local function generateInjury(region, options, fallbackRng)
  options = expectTable(options, "options")
  local rng = asRng(options.rng, fallbackRng)
  local template = selectTemplate(region, options, rng)
  local isFatal = resolveFlag(template.fatal, rng)
  if options.allowFatal == false then
    isFatal = false
  end
  local isShellshocked = resolveFlag(template.shellshocked, rng)

  return {
    name = template.name,
    severity = template.severity or "unspecified",
    region = region,
    source = "generated",
    isFatal = isFatal,
    isBleeding = resolveFlag(template.bleeding, rng),
    isShellshocked = isShellshocked,
    isShellShocked = isShellshocked,
    isInPain = resolveFlag(template.pain, rng),
  }
end

function M.generateInjury(bodyPartOrRegion, options)
  local region = regionFor(bodyPartOrRegion)
  if not region then
    error("unknown body part or region: " .. tostring(bodyPartOrRegion), 2)
  end
  return generateInjury(region, options, defaultRng)
end

local generatorRegions = {
  getRandomLegInjury = "leg",
  getRandomArmInjury = "arm",
  getRandomTorsoInjury = "torso",
  getRandomShoulderInjury = "shoulder",
  getRandomNeckInjury = "neck",
  getRandomHeadInjury = "head",
  getRandomHandInjury = "hand",
  getRandomFootInjury = "foot",
  getRandomPelvisInjury = "pelvis",
}

for functionName, region in pairs(generatorRegions) do
  local targetRegion = region
  M[functionName] = function(options)
    return generateInjury(targetRegion, options, defaultRng)
  end
end

local function normalizeBodyParts(options)
  if options.bodyParts == nil then
    return M.getBodyParts(options.profile or "classic"), options.profile or "classic"
  end
  if type(options.bodyParts) ~= "table" or #options.bodyParts == 0 then
    error("bodyParts must be a non-empty array", 3)
  end

  local result = {}
  local seen = {}
  for index = 1, #options.bodyParts do
    local bodyPart = options.bodyParts[index]
    if not catalog.bodyPartToRegion[bodyPart] then
      error("unknown body part: " .. tostring(bodyPart), 3)
    end
    if seen[bodyPart] then
      error("duplicate body part: " .. bodyPart, 3)
    end
    seen[bodyPart] = true
    result[index] = bodyPart
  end
  return result, "custom"
end

local function concreteBoolean(value, name)
  if value == nil then
    return false
  end
  if type(value) ~= "boolean" then
    error(name .. " must be a boolean", 3)
  end
  return value
end

local function normalizeCustomInjury(injury, region)
  if type(injury) ~= "table" then
    error("injury must be a table", 3)
  end
  if type(injury.name) ~= "string" or injury.name == "" then
    error("injury.name must be a non-empty string", 3)
  end
  if injury.severity ~= nil and (type(injury.severity) ~= "string" or injury.severity == "") then
    error("injury.severity must be a non-empty string", 3)
  end
  if injury.source ~= nil and (type(injury.source) ~= "string" or injury.source == "") then
    error("injury.source must be a non-empty string", 3)
  end

  local shellshocked = injury.isShellshocked
  if shellshocked == nil then
    shellshocked = injury.isShellShocked
  end
  shellshocked = concreteBoolean(shellshocked, "injury.isShellshocked")

  local result = {
    name = injury.name,
    severity = injury.severity or "custom",
    region = region,
    source = injury.source or "custom",
    isFatal = concreteBoolean(injury.isFatal, "injury.isFatal"),
    isBleeding = concreteBoolean(injury.isBleeding, "injury.isBleeding"),
    isShellshocked = shellshocked,
    isShellShocked = shellshocked,
    isInPain = concreteBoolean(injury.isInPain, "injury.isInPain"),
  }
  if injury.metadata ~= nil then
    if type(injury.metadata) ~= "table" then
      error("injury.metadata must be a table", 3)
    end
    result.metadata = clone(injury.metadata)
  end
  return result
end

local function methodArguments(self, first, second, third)
  if first == self then
    return second, third
  end
  return first, second
end

local function methodArgument(self, first, second)
  if first == self then
    return second
  end
  return first
end

local function inlineText(value)
  return (tostring(value):gsub("[%c]+", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function humanizeIdentifier(value)
  local text = inlineText(value):gsub("(%l)(%u)", "%1 %2")
  return (text:gsub("^%l", string.upper))
end

local function padRight(value, width)
  value = tostring(value)
  if #value >= width then
    return value
  end
  return value .. string.rep(" ", width - #value)
end

local function padCenter(value, width)
  value = tostring(value)
  if #value >= width then
    return value
  end
  local left = math.floor((width - #value) / 2)
  return string.rep(" ", left) .. value .. string.rep(" ", width - #value - left)
end

local function truncate(value, width)
  value = tostring(value):gsub("[%c]+", " ")
  if #value <= width then
    return value
  end
  if width <= 3 then
    return value:sub(1, width)
  end
  return value:sub(1, width - 3) .. "..."
end

local function wrapText(value, width)
  local text = inlineText(value)
  local lines = {}
  while #text > width do
    local breakAt = width
    for index = width, 1, -1 do
      if text:sub(index, index) == " " then
        breakAt = index - 1
        break
      end
    end
    if breakAt < 1 then
      breakAt = width
    end
    lines[#lines + 1] = text:sub(1, breakAt)
    text = text:sub(breakAt + 1):gsub("^%s+", "")
  end
  lines[#lines + 1] = text
  return lines
end

local function reportWidth(value)
  if value == nil then
    return 100
  end
  if type(value) ~= "number" or value ~= math.floor(value) or value < 72 or value > 160 then
    error("report width must be an integer between 72 and 160", 3)
  end
  return value
end

local function boxRule(width, character)
  return "+" .. string.rep(character or "-", width - 2) .. "+"
end

local function boxLine(value, width, alignment)
  local innerWidth = width - 4
  value = truncate(value or "", innerWidth)
  if alignment == "center" then
    value = padCenter(value, innerWidth)
  else
    value = padRight(value, innerWidth)
  end
  return "| " .. value .. " |"
end

local function boxWrappedLines(value, width)
  local result = {}
  local lines = wrapText(value, width - 4)
  for index = 1, #lines do
    result[#result + 1] = boxLine(lines[index], width)
  end
  return result
end

local function tableRule(widths, character)
  local parts = {}
  for index = 1, #widths do
    parts[index] = string.rep(character or "-", widths[index] + 2)
  end
  return "+" .. table.concat(parts, "+") .. "+"
end

local function tableLine(values, widths)
  local cells = {}
  for index = 1, #widths do
    cells[index] = " "
      .. padRight(truncate(values[index] or "", widths[index]), widths[index])
      .. " "
  end
  return "|" .. table.concat(cells, "|") .. "|"
end

local function reportPriority(summary, isAlive)
  if not isAlive then
    return "DECEASED"
  end
  if summary.fatal > 0 or (summary.bySeverity.critical or 0) > 0 then
    return "CRITICAL"
  end
  if (summary.bySeverity.severe or 0) > 0 or summary.bleeding > 0 or summary.shellshocked > 0 then
    return "URGENT"
  end
  if (summary.bySeverity.moderate or 0) > 0 or summary.painful > 0 then
    return "ATTENTION"
  end
  if summary.totalInjuries > 0 then
    return "MINOR"
  end
  return "CLEAR"
end

local function assessmentText(priority, summary, causeOfDeath)
  local injuryWord = summary.totalInjuries == 1 and "injury" or "injuries"
  if priority == "DECEASED" then
    return "Subject is deceased. Recorded cause of death: " .. inlineText(causeOfDeath) .. "."
  elseif priority == "CRITICAL" then
    return "Critical trauma is present across "
      .. summary.totalInjuries
      .. " recorded "
      .. injuryWord
      .. ". Immediate intervention is required."
  elseif priority == "URGENT" then
    return "Serious clinical indicators are present across "
      .. summary.totalInjuries
      .. " recorded "
      .. injuryWord
      .. ". Prompt treatment is recommended."
  elseif priority == "ATTENTION" then
    return summary.totalInjuries
      .. " non-critical "
      .. injuryWord
      .. (summary.totalInjuries == 1 and " requires" or " require")
      .. " assessment, treatment, and continued observation."
  elseif priority == "MINOR" then
    return summary.totalInjuries
      .. " minor "
      .. injuryWord
      .. " recorded. Monitor the subject for any change in condition."
  end
  return "No injuries or adverse clinical indicators are currently recorded."
end

function M.getHumanBody(options)
  options = expectTable(options, "options")
  local bodyParts, profile = normalizeBodyParts(options)
  local bodyRng
  if options.rng ~= nil then
    bodyRng = asRng(options.rng)
  elseif options.seed ~= nil then
    bodyRng = M.newRandom(options.seed)
  else
    bodyRng = M.newRandom(defaultRng:integer(1, RNG_MODULUS - 1))
  end

  local humanBody = {
    isAlive = true,
    causeOfDeath = "n/a",
    causesOfDeath = {},
    profile = profile,
    bodyParts = copyArray(bodyParts),
    injuryChance = probability(options.injuryChance, "injuryChance", 0.25),
    body = {},
    injuries = {},
    rng = bodyRng,
  }

  local callbacks = {
    onInjury = options.onInjury,
    onDeath = options.onDeath,
    onHeal = options.onHeal,
  }
  local nextInjuryId = 0
  local usedInjuryIds = {}

  local function activeBodyPart(bodyPart)
    if not humanBody.injuries[bodyPart] then
      error("body part is not present on this body: " .. tostring(bodyPart), 3)
    end
    return catalog.bodyPartToRegion[bodyPart]
  end

  local function recordInjury(bodyPart, injury, requestedId)
    if requestedId ~= nil then
      if
        type(requestedId) ~= "number"
        or requestedId < 1
        or requestedId ~= math.floor(requestedId)
      then
        error("injury id must be a positive integer", 3)
      end
      if usedInjuryIds[requestedId] then
        error("duplicate injury id: " .. requestedId, 3)
      end
      nextInjuryId = math.max(nextInjuryId, requestedId)
      injury.id = requestedId
    else
      repeat
        nextInjuryId = nextInjuryId + 1
      until not usedInjuryIds[nextInjuryId]
      injury.id = nextInjuryId
    end
    usedInjuryIds[injury.id] = true
    injury.bodyPart = bodyPart
    humanBody.injuries[bodyPart][#humanBody.injuries[bodyPart] + 1] = injury

    local becameDead = false
    if injury.isFatal then
      humanBody.causesOfDeath[#humanBody.causesOfDeath + 1] = injury.name
      if humanBody.isAlive then
        humanBody.isAlive = false
        humanBody.causeOfDeath = injury.name
        becameDead = true
      end
    end

    if callbacks.onInjury then
      callbacks.onInjury(humanBody, clone(injury))
    end
    if becameDead and callbacks.onDeath then
      callbacks.onDeath(humanBody, clone(injury))
    end
    return injury
  end

  for index = 1, #bodyParts do
    local bodyPart = bodyParts[index]
    local region = catalog.bodyPartToRegion[bodyPart]
    local part = { name = bodyPart, region = region }
    humanBody.injuries[bodyPart] = {}
    humanBody.body[bodyPart] = part
    part.injure = function(first, second)
      local injuryOptions = methodArgument(part, first, second)
      return generateInjury(region, injuryOptions, bodyRng)
    end
  end

  humanBody.setCallbacks = function(first, second)
    local newCallbacks = methodArgument(humanBody, first, second)
    newCallbacks = expectTable(newCallbacks, "callbacks")
    local names = { "onInjury", "onDeath", "onHeal" }
    for index = 1, #names do
      local name = names[index]
      if newCallbacks[name] ~= nil and type(newCallbacks[name]) ~= "function" then
        error(name .. " must be a function", 2)
      end
      callbacks[name] = newCallbacks[name]
    end
  end

  humanBody.causeInjury = function(first, second, third)
    local bodyPart, injuryOptions = methodArguments(humanBody, first, second, third)
    injuryOptions = expectTable(injuryOptions, "options")
    local region = activeBodyPart(bodyPart)
    if not humanBody.isAlive and injuryOptions.allowAfterDeath ~= true then
      return nil, "subject is dead"
    end
    return recordInjury(bodyPart, generateInjury(region, injuryOptions, bodyRng))
  end

  humanBody.causeInjuries = function(first, second)
    local injuryOptions = methodArgument(humanBody, first, second)
    injuryOptions = expectTable(injuryOptions, "options")
    if not humanBody.isAlive and injuryOptions.allowAfterDeath ~= true then
      return {}, false
    end

    local selectedParts = injuryOptions.bodyParts or humanBody.bodyParts
    if type(selectedParts) ~= "table" then
      error("bodyParts must be an array", 2)
    end
    local chance = probability(injuryOptions.injuryChance, "injuryChance", humanBody.injuryChance)
    local maxInjuries = injuryOptions.maxInjuries or #selectedParts
    if
      type(maxInjuries) ~= "number"
      or maxInjuries < 0
      or maxInjuries ~= math.floor(maxInjuries)
    then
      error("maxInjuries must be a non-negative integer", 2)
    end

    local rng = asRng(injuryOptions.rng, bodyRng)
    local recorded = {}
    local anyFatal = false
    for index = 1, #selectedParts do
      if #recorded >= maxInjuries then
        break
      end
      local bodyPart = selectedParts[index]
      local region = activeBodyPart(bodyPart)
      if nextRandom(rng) < chance then
        local injury = recordInjury(bodyPart, generateInjury(region, injuryOptions, rng))
        recorded[#recorded + 1] = injury
        if injury.isFatal then
          anyFatal = true
          if injuryOptions.stopOnFatal == true then
            break
          end
        end
      end
    end
    return recorded, anyFatal
  end

  humanBody.applyInjury = function(first, second, third, fourth)
    local bodyPart, injury = methodArguments(humanBody, first, second, third)
    local applyOptions
    if first == humanBody then
      applyOptions = fourth
    else
      applyOptions = third
    end
    applyOptions = expectTable(applyOptions, "options")
    local region = activeBodyPart(bodyPart)
    if not humanBody.isAlive and applyOptions.allowAfterDeath ~= true then
      return nil, "subject is dead"
    end
    return recordInjury(bodyPart, normalizeCustomInjury(injury, region), applyOptions.id)
  end

  humanBody.getInjuries = function(first, second)
    local bodyPart = methodArgument(humanBody, first, second)
    if bodyPart == nil then
      return clone(humanBody.injuries)
    end
    activeBodyPart(bodyPart)
    return clone(humanBody.injuries[bodyPart])
  end

  humanBody.healInjury = function(first, second, third, fourth)
    local bodyPart, selector
    local healAllMatches
    if first == humanBody then
      bodyPart, selector, healAllMatches = second, third, fourth
    else
      bodyPart, selector, healAllMatches = first, second, third
    end
    activeBodyPart(bodyPart)
    if
      type(selector) ~= "number"
      and type(selector) ~= "string"
      and type(selector) ~= "function"
    then
      error("selector must be an injury id, name, or predicate function", 2)
    end

    local list = humanBody.injuries[bodyPart]
    local removed = {}
    for index = #list, 1, -1 do
      local injury = list[index]
      local matches = (type(selector) == "number" and injury.id == selector)
        or (type(selector) == "string" and injury.name == selector)
        or (type(selector) == "function" and selector(clone(injury)) == true)
      if matches then
        table.remove(list, index)
        table.insert(removed, 1, injury)
        if callbacks.onHeal then
          callbacks.onHeal(humanBody, clone(injury))
        end
        if healAllMatches ~= true then
          break
        end
      end
    end
    return clone(removed)
  end

  humanBody.clearInjuries = function(first, second)
    local bodyPart = methodArgument(humanBody, first, second)
    local removed = {}
    local parts = bodyPart and { bodyPart } or humanBody.bodyParts
    for partIndex = 1, #parts do
      local part = parts[partIndex]
      activeBodyPart(part)
      local list = humanBody.injuries[part]
      for injuryIndex = 1, #list do
        removed[#removed + 1] = list[injuryIndex]
        if callbacks.onHeal then
          callbacks.onHeal(humanBody, clone(list[injuryIndex]))
        end
      end
      humanBody.injuries[part] = {}
    end
    return clone(removed)
  end

  humanBody.revive = function(first, second)
    local removeFatalInjuries = methodArgument(humanBody, first, second)
    if removeFatalInjuries == true then
      for index = 1, #humanBody.bodyParts do
        local bodyPart = humanBody.bodyParts[index]
        local list = humanBody.injuries[bodyPart]
        for injuryIndex = #list, 1, -1 do
          if list[injuryIndex].isFatal then
            if callbacks.onHeal then
              callbacks.onHeal(humanBody, clone(list[injuryIndex]))
            end
            table.remove(list, injuryIndex)
          end
        end
      end
    end
    humanBody.isAlive = true
    humanBody.causeOfDeath = "n/a"
    humanBody.causesOfDeath = {}
    return humanBody
  end

  humanBody.reset = function()
    for index = 1, #humanBody.bodyParts do
      humanBody.injuries[humanBody.bodyParts[index]] = {}
    end
    humanBody.isAlive = true
    humanBody.causeOfDeath = "n/a"
    humanBody.causesOfDeath = {}
    nextInjuryId = 0
    usedInjuryIds = {}
    return humanBody
  end

  humanBody.getSummary = function()
    local summary = {
      isAlive = humanBody.isAlive,
      causeOfDeath = humanBody.causeOfDeath,
      totalInjuries = 0,
      fatal = 0,
      bleeding = 0,
      shellshocked = 0,
      painful = 0,
      bySeverity = {},
      byBodyPart = {},
    }
    for index = 1, #humanBody.bodyParts do
      local bodyPart = humanBody.bodyParts[index]
      local list = humanBody.injuries[bodyPart]
      summary.byBodyPart[bodyPart] = #list
      for injuryIndex = 1, #list do
        local injury = list[injuryIndex]
        summary.totalInjuries = summary.totalInjuries + 1
        summary.bySeverity[injury.severity] = (summary.bySeverity[injury.severity] or 0) + 1
        if injury.isFatal then
          summary.fatal = summary.fatal + 1
        end
        if injury.isBleeding then
          summary.bleeding = summary.bleeding + 1
        end
        if injury.isShellshocked then
          summary.shellshocked = summary.shellshocked + 1
        end
        if injury.isInPain then
          summary.painful = summary.painful + 1
        end
      end
    end
    return summary
  end

  humanBody.toTable = function()
    return {
      version = M._VERSION,
      profile = humanBody.profile,
      bodyParts = copyArray(humanBody.bodyParts),
      injuryChance = humanBody.injuryChance,
      isAlive = humanBody.isAlive,
      causeOfDeath = humanBody.causeOfDeath,
      causesOfDeath = clone(humanBody.causesOfDeath),
      injuries = clone(humanBody.injuries),
    }
  end

  local function clinicalSigns(injury)
    local signs = {}
    if injury.isBleeding then
      signs[#signs + 1] = "Bleeding"
    end
    if injury.isShellshocked then
      signs[#signs + 1] = "Shell shock"
    end
    if injury.isInPain then
      signs[#signs + 1] = "Pain"
    end
    if injury.isFatal then
      signs[#signs + 1] = "Fatal"
    end
    return #signs > 0 and table.concat(signs, ", ") or "None"
  end

  local function injuryGroupKey(injury)
    return table.concat({
      injury.name,
      injury.severity,
      tostring(injury.isBleeding),
      tostring(injury.isShellshocked),
      tostring(injury.isInPain),
      tostring(injury.isFatal),
    }, "\31")
  end

  local function collectReportRows(reportOptions)
    local rows = {}
    local ordinal = 0
    for partIndex = 1, #humanBody.bodyParts do
      local bodyPart = humanBody.bodyParts[partIndex]
      local list = humanBody.injuries[bodyPart]
      if #list == 0 and reportOptions.includeEmptyParts == true then
        rows[#rows + 1] = {
          ordinal = "-",
          bodyPart = bodyPart,
          injury = nil,
          ids = {},
          count = 0,
        }
      elseif reportOptions.groupDuplicates == false then
        for injuryIndex = 1, #list do
          ordinal = ordinal + 1
          rows[#rows + 1] = {
            ordinal = ordinal,
            bodyPart = bodyPart,
            injury = list[injuryIndex],
            ids = { list[injuryIndex].id },
            count = 1,
          }
        end
      else
        local groups = {}
        local order = {}
        for injuryIndex = 1, #list do
          local injury = list[injuryIndex]
          local key = injuryGroupKey(injury)
          if not groups[key] then
            groups[key] = { injury = injury, ids = {}, count = 0 }
            order[#order + 1] = key
          end
          local group = groups[key]
          group.count = group.count + 1
          group.ids[#group.ids + 1] = injury.id
        end
        for groupIndex = 1, #order do
          local group = groups[order[groupIndex]]
          ordinal = ordinal + 1
          rows[#rows + 1] = {
            ordinal = ordinal,
            bodyPart = bodyPart,
            injury = group.injury,
            ids = group.ids,
            count = group.count,
          }
        end
      end
    end
    return rows
  end

  local function rowMarker(row, reportOptions)
    if reportOptions.includeIds ~= true then
      return tostring(row.ordinal)
    end
    local ids = {}
    for index = 1, #row.ids do
      ids[index] = tostring(row.ids[index])
    end
    return #ids > 0 and table.concat(ids, ",") or "-"
  end

  local function injuryLabel(row)
    if not row.injury then
      return "None recorded"
    end
    if row.count > 1 then
      return inlineText(row.injury.name) .. " x" .. row.count
    end
    return inlineText(row.injury.name)
  end

  local function compactMedicalReport(subject, reportOptions)
    local summary = humanBody.getSummary()
    local priority = reportPriority(summary, humanBody.isAlive)
    local rows = collectReportRows(reportOptions)
    local width = reportWidth(reportOptions.width)
    local lines = {}

    if subject then
      lines[#lines + 1] = truncate("SUBJECT  : " .. subject, width)
    end
    lines[#lines + 1] = "STATUS   : " .. (humanBody.isAlive and "ALIVE" or "DEAD")
    lines[#lines + 1] = "PRIORITY : " .. priority
    lines[#lines + 1] = "PROFILE  : " .. string.upper(humanBody.profile)
    if not humanBody.isAlive then
      lines[#lines + 1] = truncate("CAUSE    : " .. humanBody.causeOfDeath, width)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "INJURY DETAILS"
    lines[#lines + 1] = string.rep("-", width)

    if #rows == 0 then
      lines[#lines + 1] = "No injuries recorded."
    else
      for index = 1, #rows do
        local row = rows[index]
        if row.injury then
          local severity = reportOptions.includeSeverity == false and ""
            or " [" .. string.upper(row.injury.severity) .. "]"
          lines[#lines + 1] = truncate(
            rowMarker(row, reportOptions)
              .. ". "
              .. humanizeIdentifier(row.bodyPart)
              .. " - "
              .. injuryLabel(row)
              .. severity,
            width
          )
          lines[#lines + 1] = truncate("   Clinical signs: " .. clinicalSigns(row.injury), width)
        else
          lines[#lines + 1] = "- " .. humanizeIdentifier(row.bodyPart) .. ": None recorded"
        end
      end
    end

    lines[#lines + 1] = string.rep("-", width)
    lines[#lines + 1] = "CLINICAL SUMMARY"
    lines[#lines + 1] = "Total: "
      .. summary.totalInjuries
      .. " | Bleeding: "
      .. summary.bleeding
      .. " | Painful: "
      .. summary.painful
      .. " | Shell shock: "
      .. summary.shellshocked
      .. " | Fatal: "
      .. summary.fatal
    local assessmentLines =
      wrapText("ASSESSMENT: " .. assessmentText(priority, summary, humanBody.causeOfDeath), width)
    for index = 1, #assessmentLines do
      lines[#lines + 1] = assessmentLines[index]
    end
    return table.concat(lines, "\n")
  end

  local function detailedMedicalReport(subject, reportOptions)
    local width = reportWidth(reportOptions.width)
    local summary = humanBody.getSummary()
    local priority = reportPriority(summary, humanBody.isAlive)
    local rows = collectReportRows(reportOptions)
    local lines = {}

    lines[#lines + 1] = boxRule(width, "=")
    lines[#lines + 1] = boxLine("MEDICAL ASSESSMENT REPORT", width, "center")
    lines[#lines + 1] = boxLine("TRAUMA SIMULATION RECORD", width, "center")
    lines[#lines + 1] = boxRule(width, "=")
    lines[#lines + 1] = boxLine(padRight("Subject", 13) .. ": " .. subject, width)
    lines[#lines + 1] =
      boxLine(padRight("Status", 13) .. ": " .. (humanBody.isAlive and "ALIVE" or "DEAD"), width)
    lines[#lines + 1] = boxLine(padRight("Priority", 13) .. ": " .. priority, width)
    lines[#lines + 1] = boxLine(
      padRight("Profile", 13)
        .. ": "
        .. string.upper(humanBody.profile)
        .. " ("
        .. #humanBody.bodyParts
        .. " body parts)",
      width
    )
    if not humanBody.isAlive then
      lines[#lines + 1] =
        boxLine(padRight("Cause of death", 13) .. ": " .. humanBody.causeOfDeath, width)
    end

    lines[#lines + 1] = boxRule(width, "-")
    lines[#lines + 1] = boxLine("CLINICAL SUMMARY", width)
    lines[#lines + 1] = boxLine(
      "Total: "
        .. summary.totalInjuries
        .. " | Bleeding: "
        .. summary.bleeding
        .. " | Painful: "
        .. summary.painful
        .. " | Shell shock: "
        .. summary.shellshocked
        .. " | Fatal: "
        .. summary.fatal,
      width
    )

    lines[#lines + 1] = boxRule(width, "-")
    lines[#lines + 1] = boxLine("INJURY DETAILS", width)
    if #rows == 0 then
      lines[#lines + 1] = boxLine("No injuries recorded.", width)
      lines[#lines + 1] = boxRule(width, "-")
    else
      local includeSeverity = reportOptions.includeSeverity ~= false
      local markerWidth = reportOptions.includeIds == true and 7 or 4
      local bodyPartWidth = 16
      local severityWidth = includeSeverity and 10 or 0
      local columnCount = includeSeverity and 5 or 4
      local fixedWidth = markerWidth + bodyPartWidth + severityWidth
      local flexibleWidth = width - (3 * columnCount + 1) - fixedWidth
      local injuryWidth = math.floor(flexibleWidth * 0.46)
      local signsWidth = flexibleWidth - injuryWidth
      local widths = { markerWidth, bodyPartWidth, injuryWidth }
      local headings = {
        reportOptions.includeIds == true and "IDs" or "No.",
        "Body part",
        "Injury",
      }
      if includeSeverity then
        widths[#widths + 1] = severityWidth
        headings[#headings + 1] = "Severity"
      end
      widths[#widths + 1] = signsWidth
      headings[#headings + 1] = "Clinical signs"

      lines[#lines + 1] = tableRule(widths, "-")
      lines[#lines + 1] = tableLine(headings, widths)
      lines[#lines + 1] = tableRule(widths, "=")
      for index = 1, #rows do
        local row = rows[index]
        local values = {
          rowMarker(row, reportOptions),
          humanizeIdentifier(row.bodyPart),
          injuryLabel(row),
        }
        if includeSeverity then
          values[#values + 1] = row.injury and string.upper(row.injury.severity) or "-"
        end
        values[#values + 1] = row.injury and clinicalSigns(row.injury) or "-"
        lines[#lines + 1] = tableLine(values, widths)
      end
      lines[#lines + 1] = tableRule(widths, "-")
    end

    lines[#lines + 1] = boxLine("ASSESSMENT", width)
    local assessmentLines =
      boxWrappedLines(assessmentText(priority, summary, humanBody.causeOfDeath), width)
    for index = 1, #assessmentLines do
      lines[#lines + 1] = assessmentLines[index]
    end
    lines[#lines + 1] = boxRule(width, "-")
    lines[#lines + 1] =
      boxLine("Generated by Human Body Injury Generator v" .. M._VERSION, width, "center")
    lines[#lines + 1] = boxRule(width, "=")
    return table.concat(lines, "\n")
  end

  humanBody.generateMedicalReport = function(first, second)
    local reportOptions = methodArgument(humanBody, first, second)
    reportOptions = expectTable(reportOptions, "options")
    local layout = reportOptions.layout or "compact"
    if layout == "compact" then
      return compactMedicalReport(nil, reportOptions)
    elseif layout == "detailed" then
      local subject = reportOptions.subject == nil and "Unknown"
        or inlineText(reportOptions.subject)
      return detailedMedicalReport(subject, reportOptions)
    end
    error("report layout must be 'compact' or 'detailed'", 2)
  end

  humanBody.getPrettyMedicalReport = function(first, second, third)
    local name, reportOptions = methodArguments(humanBody, first, second, third)
    reportOptions = expectTable(reportOptions, "options")
    name = name == nil and "Unknown" or inlineText(name)
    local layout = reportOptions.layout or "detailed"
    if layout == "detailed" then
      return detailedMedicalReport(name, reportOptions)
    elseif layout == "compact" then
      return compactMedicalReport(name, reportOptions)
    end
    error("report layout must be 'compact' or 'detailed'", 2)
  end

  return humanBody
end

function M.restoreHumanBody(snapshot, options)
  if type(snapshot) ~= "table" then
    error("snapshot must be a table", 2)
  end
  options = expectTable(options, "options")
  local bodyOptions = clone(options)
  local restoredCallbacks = {
    onInjury = bodyOptions.onInjury,
    onDeath = bodyOptions.onDeath,
    onHeal = bodyOptions.onHeal,
  }
  bodyOptions.onInjury = nil
  bodyOptions.onDeath = nil
  bodyOptions.onHeal = nil
  if snapshot.profile and catalog.profiles[snapshot.profile] then
    bodyOptions.profile = snapshot.profile
    bodyOptions.bodyParts = nil
  else
    bodyOptions.bodyParts = snapshot.bodyParts
  end
  bodyOptions.injuryChance = snapshot.injuryChance or bodyOptions.injuryChance
  local body = M.getHumanBody(bodyOptions)

  local parts = snapshot.bodyParts or body.bodyParts
  local injuries = snapshot.injuries or {}
  for partIndex = 1, #parts do
    local bodyPart = parts[partIndex]
    local list = injuries[bodyPart] or {}
    for injuryIndex = 1, #list do
      body.applyInjury(bodyPart, list[injuryIndex], {
        allowAfterDeath = true,
        id = list[injuryIndex].id,
      })
    end
  end
  body.isAlive = snapshot.isAlive ~= false
  body.causeOfDeath = snapshot.causeOfDeath or "n/a"
  body.causesOfDeath = clone(snapshot.causesOfDeath or {})
  body:setCallbacks(restoredCallbacks)
  return body
end

return M
