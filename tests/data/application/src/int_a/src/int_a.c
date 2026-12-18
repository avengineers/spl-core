#include "int_a.h"
#include "int_b.h"
#include "int_c.h"

int int_a_calc(void)
{
    return int_b_value() + int_c_value();
}

/* Only the unit test of A calls this. */
int int_a_unit_only(void)
{
    return 1;
}

/* Only the integration test calls this. */
int int_a_integration_only(void)
{
    return 2;
}
