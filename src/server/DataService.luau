local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Profile = require(Shared.Profile)
local Lease = require(Shared.Lease)
local Settings = require(script.Parent.Settings)
local HttpService = game:GetService("HttpService")
local DataService = {}
DataService.__index = DataService

function DataService.new()
	local self = setmetatable({ sessions = {}, cloud = Settings.EnableCloudSaves }, DataService)
	if self.cloud then
		self.store = game:GetService("DataStoreService"):GetDataStore(Settings.StoreName)
	end
	return self
end
local function updateWithRetry(store, key, transform)
	for attempt = 1, 3 do
		local ok, result = pcall(store.UpdateAsync, store, key, transform)
		if ok then
			return true, result
		end
		if attempt < 3 then
			task.wait(0.5 * 2 ^ (attempt - 1))
		end
	end
	return false, nil
end
function DataService:load(player)
	local token = HttpService:GenerateGUID(false)
	local data = Profile.new()
	if self.cloud then
		local ok, record = updateWithRetry(self.store, "u_" .. player.UserId, function(old)
			if not Lease.canAcquire(old, token, os.time()) then
				return nil
			end
			local decoded = if old == nil then Profile.new() else Profile.decode(old.Data)
			if not decoded then
				return nil
			end
			return {
				Data = decoded,
				Lock = { Token = token, Expires = os.time() + Settings.LeaseSeconds },
			}
		end)
		if not ok or not Lease.owns(record, token) then
			return nil, "Save unavailable or character already in use. Please rejoin."
		end
		data = Profile.decode(record.Data)
		if not data then
			return nil, "Profile schema unavailable."
		end
	end
	local session = {
		data = data,
		token = token,
		busy = false,
		closing = false,
		lastSave = os.clock(),
		lastSuccess = os.clock(),
	}
	self.sessions[player] = session
	return session
end
function DataService:save(player, release)
	local s = self.sessions[player]
	if not s or s.busy then
		return false
	end
	if not self.cloud then
		if release then
			self.sessions[player] = nil
		end
		return true
	end
	-- Decode clones and validates the snapshot before yielding to the cloud.
	local snapshot = Profile.decode(s.data)
	if not snapshot then
		return false
	end
	s.busy = true
	local ok, record = updateWithRetry(self.store, "u_" .. player.UserId, function(old)
		if release and type(old) == "table" and old.Lock == nil and old.Released == s.token then
			return old
		end
		if not Lease.owns(old, s.token) then
			return nil
		end
		return {
			Data = snapshot,
			Released = if release then s.token else nil,
			Lock = if release then nil else { Token = s.token, Expires = os.time() + Settings.LeaseSeconds },
		}
	end)
	s.busy = false
	if ok and record and (release or Lease.owns(record, s.token)) then
		s.lastSuccess = os.clock()
		if release then
			self.sessions[player] = nil
		end
		return true
	end
	-- Freeze immediately on uncertain save/ownership; never keep earning on a stale lease.
	s.closing = true
	if player.Parent then
		player:Kick("Saving interrupted. Please rejoin to protect your character.")
	end
	return false
end
function DataService:close(player)
	local s = self.sessions[player]
	if not s then
		return
	end
	s.closing = true
	local deadline = os.clock() + 20
	while s.busy and os.clock() < deadline do
		task.wait(0.1)
	end
	if not s.busy then
		self:save(player, true)
	end
end
function DataService:start()
	task.spawn(function()
		while true do
			task.wait(5)
			for player, s in self.sessions do
				if not s.closing and not s.busy and os.clock() - s.lastSave >= Settings.SaveInterval then
					s.lastSave = os.clock()
					task.spawn(function()
						self:save(player, false)
					end)
				end
			end
		end
	end)
end
return DataService
