#include "int_s.h"
#include "int_c.h"

/* int_ext_value is test code (a mockup source), so the prod kit gets a stand-in. */
#ifdef SPLE_UNIT_TESTING
extern int int_ext_value(void);
#else
static int int_ext_value(void)
{
    return 0;
}
#endif

int int_s_value(void)
{
    return int_ext_value() + int_c_value();
}
