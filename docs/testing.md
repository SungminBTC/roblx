# Testing

```bash
lune run tools/testing/run.luau               # everything
lune run tools/testing/run.luau drive_model   # only matching test names
```

Tests run without Roblox Studio. `tools/testing` provides an in-memory Roblox environment that mounts a game through its real `default.project.json`, so a wrong path or name fails here too.

## Writing a test

Add a `*.spec.luau` file to the game's `tests` folder:

```lua
return function(t)
	local Config = t.require("ReplicatedStorage", "Shared", "Config")

	t.test("the race has at least one lap", function()
		t.expect.truthy(Config.TOTAL_LAPS >= 1)
	end)
end
```

| Helper | Purpose |
| --- | --- |
| `t.require(service, ...)` | Loads a module by its path in the data model |
| `t.expect.equal(actual, expected, label?)` | Exact comparison |
| `t.expect.near(actual, expected, tolerance?, label?)` | Numeric comparison |
| `t.expect.truthy(value, label?)` | Any truthy value |
| `t.newWorld()` | A fresh environment for running real scripts |

A world can run whole sessions:

```lua
local world = t.newWorld()
world:startServer()
local player = world:addPlayer("Mina", true) -- true: this player runs the client scripts
world:startClient()
world.keys[Enum.KeyCode.W] = true
world:run(5) -- simulated seconds
```

`games/paw-drift/tests/race.spec.luau` uses this to drive a full three-lap race.

## Limits

The environment covers only what the games use. Accessing an unknown class, property or enum item is an error, which also catches typos. If a game needs something new, add it to `RobloxWorld.luau` or `RobloxTypes.luau`.

There are no collisions, rendering or network latency. Check these in Studio:

- Wall and kart contact
- Appearance and readability on a real phone
- Two players at once, using Studio's local server test
