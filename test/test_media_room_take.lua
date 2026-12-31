-- The room and the sound machine: a start from programming or the Hatch Volume takes the sound machine's own room from
-- whatever holds it, as picking it in Navigator does. A start on the device or in the Hatch app takes a free room only.
--
-- Run from the driver root:
--   make test
-- or:
--   ./test/run_test.sh test_media_room_take.lua

require("c4_shim")
require("c4_local")
require("drivers-common-public.global.handlers")
local T = require("testlib")

local realListen = RegisterVariableListener

local HERE = debug.getinfo(1, "S").source:match("@(.*[/\\])") or "./"
local ROOM, HATCH, MUSIC, TV = 292, "2839", "500", "600"
local COORD_BINDING = 6001
local SELECTED, AUDIO, POWER = 1000, 1001, 1010
-- What holds the room: a video source never sets the audio device.
local FREE = { [SELECTED] = "0", [AUDIO] = "0", [POWER] = "1" }
local OFF = { [SELECTED] = "0", [AUDIO] = "0", [POWER] = "0" }
local HELD_BY_MUSIC = { [SELECTED] = MUSIC, [AUDIO] = MUSIC, [POWER] = "1" }
local HELD_BY_TV = { [SELECTED] = TV, [AUDIO] = "0", [POWER] = "1" }
local HELD_BY_HATCH = { [SELECTED] = HATCH, [AUDIO] = HATCH, [POWER] = "1" }
-- An off room that still names the TV, which a ROOM_OFF could turn on.
local OFF_TV_SELECTED = { [SELECTED] = TV, [AUDIO] = "0", [POWER] = "0" }

Properties["Driver Status"] = ""

local roomVars, sent, onSelected
--- Whether the room turned the Hatch on since it was last off. A room off then turns it off too, whatever holds the room,
--- before the send returns, as a controller does (OS 4.3.0, 2026-12-16).
local hatchOn

--- Puts the room in a state, telling the driver's watch when the selected device changes.
local function setRoom(vars)
  local before = roomVars and roomVars[SELECTED]
  roomVars = { [SELECTED] = vars[SELECTED], [AUDIO] = vars[AUDIO], [POWER] = vars[POWER] }
  if onSelected and before ~= roomVars[SELECTED] then
    onSelected(ROOM, SELECTED, roomVars[SELECTED])
  end
end

function C4:RoomGetId()
  return ROOM
end
function C4:GetProxyDevices()
  return HATCH
end
-- The amplifier child isn't resolved, so nothing is hidden.
function C4:GetBoundPartner()
  return 0
end
function C4:GetDeviceVariable(_, var)
  return roomVars[var]
end
function C4:FireEvent() end
local configInfo = C4.GetDriverConfigInfo
function C4:GetDriverConfigInfo(section)
  return section == "minimum_os_version" and "3.3.0" or configInfo(self, section)
end
function C4:GetVersionInfo()
  return { version = "3.3.0.0-res" }
