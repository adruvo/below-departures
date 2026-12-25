class_name Amounts
extends RefCounted
## Money and big counts look the same everywhere.


static func money(amount: int) -> String:
	return ("-" if amount < 0 else "") + "$" + number(absi(amount))


## What comes in or goes out.
static func signed(amount: int) -> String:
	return ("+" if amount > 0 else "") + money(amount)


## A big count, with whatever the language has after every three digits. A gap does not break.
static func number(count: int) -> String:
	var digits: String = str(count)
	var gap: String = TranslationServer.translate("NUMBER_GAP")
	var groups: String = ""
	while digits.length() > 3:
		groups = gap + digits.right(3) + groups
		digits = digits.left(-3)
	return digits + groups
