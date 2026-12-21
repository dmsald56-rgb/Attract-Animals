--!strict
-- BigNum: exact non-negative integers as canonical decimal strings (V6 §8 "Simulator number display
-- and saving"). Pure, no requires. Saves, remotes and comparisons use the string form; arithmetic uses
-- base-1000 limbs internally. Never convert a large value to a Luau number for game logic.
-- Canonical form: digits only, no leading zeros, zero is "0".

local BigNum = {}

export type Big = string

local BASE = 1000
-- Largest small factor/divisor accepted, so limb * k + carry stays exact in a double (< 2^53).
local MAX_SMALL = 1e12

local function toLimbs(s: string): { number }
	local limbs = {}
	local i = #s
	while i >= 1 do
		local j = math.max(1, i - 2)
		table.insert(limbs, tonumber(string.sub(s, j, i)) :: number)
		i = j - 1
	end
	return limbs
end

local function fromLimbs(limbs: { number }): string
	local n = #limbs
	while n > 1 and limbs[n] == 0 do
		limbs[n] = nil
		n -= 1
	end
	if n == 0 then
		return "0"
	end
	local parts = { tostring(limbs[n]) }
	for i = n - 1, 1, -1 do
		table.insert(parts, string.format("%03d", limbs[i]))
	end
	return table.concat(parts)
end

local function isSmall(k: any): boolean
	return type(k) == "number" and k == k and k >= 0 and k % 1 == 0 and k <= MAX_SMALL
end

function BigNum.isCanonical(s: any): boolean
	return type(s) == "string" and (s == "0" or string.match(s, "^[1-9]%d*$") ~= nil)
end

-- Strict parse of untrusted input (saves, remotes). Returns nil if not canonical.
function BigNum.parse(s: any): Big?
	if BigNum.isCanonical(s) then
		return s
	end
	return nil
end

-- From a non-negative integer number (exact up to 2^53).
function BigNum.from(n: number): Big
	assert(type(n) == "number" and n == n and n >= 0 and n % 1 == 0 and n < 2 ^ 53, "BigNum.from needs a safe non-negative integer")
	return string.format("%.0f", n)
end

-- 10^n as a Big.
function BigNum.pow10(n: number): Big
	assert(n >= 0 and n % 1 == 0, "pow10 needs a non-negative integer")
	return "1" .. string.rep("0", n)
end

function BigNum.compare(a: Big, b: Big): number
	if #a ~= #b then
		return if #a < #b then -1 else 1
	end
	if a == b then
		return 0
	end
	return if a < b then -1 else 1
end

function BigNum.lt(a: Big, b: Big): boolean
	return BigNum.compare(a, b) < 0
end

function BigNum.gte(a: Big, b: Big): boolean
	return BigNum.compare(a, b) >= 0
end

function BigNum.min(a: Big, b: Big): Big
	return if BigNum.compare(a, b) <= 0 then a else b
end

function BigNum.max(a: Big, b: Big): Big
	return if BigNum.compare(a, b) >= 0 then a else b
end

function BigNum.isZero(a: Big): boolean
	return a == "0"
end

function BigNum.add(a: Big, b: Big): Big
	local x, y = toLimbs(a), toLimbs(b)
	local out = {}
	local carry = 0
	for i = 1, math.max(#x, #y) do
		local s = (x[i] or 0) + (y[i] or 0) + carry
		out[i] = s % BASE
		carry = s // BASE
	end
	if carry > 0 then
		table.insert(out, carry)
	end
	return fromLimbs(out)
end

-- a - b, or nil when b > a (amounts never go negative).
function BigNum.sub(a: Big, b: Big): Big?
	if BigNum.compare(a, b) < 0 then
		return nil
	end
	local x, y = toLimbs(a), toLimbs(b)
	local out = {}
	local borrow = 0
	for i = 1, #x do
		local d = x[i] - (y[i] or 0) - borrow
		if d < 0 then
			d += BASE
			borrow = 1
		else
			borrow = 0
		end
		out[i] = d
	end
	return fromLimbs(out)
end

-- a * k for a small non-negative integer k (≤ 1e12).
function BigNum.mulSmall(a: Big, k: number): Big
	assert(isSmall(k), "mulSmall needs a small non-negative integer")
	if k == 0 or a == "0" then
		return "0"
	end
	local x = toLimbs(a)
	local out = {}
	local carry = 0
	for i = 1, #x do
		local p = x[i] * k + carry
		out[i] = p % BASE
		carry = p // BASE
	end
	while carry > 0 do
		table.insert(out, carry % BASE)
		carry //= BASE
	end
	return fromLimbs(out)
end

-- Full product of two Bigs.
function BigNum.mul(a: Big, b: Big): Big
	if a == "0" or b == "0" then
		return "0"
	end
	local x, y = toLimbs(a), toLimbs(b)
	local out = table.create(#x + #y, 0)
	for i = 1, #x do
		local carry = 0
		for j = 1, #y do
			local cur = out[i + j - 1] + x[i] * y[j] + carry
			out[i + j - 1] = cur % BASE
			carry = cur // BASE
		end
		local k = i + #y
		while carry > 0 do
			local cur = out[k] + carry
			out[k] = cur % BASE
			carry = cur // BASE
			k += 1
		end
	end
	return fromLimbs(out)
end

-- floor(a / k) and the remainder, for a small positive integer k (≤ 1e12).
function BigNum.divSmall(a: Big, k: number): (Big, number)
	assert(isSmall(k) and k > 0, "divSmall needs a small positive integer")
	local x = toLimbs(a)
	local out = {}
	local rem = 0
	for i = #x, 1, -1 do
		local cur = rem * BASE + x[i]
		out[i] = cur // k
		rem = cur % k
	end
	return fromLimbs(out), rem
end

-- ceil(a / k) for a small positive integer k.
function BigNum.ceilDivSmall(a: Big, k: number): Big
	local q, r = BigNum.divSmall(a, k)
	if r > 0 then
		return BigNum.add(q, "1")
	end
	return q
end

return BigNum
