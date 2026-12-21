-- PartFactory: creates smooth, anchored, pre-configured parts for the world builders.

local PartFactory = {}

function PartFactory.folder(parent, name)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

--[[
	options (all optional):
	  className    defaults to "Part"
	  material     defaults to SmoothPlastic
	  shape        Enum.PartType
	  anchored     defaults to true
	  collide      defaults to false
	  touch        defaults to true
	  massless     defaults to false
]]
function PartFactory.part(parent, name, size, cframe, color, options)
	options = options or {}
	local part = Instance.new(options.className or "Part")
	part.Name = name
	part.Anchored = options.anchored ~= false
	part.CanCollide = options.collide == true
	part.CanTouch = options.touch ~= false
	part.Massless = options.massless == true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = options.material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if options.shape then
		part.Shape = options.shape
	end
	part.Parent = parent
	return part
end

return PartFactory
