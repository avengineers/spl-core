#include <gtest/gtest.h>
using namespace testing;

extern "C"
{
#include "int_a.h"
}

#include "mockup_src_int_a.h"

TEST(int_a, test_calc_with_mocked_neighbours)
{
    CREATE_MOCK(mymock);

    EXPECT_CALL(mymock, int_b_value()).Times(1).WillOnce(Return(3));
    EXPECT_CALL(mymock, int_c_value()).Times(1).WillOnce(Return(4));

    EXPECT_EQ(7, int_a_calc());
}

TEST(int_a, test_unit_only)
{
    EXPECT_EQ(1, int_a_unit_only());
}
