class_name Lead
extends RefCounted
## How many seconds before its gate opens a store may let a bag go.

const SECONDS: PackedInt32Array = [0, 4, 8, 12, 20, 30, 45, 60]


## The shortest head start to pick that is at least so long.
static func at_least(seconds: int) -> int:
	for lead: int in SECONDS:
		if lead >= seconds:
			return lead
	return SECONDS[-1]
