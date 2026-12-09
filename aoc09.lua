-- Day 9: Peaceful Parlor
--
-- Model: the board is a grid of tiles, and between every two neighboring
-- tiles there is an edge. A trace is fully described by which of its four
-- edges are connected, so the whole puzzle is about finding the state of
-- every edge. Each edge is "on" (connected), "off" (not connected) or "unknown".
--
-- Edges are stored once, shared by the two tiles they separate:
--
--   edges.horizontal[r][c]  between tile (r, c) and the tile to its right (r, c + 1)
--   edges.vertical[r][c]    between tile (r, c) and the tile below it (r + 1, c)
--
-- Indices go from 0, so that the edges along the border of the board exist
-- too: edges.horizontal[r][0] is left of column 1, edges.vertical[0][c] is
-- above row 1. Border edges are always "off".

local UP = { dr = -1, dc = 0 }
local RIGHT = { dr = 0, dc = 1 }
local DOWN = { dr = 1, dc = 0 }
local LEFT = { dr = 0, dc = -1 }
local DIRECTIONS = { UP, RIGHT, DOWN, LEFT }
UP.opposite, DOWN.opposite = DOWN, UP
LEFT.opposite, RIGHT.opposite = RIGHT, LEFT

-- Each trace shape, with the two directions it connects to, its base print
-- time in microseconds, and how to draw it
local SHAPES = {
	["|"] = { connects = { UP, DOWN }, printTime = 2, drawing = "│" },
	["-"] = { connects = { LEFT, RIGHT }, printTime = 3, drawing = "─" },
	["F"] = { connects = { DOWN, RIGHT }, printTime = 5, drawing = "╭" },
	["7"] = { connects = { DOWN, LEFT }, printTime = 7, drawing = "╮" },
	["L"] = { connects = { UP, RIGHT }, printTime = 11, drawing = "╰" },
	["J"] = { connects = { UP, LEFT }, printTime = 13, drawing = "╯" },
}

---------------------------------------------------------------------------
-- The board
---------------------------------------------------------------------------

-- traceCount is the number of tiles that are not obstructions: the length of
-- the single loop of part 2
local board = { tiles = {}, traceCount = 0 }
for line in io.lines(arg[1]) do
	local row = {}
	for tile in line:gmatch(".") do
		table.insert(row, tile)
		if tile ~= "#" then board.traceCount = board.traceCount + 1 end
	end
	table.insert(board.tiles, row)
end
board.height = #board.tiles
board.width = #board.tiles[1]

-- Iterates over the positions r, c of every tile on the board, row by row
local function allTiles()
	local r, c = 1, 0
	return function()
		c = c + 1
		if c > board.width then r, c = r + 1, 1 end
		if r <= board.height then return r, c end
	end
end

-- The tile at (r, c); outside the board behaves like an obstruction
local function tileAt(r, c)
	return board.tiles[r] and board.tiles[r][c] or "#"
end

---------------------------------------------------------------------------
-- The edges
---------------------------------------------------------------------------

local edges = { horizontal = {}, vertical = {} }

-- The table and indices of the edge on one side of tile (r, c)
local function locateEdge(r, c, direction)
	if direction == RIGHT then return edges.horizontal, r, c end
	if direction == LEFT then return edges.horizontal, r, c - 1 end
	if direction == DOWN then return edges.vertical, r, c end
	return edges.vertical, r - 1, c -- UP
end

local function getEdge(r, c, direction)
	local grid, i, j = locateEdge(r, c, direction)
	return grid[i][j]
end

local function setEdge(r, c, direction, state)
	local grid, i, j = locateEdge(r, c, direction)
	grid[i][j] = state
end

-- The initial edges: "off" around obstructions and the border of the board, set
-- by the shape of undamaged traces, "unknown" between two damaged traces
for r = 0, board.height do
	edges.horizontal[r], edges.vertical[r] = {}, {}
	for c = 0, board.width do
		edges.horizontal[r][c], edges.vertical[r][c] = "unknown", "unknown"
	end
end

for r, c in allTiles() do
	local tile = board.tiles[r][c]
	for _, direction in ipairs(DIRECTIONS) do
		if tile == "#" or tileAt(r + direction.dr, c + direction.dc) == "#" then
			setEdge(r, c, direction, "off")
		end
	end

	local shape = SHAPES[tile]
	if shape then
		for _, direction in ipairs(DIRECTIONS) do setEdge(r, c, direction, "off") end
		for _, direction in ipairs(shape.connects) do setEdge(r, c, direction, "on") end
	end
end

---------------------------------------------------------------------------
-- Deduction rule 1: traces connect in exactly two directions
--
-- If two edges of a tile are "on", the other two must be "off". If two are "off",
-- the other two must be "on".
---------------------------------------------------------------------------

