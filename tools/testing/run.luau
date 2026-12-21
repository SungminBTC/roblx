--[[
	Test entry point for the Lune runtime. From the repository root:

	  lune run tools/testing/run.luau              all games and packages
	  lune run tools/testing/run.luau drive_model  only tests whose name contains the text
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")

local ROOTS = { "packages", "games" }
local TOOLS = "tools/testing/"

local globals = {
	assert = assert,
	coroutine = coroutine,
	error = error,
	getmetatable = getmetatable,
	ipairs = ipairs,
	math = math,
	next = next,
	pairs = pairs,
	pcall = pcall,
	rawget = rawget,
	rawset = rawset,
	select = select,
	setmetatable = setmetatable,
	string = string,
	table = table,
	tonumber = tonumber,
	tostring = tostring,
	type = type,
	unpack = unpack,
}

local host = { globals = globals, print = print }

function host.read(path)
	return fs.readFile(path)
end

function host.exists(path)
	return fs.isFile(path) or fs.isDir(path)
end

function host.list(path)
	local names = fs.readDir(path)
	table.sort(names)
	local entries = {}
	for i, name in ipairs(names) do
		entries[i] = { name = name, isDir = fs.isDir(path .. "/" .. name) }
	end
	return entries
end

function host.load(source, name, environment)
	return luau.load(source, { debugName = name, environment = environment, injectGlobals = false })
end

function host.decodeJson(text)
	return serde.decode("json", text)
end

local function tool(name, ...)
	return host.load(host.read(TOOLS .. name), name, globals)(...)
end

local RobloxTypes = tool("RobloxTypes.luau")
local RobloxWorld = tool("RobloxWorld.luau", RobloxTypes)
local Runner = tool("Runner.luau", host, RobloxWorld)

process.exit(Runner.runAll(ROOTS, process.args[1]) and 0 or 1)
