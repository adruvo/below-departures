shader_type spatial;
// Leaving out pixels costs time, so only airports with a second floor do it.
#define TWO_FLOORS
#include "machine.gdshaderinc"