local function countEdges(r, c)
	local on, off = 0, 0
	for _, direction in ipairs(DIRECTIONS) do
		local state = getEdge(r, c, direction)
		if state == "on" then on = on + 1 end
		if state == "off" then off = off + 1 end
	end
	return on, off
end

-- Applies the rule once to every tile; returns whether any edge changed.
-- Obstructions have no "unknown" edge, so the rule leaves them alone
local function applyTwoConnectionsRule()
	local changed = false
	for r, c in allTiles() do
		local on, off = countEdges(r, c)
		local fillWith = nil
		if on == 2 then fillWith = "off" end
		if off == 2 then fillWith = "on" end

		if fillWith then
			for _, direction in ipairs(DIRECTIONS) do
				if getEdge(r, c, direction) == "unknown" then
					setEdge(r, c, direction, fillWith)
					changed = true
				end
			end
		end
	end
	return changed
end

---------------------------------------------------------------------------
-- Deduction rule 2 (part 2): all traces form a single loop
--
-- Before connecting two tiles, follow the path from one of them. If it leads
-- to the other, the connection would close a loop; unless that loop goes
-- through every trace on the board, the edge must be "off".
---------------------------------------------------------------------------

-- Whether connecting tile (r, c) to its neighbor in the given direction would
-- close a loop, that is whether following the "on" edges from (r, c) leads to
-- that neighbor. Returns the length of that loop in tiles, or nil. A tile has
-- at most two "on" edges, so the only tile the walk can revisit is the start:
-- the path is then already a closed loop, which the neighbor is not part of
local function loopsBack(startR, startC, direction)
	local targetR, targetC = startR + direction.dr, startC + direction.dc
	local r, c, length, cameFrom = startR, startC, 1, nil
	while true do
		local step = nil
		for _, d in ipairs(DIRECTIONS) do
			if d ~= cameFrom and getEdge(r, c, d) == "on" then step = d end
		end
		if not step then return nil end
		r, c = r + step.dr, c + step.dc
		length = length + 1
		if r == targetR and c == targetC then return length end
		if r == startR and c == startC then return nil end
		cameFrom = step.opposite
	end
end

-- Applies the rule once to every "unknown" edge, visiting each through the
-- tile on its left or above it; returns whether any edge changed. Rule 1 is
-- stuck when this runs, so a tile with an "unknown" edge has at most one
-- "on" edge: it is the end of a path
local function applySingleLoopRule()
	local changed = false
	for r, c in allTiles() do
		for _, direction in ipairs({ RIGHT, DOWN }) do
			if getEdge(r, c, direction) == "unknown" then
				local loopLength = loopsBack(r, c, direction)
				if loopLength and loopLength < board.traceCount then
					setEdge(r, c, direction, "off")
					changed = true
				end
			end
		end
	end
	return changed
end

---------------------------------------------------------------------------
-- Printing
---------------------------------------------------------------------------

-- The shape of tile (r, c), if all its edges are known and it is a trace
local function shapeOf(r, c)
	local on, off = countEdges(r, c)
	if on ~= 2 or off ~= 2 then return nil end
	for _, shape in pairs(SHAPES) do
		local first, second = shape.connects[1], shape.connects[2]
		if getEdge(r, c, first) == "on" and getEdge(r, c, second) == "on" then return shape end
	end
end

local function positionFactor(r, c)
	local tilesFromTop, tilesFromLeft = r - 1, c - 1
	return 1 + tilesFromTop + 1000 * tilesFromLeft
end

-- Obstructions and undeduced traces match no shape, so they cost nothing
local function totalPrintTime()
	local total = 0
	for r, c in allTiles() do
		local shape = shapeOf(r, c)
		if shape then total = total + shape.printTime * positionFactor(r, c) end
	end
	return total
end

-- Draws the board with box-drawing characters: obstructions are "█" and
-- traces whose shape is not deduced yet are "·"
local function drawBoard()
	local row = {}
	for r, c in allTiles() do
		local shape = shapeOf(r, c)
		if shape then table.insert(row, shape.drawing)
		elseif board.tiles[r][c] == "#" then table.insert(row, "█")
		else table.insert(row, "·") end

		if c == board.width then
			print(table.concat(row))
			row = {}
		end
	end
end

---------------------------------------------------------------------------
-- Solving
---------------------------------------------------------------------------

-- Part 1: deduce as much as possible from the two connections rule alone
while applyTwoConnectionsRule() do end
print("Part 1:", totalPrintTime())

-- Part 2: whenever the first rule is stuck, the single loop rule unblocks it
-- ("or" only tries the second rule when the first changed nothing)
while applyTwoConnectionsRule() or applySingleLoopRule() do end
drawBoard()
print("Part 2:", totalPrintTime())
