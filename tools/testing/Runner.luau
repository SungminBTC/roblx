--[[
	Runner
	Mounts each project's default.project.json into a RobloxWorld and runs its
	tests/*.spec.luau files. A spec returns function(t) and registers cases with
	t.test(name, callback). See docs/testing.md.

	host: { read, exists, list, load, decodeJson, print, globals }
]]

local host, RobloxWorld = ...

local Runner = {}

-- Mirrors Rojo's file mapping for the subset of features this repository uses.
local SCRIPT_TYPES = {
	{ suffix = ".server.luau", className = "Script" },
	{ suffix = ".client.luau", className = "LocalScript" },
	{ suffix = ".luau", className = "ModuleScript" },
}

local function endsWith(text, suffix)
	return string.sub(text, -#suffix) == suffix
end

local function mountPath(world, parent, path)
	for _, entry in ipairs(host.list(path)) do
		local full = path .. "/" .. entry.name
		if entry.isDir then
			local folder = world.base.Instance.new("Folder")
			folder.Name = entry.name
			folder.Parent = parent
			mountPath(world, folder, full)
		else
			for _, kind in ipairs(SCRIPT_TYPES) do
				if endsWith(entry.name, kind.suffix) then
					local container = world.base.Instance.new(kind.className)
					container.Name = string.sub(entry.name, 1, -#kind.suffix - 1)
					assert(container.Name ~= "init", "The test runner does not support init files: " .. full)
					container.path = full
					-- Read now: Lune file access yields, which would stall simulated threads
					container.source = host.read(full)
					container.Parent = parent
					break
				end
			end
		end
	end
end

local function mountNode(world, parent, node, projectDir)
	if node["$path"] then
		mountPath(world, parent, projectDir .. "/" .. node["$path"])
	end
	for key, value in pairs(node["$properties"] or {}) do
		parent[key] = value
	end
	for name, child in pairs(node) do
		if string.sub(name, 1, 1) ~= "$" then
			local instance = parent:FindFirstChild(name)
			if instance == nil then
				instance = world.base.Instance.new(child["$className"] or "Folder")
				instance.Name = name
				instance.Parent = parent
			end
			mountNode(world, instance, child, projectDir)
		end
	end
end

local function newWorld(projectDir)
	local world = RobloxWorld.new(host, host.globals)
	local project = host.decodeJson(host.read(projectDir .. "/default.project.json"))
	mountNode(world, world.game, project.tree, projectDir)
	return world
end

local function show(value)
	return type(value) == "string" and string.format("%q", value) or tostring(value)
end

local expect = {}
function expect.equal(actual, expected, label)
	if actual ~= expected then
		error(string.format("%sexpected %s, got %s", label and label .. ": " or "", show(expected), show(actual)), 2)
	end
end
function expect.near(actual, expected, tolerance, label)
	if math.abs(actual - expected) > (tolerance or 1e-6) then
		local prefix = label and label .. ": " or ""
		error(string.format("%sexpected about %s, got %s", prefix, show(expected), show(actual)), 2)
	end
end
function expect.truthy(value, label)
	if not value then
		error(label or "expected a truthy value", 2)
	end
end

-- Returns passed, failed.
function Runner.runProject(projectDir, filter)
	local passed, failed = 0, 0
	local testsDir = projectDir .. "/tests"
	if not host.exists(testsDir) then
		return 0, 0
	end
	for _, entry in ipairs(host.list(testsDir)) do
		if endsWith(entry.name, ".spec.luau") then
			local path = testsDir .. "/" .. entry.name
			local world = newWorld(projectDir)
			local t = { expect = expect, world = world, game = world.game }
			function t.require(service, ...)
				local instance = world.game:GetService(service)
				for _, name in ipairs({ ... }) do
					instance = instance:WaitForChild(name)
				end
				return world:require(instance)
			end
			function t.newWorld()
				return newWorld(projectDir)
			end
			function t.test(name, callback)
				local label = path .. " > " .. name
				if filter and not string.find(label, filter, 1, true) then
					return
				end
				local ok, message = pcall(callback)
				if ok then
					passed += 1
					host.print("  ok    " .. label)
				else
					failed += 1
					host.print("  FAIL  " .. label .. "\n        " .. tostring(message))
				end
			end
			local env = {}
			for key, value in pairs(world.base) do
				env[key] = value
			end
			local ok, message = pcall(function()
				host.load(host.read(path), path, env)()(t)
			end)
			if not ok then
				failed += 1
				host.print("  FAIL  " .. path .. " could not run\n        " .. tostring(message))
			end
		end
	end
	return passed, failed
end

-- Runs every project directory in `roots` (such as "games"). Returns true on success.
function Runner.runAll(roots, filter)
	local passed, failed = 0, 0
	for _, root in ipairs(roots) do
		for _, entry in ipairs(host.list(root)) do
			local projectDir = root .. "/" .. entry.name
			if entry.isDir and host.exists(projectDir .. "/default.project.json") then
				host.print(projectDir)
				local ok, bad = Runner.runProject(projectDir, filter)
				passed += ok
				failed += bad
			end
		end
	end
	host.print(string.format("\n%d passed, %d failed", passed, failed))
	return failed == 0 and passed > 0
end

return Runner
