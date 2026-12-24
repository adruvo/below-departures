class_name Amounts
extends RefCounted
## Money and big counts look the same everywhere.


static func money(amount: int) -> String:
	return ("-" if amount < 0 else "") + "$" + number(absi(amount))


## What comes in or goes out.
static func signed(amount: int) -> String:
	return ("+" if amount > 0 else "") + money(amount)


## A big count with a gap after every three digits.
static func number(count: int) -> String:
	var digits: String = str(count)
	var groups: String = ""
	while digits.length() > 3:
		groups = " " + digits.right(3) + groups
		digits = digits.left(-3)
	return digits + groups
