local regions = {}

do
	local rows = {}
	for line in io.lines "aoc10.txt" do
		if line == "" then
			table.insert(regions, rows)
			rows = {}
		else
			local row = {}
		    for c in line:gmatch(".") do
		       	table.insert(row, c)
		    end
		    table.insert(rows, row)
		end
	end
	table.insert(regions, rows)
end

local function neighbours(r,c)
	return coroutine.wrap(function()
		coroutine.yield(r + 1, c)
		coroutine.yield(r, c + 1)
		coroutine.yield(r - 1, c)
		coroutine.yield(r, c - 1)
	end)
end

local function toShelter(region, startr, startc)
	local dists = {}
	for i = 1,#region do
		dists[i] = {}
	end

	dists[startr][startc] = 0
	local queue = {{startr,startc}}
	local queuei = 1

	while queuei <= #queue do
		local pos = queue[queuei]
		local d = dists[pos[1]][pos[2]]
		if region[pos[1]][pos[2]] == "S" then
			return d
		end

		for nr, nc in neighbours(pos[1], pos[2]) do
			local n = region[nr][nc]
			local dn = dists[nr][nc]
			if (n == "." or n == "S") and dn == nil then
				dists[nr][nc] = d + 1
				table.insert(queue, {nr,nc})
			end
		end
		queuei = queuei + 1
	end
end

local function doRegion(region)
	local sum = 0
    for r = 1, #region do
        for c = 1, #region[1] do
            if region[r][c] == "@" then
                sum = sum + toShelter(region, r, c)
            end
        end
    end
	return sum
end

local product = 1
for i,v in ipairs(regions) do
	product = product * doRegion(v)
end
print(product)
