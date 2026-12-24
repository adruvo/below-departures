class_name MedalDay
extends RefCounted
## One of the three medals: the value of the last day and what the next level asks for.

## 0 for none yet, 3 for gold.
var level: int = 0
var title: String = ""
var explanation: String = ""
var value: String = ""
## "" once it is gold.
var next: String = ""
