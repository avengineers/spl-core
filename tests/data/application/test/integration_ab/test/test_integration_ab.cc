#include <gtest/gtest.h>
using namespace testing;

extern "C"
{
#include "int_a.h"
#include "int_u.h"
}

#include "mockup_test_integration_ab.h"

/* Passes only through the real code of A, B, M and the mockup source; C is mocked. */
TEST(integration_ab, test_calls_reach_real_code)
{
    CREATE_MOCK(mymock);

    EXPECT_CALL(mymock, int_c_value()).Times(1).WillOnce(Return(1));

    EXPECT_EQ(102, int_a_calc());
}

TEST(integration_ab, test_integration_only)
{
    EXPECT_EQ(2, int_a_integration_only());
}

TEST(integration_ab, test_unselected_component)
{
    EXPECT_EQ(4, int_u_value());
}