end
function C4:SendToDevice(id, command)
  if command == "SELECT_AUDIO_DEVICE" then
    sent[#sent + 1] = id == ROOM and "select" or "select in " .. tostring(id)
    hatchOn = true
    setRoom(HELD_BY_HATCH)
  elseif command == "ROOM_OFF" then
    sent[#sent + 1] = id == ROOM and "room off" or "room off in " .. tostring(id)
    setRoom(OFF)
    if hatchOn then
      hatchOn = false
      ReceivedFromProxy(5001, "OFF", {})
      ReceivedFromProxy(5002, "OFF", {})
    end
  end
end

local function pushState(playing, online)
  ReceivedFromProxy(COORD_BINDING, "UPDATE_STATE", {
    state = SerializeSafe({ online = online ~= false, isPlaying = playing, soundId = 1 }),
    sounds = SerializeSafe({ { id = 1, title = "Rain" } }),
    favorites = SerializeSafe({ { id = 7, name = "Bedtime" } }),
  })
end

--- The driver as it starts, with the room in `room` and nothing heard from the account yet.
local function load(room)
  onSelected, sent, roomVars, hatchOn = nil, {}, nil, false
  setRoom(room)
  ShimDofileBuild(HERE .. "../drivers/hatch_media/driver.lua", "oss")
  function RegisterVariableListener(_, _, callback)
    onSelected = callback
  end
  function SendToProxy(binding, command, params)
    if binding == COORD_BINDING and command == "ENTITY_COMMAND" then
      sent[#sent + 1] = DeserializeSafe(params.body).command
    end
  end
  OnDriverInit()
  OnDriverLateInit("DIT_ADDED")
end

--- The driver running and idle for a while, with the room in `room`.
local function idle(room)
  load(FREE)
  pushState(false)
  CancelTimer("LogMode")
  ShimFireTimers()
  setRoom(room)
  sent = {}
end

local function log()
  return table.concat(sent, ", ")
end

local STARTS = {
  {
    name = "Play Sound",
    command = "play",
    run = function()
      EC.Play_Sound({ Sound = "Rain" })
    end,
  },
  {
    name = "Play Favorite",
    command = "favorite",
    run = function()
      EC.Play_Favorite({ Favorite = "Bedtime" })
    end,
  },
  {
    name = "Hatch Volume",
    run = function()
      ReceivedFromProxy(COORD_BINDING, "TAKE_ROOM", {})
    end,
  },
}

local TAKES = {
  { name = "a free room", room = FREE, want = "select" },
  { name = "a room playing music", room = HELD_BY_MUSIC, want = "room off, select" },
  { name = "a room watching TV", room = HELD_BY_TV, want = "room off, select" },
  { name = "a room that is off", room = OFF, want = "select" },
  { name = "a room that is off with the TV still selected", room = OFF_TV_SELECTED, want = "select" },
  { name = "a room the Hatch already holds", room = HELD_BY_HATCH, want = "" },
}

for _, start in ipairs(STARTS) do
  T.section(start.name .. " takes the room")
  for _, case in ipairs(TAKES) do
    idle(case.room)
    start.run()
    local want = case.want
    if start.command then
      want = want == "" and start.command or want .. ", " .. start.command
    end
    T.eq(case.name, log(), want)
    sent = {}
    pushState(true)
    T.eq("and playing sends nothing more", log(), "")
    T.eq("the Hatch holds the room", roomVars[SELECTED], HATCH)
  end
end

T.section("A sound or favorite that isn't on the device takes nothing")
idle(HELD_BY_TV)
EC.Play_Sound({ Sound = "Gone" })
EC.Play_Favorite({ Favorite = "Gone" })
T.eq("the TV keeps the room", log(), "")

T.section("The room's selected device is added back")
do
  idle(HELD_BY_HATCH)
  RegisterVariableListener = realListen
  package.loaded["lib.variable-listeners"] = nil
  local director = require("variable_fake").install({
    [ROOM] = { variables = { [tostring(SELECTED)] = { name = "CURRENT_SELECTED_DEVICE", value = HATCH } } },
  })
  ShimDofileBuild(HERE .. "../drivers/hatch_media/driver.lua", "oss")
  OnDriverInit()
  OnDriverLateInit("DIT_ADDED")
  director.add(ROOM, SELECTED, HATCH)
  T.truthy("it is listened to again", director.listening(ROOM, SELECTED))

  director.set(ROOM, SELECTED, TV)
  pushState(true)
  sent = {}
  director.add(ROOM, SELECTED, TV)
  T.eq("the source it already named doesn't stop a Hatch started from its app", log(), "")
  director.set(ROOM, SELECTED, MUSIC)
  T.eq("a switch to another one does", log(), "stop")
end

T.section("A start while the Hatch or its account is offline takes nothing")
for _, start in ipairs(STARTS) do
  idle(HELD_BY_TV)
  ReceivedFromProxy(COORD_BINDING, "UPDATE_DISCONNECT", {})
  start.run()
  T.eq(start.name .. " leaves the room on the TV", log(), start.command or "")
  T.eq("and the TV holds it", roomVars[SELECTED], TV)
end

--- A sound or favorite picked on the Hatch's screens in the room.
local function pick(command, name, value)
  ReceivedFromProxy(5001, command, {
    NAVID = "nav",
    SEQ = "1",
    ROOMID = tostring(ROOM),
    ARGS = string.format('<args><arg name="%s">%s</arg></args>', name, value),
  })
end

local PICKS = {
  { name = "A sound", command = "play", args = { "PlaySound", "soundId", "1" } },
  { name = "A favorite", command = "favorite", args = { "PlayFavorite", "favoriteId", "7" } },
}

for _, picked in ipairs(PICKS) do
  T.section(picked.name .. " picked in Navigator")
  idle(HELD_BY_TV)
  pick(unpack(picked.args))
  T.eq("takes the room from the TV", log(), "room off, select, " .. picked.command)

  idle(HELD_BY_TV)
  ReceivedFromProxy(COORD_BINDING, "UPDATE_DISCONNECT", {})
  pick(unpack(picked.args))
  T.eq("leaves the room on the TV while the account is offline", log(), picked.command)
  T.eq("and the TV holds it", roomVars[SELECTED], TV)

  idle(HELD_BY_TV)
  pushState(false, false)
  pick(unpack(picked.args))
  T.eq("leaves the room on the TV while the Hatch is offline", log(), picked.command)
  T.eq("and the TV holds it", roomVars[SELECTED], TV)
end

T.section("A Hatch Volume off right after its on releases the room at once")
idle(HELD_BY_TV)
ReceivedFromProxy(COORD_BINDING, "TAKE_ROOM", {})
pushState(true)
sent = {}
ReceivedFromProxy(COORD_BINDING, "EXPECT_STOP", {})
pushState(true)
T.eq("a late playing report changes nothing", log(), "")
pushState(false)
T.eq("the stop releases it", sent[1], "room off")

T.section("A Hatch Volume on right after its off keeps the room")
idle(FREE)
pushState(true)
sent = {}
ReceivedFromProxy(COORD_BINDING, "EXPECT_STOP", {})
ReceivedFromProxy(COORD_BINDING, "TAKE_ROOM", {})
pushState(false)
pushState(true)
T.eq("the late stop report changes nothing", log(), "")

T.section("A start on the device or in the Hatch app takes a free room only")
for _, case in ipairs({
  { name = "a free room", room = FREE, want = "select" },
  { name = "a room playing music", room = HELD_BY_MUSIC, want = "" },
  { name = "a room watching TV", room = HELD_BY_TV, want = "" },
  { name = "a room that is off", room = OFF, want = "select" },
}) do
  idle(case.room)
  pushState(true)
  T.eq(case.name, log(), case.want)
end

T.section("The first state after a driver update takes a free room only")
for _, case in ipairs({
  { name = "a free room", room = FREE, want = "select" },
  { name = "a room playing music", room = HELD_BY_MUSIC, want = "" },
  { name = "a room watching TV", room = HELD_BY_TV, want = "" },
}) do
  load(case.room)
  sent = {}
  pushState(true)
  T.eq(case.name, log(), case.want)
end

T.section("A reconnect leaves the room alone")
idle(FREE)
pushState(true)
ReceivedFromProxy(COORD_BINDING, "UPDATE_DISCONNECT", {})
setRoom(HELD_BY_TV)
sent = {}
pushState(true)
T.eq("the TV keeps the room", log(), "")

for _, start in ipairs(STARTS) do
  T.section(start.name .. " right after another source took the room")
  idle(FREE)
  pushState(true)
  setRoom(HELD_BY_TV)
  T.eq("the TV stops the Hatch", sent[#sent], "stop")
  sent = {}
  start.run()
  T.eq(
    "the Hatch takes the room back",
    log(),
    start.command and "room off, select, " .. start.command or "room off, select"
  )
  sent = {}
  pushState(false)
  pushState(true)
  T.eq("the first stop's late report changes nothing", log(), "")
  T.falsy("the yield to the TV is over", Timer["YieldRoom"])
  CancelTimer("YieldRoom")
  CancelTimer("LogMode")
  ShimFireTimers()
  sent = {}
  pushState(false)
  T.eq("a later stop on the device releases the room", sent[1], "room off")

  idle(FREE)
  pushState(true)
  start.run()
  sent = {}
  ReceivedFromProxy(5001, "OFF", {})
  T.eq("an off pressed after it still stops the Hatch", log(), "stop")
end

T.finish()
