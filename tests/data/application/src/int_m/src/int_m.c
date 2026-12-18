#include "int_m.h"

/* int_gen_value is test code (a mockup source), so the prod kit gets a stand-in. */
#ifdef SPLE_UNIT_TESTING
extern int int_gen_value(void);
#else
static int int_gen_value(void)
{
    return 0;
}
#endif

int int_m_value(void)
{
    return int_gen_value() + 1;
}
