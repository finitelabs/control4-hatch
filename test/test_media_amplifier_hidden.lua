-- The sound machine's amplifier is hidden in a room that lists it as a second source, and no other room is told: a room
-- that is told also stores whether each light in the project shows there.
--
-- Run from the driver root:
--   make test
-- or:
--   ./test/run_test.sh test_media_amplifier_hidden.lua

require("c4_shim")
require("c4_local")
local T = require("testlib")

local HERE = debug.getinfo(1, "S").source:match("@(.*[/\\])") or "./"
local BEDROOM, OFFICE, KITCHEN = 10, 11, 12
local AMP, READDED_AMP = 2040, 2050
local COORD_BINDING = 6001

Properties["Driver Status"] = ""

-- What the rooms are bound to and hide, which outlives the driver.
local amp, boundTo, hidden, told
local function project()
  amp, boundTo, hidden, told = AMP, {}, {}, {}
end

function C4:RoomGetId()
  return BEDROOM
end
function C4:GetProxyDevices()
  return 2039
end
function C4:GetBoundPartner()
  return amp
end
function C4:GetBoundConsumerDevices(device, binding)
  return device == amp and binding == 7001 and boundTo or nil
end
function C4:GetDevicesByC4iName()
  return { [BEDROOM] = "Bedroom", [OFFICE] = "Office", [KITCHEN] = "Kitchen" }
end
function C4:GetDeviceVariable()
  return "0"
end
function C4:FireEvent() end
local configInfo = C4.GetDriverConfigInfo
function C4:GetDriverConfigInfo(section)
  return section == "minimum_os_version" and "3.3.0" or configInfo(self, section)
end
function C4:GetVersionInfo()
  return { version = "3.3.0.0-res" }
end
-- A room lists an amplifier bound to it that it doesn't hide, under Listen only (OS 4.3.0, 2026-12-16).
ShimSetUIRequest(function(room, request)
  if request == "GET_LISTEN_DEVICES" and boundTo[room] and not hidden[room .. ":" .. amp] then
    return string.format("<sources><source><id>%d</id><type>AUDIO_SELECTION</type></source></sources>", amp)
  end
  return "<sources></sources>"
end)
function C4:SendToDevice(room, command, params)
  if command == "SET_DEVICE_HIDDEN_STATE" then
    told[#told + 1] = string.format("%d %d %s", room, params.DEVICE_ID, tostring(params.IS_HIDDEN))
    hidden[room .. ":" .. params.DEVICE_ID] = params.IS_HIDDEN
  end
end

local function start()
  told = {}
  ShimDofileBuild(HERE .. "../drivers/hatch_media/driver.lua", "oss")
  OnDriverInit()
  OnDriverLateInit("DIT_ADDED")
end

local function pushState()
  ReceivedFromProxy(COORD_BINDING, "UPDATE_STATE", { state = SerializeSafe({ online = true, isPlaying = false }) })
end

T.section("A new sound machine is hidden in its room once its Audio End-Point is bound")
project()
start()
T.eq("bound to no room yet, no room is told", told, {})
boundTo = { [BEDROOM] = "Bedroom" }
pushState()
T.eq("the next state hides it in the bedroom only", told, { "10 2040 true" })
told = {}
pushState()
T.eq("and a later state tells nothing", told, {})

T.section("A start tells no room that already hides it")
start()
pushState()
T.eq("no room is told", told, {})

T.section("A start hides it where it is listed")
project()
boundTo = { [BEDROOM] = "Bedroom", [OFFICE] = "Office" }
start()
table.sort(told)
T.eq("in both rooms bound to it, not in the kitchen", told, { "10 2040 true", "11 2040 true" })

T.section("Binding another room later hides it there")
project()
boundTo = { [BEDROOM] = "Bedroom" }
start()
told = {}
boundTo[OFFICE] = "Office"
pushState()
T.eq("only the office is told", told, { "11 2040 true" })

T.section("A driver added again has a new amplifier, which is hidden too")
amp, boundTo = READDED_AMP, { [BEDROOM] = "Bedroom" }
start()
T.eq("the new one, in the bedroom", told, { "10 2050 true" })

T.section("An amplifier that isn't resolved yet tells no room")
project()
amp, boundTo = 0, { [BEDROOM] = "Bedroom" }
start()
T.eq("no room is told", told, {})

T.finish()
