class_name ContractText
extends RefCounted
## Translation keys of contracts.


static func title(id: String) -> String:
	return "CONTRACT_" + id.to_upper()


static func story(id: String) -> String:
	return "CONTRACT_%s_TEXT" % id.to_upper()
