#include <gtest/gtest.h>
using namespace testing;

extern "C"
{
#include "int_m.h"
}

#include "mockup_src_int_m.h"

TEST(int_m, test_value)
{
    CREATE_MOCK(mymock);

    EXPECT_CALL(mymock, int_gen_value()).Times(1).WillOnce(Return(2));

    EXPECT_EQ(3, int_m_value());
}
