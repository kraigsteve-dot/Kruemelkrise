class_name NumberFormat
extends RefCounted
## Zentrale Anzeige großer Zahlen, abhängig von der Sprache.
## DE: 1.234 · 12,5 Tsd. · 3,40 Mio. · 1,00 Bio.
## EN: 1,234 · 12.5 K · 3.40 M · 1.00 T
## Achtung: deutsche "Billion" (10^12) = englische "trillion".

const SUFFIX_KEYS: Array[String] = [
	"",
	"NUM_THOUSAND",
	"NUM_MILLION",
	"NUM_BILLION",
	"NUM_TRILLION",
	"NUM_QUADRILLION",
	"NUM_QUINTILLION",
]

## Unterhalb dieser Grenze wird die volle Zahl mit Tausendertrennzeichen gezeigt.
const FULL_NUMBER_LIMIT: float = 10000.0


static func is_german() -> bool:
	return TranslationServer.get_locale().begins_with("de")


static func format(value: float) -> String:
	var negative: bool = value < 0.0
	var v: float = absf(value)
	var result: String

	if v < FULL_NUMBER_LIMIT:
		result = _group_thousands(int(floor(v)))
	else:
		var tier: int = 0
		while v >= 999.5 and tier < SUFFIX_KEYS.size() - 1:
			v /= 1000.0
			tier += 1
		var decimals: int = 2
		if v >= 100.0:
			decimals = 0
		elif v >= 10.0:
			decimals = 1
		var text: String = ("%." + str(decimals) + "f") % v
		if is_german():
			text = text.replace(".", ",")
		var suffix: String = String(TranslationServer.translate(SUFFIX_KEYS[tier]))
		result = text + " " + suffix

	if negative:
		result = "-" + result
	return result


static func _group_thousands(n: int) -> String:
	var digits: String = str(n)
	var separator: String = "." if is_german() else ","
	var out: String = ""
	var count: int = 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = separator + out
	return out
