class_name PowerNow
extends RefCounted
## What the machine draws against what the building gives.

## 0 where power does not matter.
var limit: int = 0
## Right now, or at most yesterday while the airport is closed.
var draw: int = 0
## From 0 to 1, when the fuse gives up.
var heat: float = 0.0
## Seconds until the light is back.
var dark: float = 0.0
