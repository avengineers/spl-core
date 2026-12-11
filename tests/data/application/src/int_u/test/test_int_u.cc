#include <gtest/gtest.h>

extern "C"
{
#include "int_u.h"
}

TEST(int_u, test_value)
{
    EXPECT_EQ(4, int_u_value());
}
