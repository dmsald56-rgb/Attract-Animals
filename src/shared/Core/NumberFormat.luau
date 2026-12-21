--!strict
-- NumberFormat: US short-scale display for canonical Big strings (V6 §8). Pure, no requires.
-- The suffix comes from the exact integer; the shown value is truncated toward zero to two
-- decimals with trailing zeros trimmed: 999999 → "999.99K", 1000000 → "1M". Beyond 999.99No
-- values continue in grouped No units ("1,000No"). Formats from digits only.

local NumberFormat = {}

NumberFormat.SUFFIXES = { "K", "M", "B", "T", "Qd", "Qi", "Sx", "Sp", "Oc", "No" }
NumberFormat.NAMES = {
	"Thousand",
	"Million",
	"Billion",
	"Trillion",
	"Quadrillion",
	"Quintillion",
	"Sextillion",
	"Septillion",
	"Octillion",
	"Nonillion",
}

local MAX_GROUP = #NumberFormat.SUFFIXES

-- "1234567" → "1,234,567"
function NumberFormat.group(digits: string): string
	local out = {}
	local n = #digits
	local first = n % 3
	if first == 0 then
		first = 3
	end
	table.insert(out, string.sub(digits, 1, first))
	local i = first + 1
	while i <= n do
		table.insert(out, string.sub(digits, i, i + 2))
		i += 3
	end
	return table.concat(out, ",")
end

-- Short display: "999.99K", "4.99Qd", "1No", "1,000No".
function NumberFormat.short(digits: string): string
	local n = #digits
	if n <= 3 then
		return digits
	end
	local group = math.min((n - 1) // 3, MAX_GROUP)
	local intLen = n - group * 3
	local intPart = string.sub(digits, 1, intLen)
	local decimals = string.gsub(string.sub(digits, intLen + 1, intLen + 2), "0+$", "")
	if intLen > 3 then
		intPart = NumberFormat.group(intPart)
	end
	local text = intPart
	if decimals ~= "" then
		text ..= "." .. decimals
	end
	return text .. NumberFormat.SUFFIXES[group]
end

-- Full name for tooltips/detail: "1.25 Million"; small values are grouped digits.
function NumberFormat.long(digits: string): string
	local short = NumberFormat.short(digits)
	for i = MAX_GROUP, 1, -1 do
		local suffix = NumberFormat.SUFFIXES[i]
		if string.sub(short, -#suffix) == suffix then
			return string.sub(short, 1, -#suffix - 1) .. " " .. NumberFormat.NAMES[i]
		end
	end
	return NumberFormat.group(digits)
end

-- Exact grouped digits, for "remaining" amounts when short text would look equal.
function NumberFormat.exact(digits: string): string
	return NumberFormat.group(digits)
end

function NumberFormat.cash(digits: string): string
	return "$" .. NumberFormat.short(digits)
end

function NumberFormat.cashPerSecond(digits: string): string
	return "$" .. NumberFormat.short(digits) .. "/s"
end

return NumberFormat
