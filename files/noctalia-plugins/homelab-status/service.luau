local HEADSCALE_URL = "https://headscale.ebra.dev/api/v1/node"
local HEADSCALE_TOKEN_FILE = "/run/secrets/enc_priv_headscale_widget_token"
-- comma separated node names, any node in neither list is ignored
local EXPECTED_UP_FILE = "/run/secrets/enc_priv_tailnet_expected_up"
local EXPECTED_DOWN_FILE = "/run/secrets/enc_priv_tailnet_expected_down"
local POLL_INTERVAL_MS = 30000

local headscalePending = false

local function readToken(path)
  local token, err = noctalia.readFile(path)
  if token == nil then
    return nil, err or "could not read token"
  end

  token = noctalia.string.trim(token)
  if token == "" then
    return nil, "token is empty"
  end

  return token, nil
end

local function readNames(path)
  local content, err = noctalia.readFile(path)
  if content == nil then
    return nil, err or ("could not read " .. path)
  end

  local names = {}
  for entry in string.gmatch(content, "[^,]+") do
    local name = noctalia.string.trim(entry)
    if name ~= "" then
      table.insert(names, name)
    end
  end
  return names, nil
end

local function findUnexpected(peers, expectedUp, expectedDown)
  local connected = {}
  for _, peer in ipairs(peers) do
    connected[peer.name] = peer.connected
  end

  -- a node missing from headscale counts as down
  local unexpected = {}
  for _, name in ipairs(expectedUp) do
    if not connected[name] then
      table.insert(unexpected, { name = name, connected = false })
    end
  end
  for _, name in ipairs(expectedDown) do
    if connected[name] then
      table.insert(unexpected, { name = name, connected = true })
    end
  end
  return unexpected
end

local function ipSortValue(peer)
  local ip = peer.ip or ""
  local lastOctet = string.match(ip, "(%d+)$")
  return tonumber(lastOctet) or math.huge
end

local function pollTailnet()
  if headscalePending then
    return
  end

  local token, tokenError = readToken(HEADSCALE_TOKEN_FILE)
  if token == nil then
    noctalia.state.set("tailnet", {
      status = "error",
      message = tokenError,
      peers = {},
      updatedAt = os.time(),
    })
    return
  end

  local expectedUp, upError = readNames(EXPECTED_UP_FILE)
  local expectedDown, downError = readNames(EXPECTED_DOWN_FILE)
  if expectedUp == nil or expectedDown == nil then
    noctalia.state.set("tailnet", {
      status = "error",
      message = upError or downError,
      peers = {},
      updatedAt = os.time(),
    })
    return
  end

  headscalePending = true
  local accepted = noctalia.http({
    url = HEADSCALE_URL,
    headers = {
      "Accept: application/json",
      "Authorization: Bearer " .. token,
    },
  }, function(response)
    headscalePending = false
    if not response.ok or response.status < 200 or response.status >= 300 then
      noctalia.state.set("tailnet", {
        status = "error",
        message = "HTTP " .. tostring(response.status or 0),
        peers = {},
        updatedAt = os.time(),
      })
      return
    end

    local decoded, decodeError = noctalia.json.decode(response.body)
    if decoded == nil or type(decoded.nodes) ~= "table" then
      noctalia.state.set("tailnet", {
        status = "error",
        message = decodeError or "response has no nodes array",
        peers = {},
        updatedAt = os.time(),
      })
      return
    end

    local peers = {}
    for _, node in ipairs(decoded.nodes) do
      local name = node.givenName or node.name or "unknown"
      if name ~= "headplane-agent" then
        local ip = ""
        if type(node.ipAddresses) == "table" and node.ipAddresses[1] ~= nil then
          ip = tostring(node.ipAddresses[1])
        end
        table.insert(peers, {
          name = tostring(name),
          ip = ip,
          connected = node.online == true,
        })
      end
    end

    table.sort(peers, function(a, b)
      local aValue = ipSortValue(a)
      local bValue = ipSortValue(b)
      if aValue == bValue then
        return a.name < b.name
      end
      return aValue < bValue
    end)

    noctalia.state.set("tailnet", {
      status = "ok",
      peers = peers,
      unexpected = findUnexpected(peers, expectedUp, expectedDown),
      updatedAt = os.time(),
    })
  end)

  if not accepted then
    headscalePending = false
    noctalia.state.set("tailnet", {
      status = "error",
      message = "request queue is full",
      peers = {},
      updatedAt = os.time(),
    })
  end
end

local function poll()
  pollTailnet()
end

noctalia.state.set("tailnet", { status = "loading", peers = {} })
noctalia.state.watch("refresh-tailnet", function()
  pollTailnet()
end)
noctalia.setUpdateInterval(POLL_INTERVAL_MS)
poll()

function update()
  poll()
end
