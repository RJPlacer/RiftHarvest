--!strict
-- Pure ownership decisions, used inside atomic DataStore UpdateAsync callbacks.
local Lease = {}
function Lease.canAcquire(record: any, token: string, now: number): boolean
	if record == nil then
		return true
	end
	if type(record) ~= "table" then
		return false
	end
	local lock = record.Lock
	if lock == nil then
		return true
	end
	return type(lock) == "table"
		and type(lock.Token) == "string"
		and type(lock.Expires) == "number"
		and lock.Expires == lock.Expires
		and (lock.Token == token or lock.Expires <= now)
end
function Lease.owns(record: any, token: string): boolean
	return type(record) == "table" and type(record.Lock) == "table" and record.Lock.Token == token
end
return table.freeze(Lease)
