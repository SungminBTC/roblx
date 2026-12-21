--[[
	Create
	Builds an Instance from a property table. `Parent` is always assigned last so
	that the instance is fully configured before it becomes visible or replicates.
]]

local function Create(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in pairs(properties) do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

return Create
