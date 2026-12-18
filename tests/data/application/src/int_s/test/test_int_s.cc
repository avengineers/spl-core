#include <gtest/gtest.h>
using namespace testing;

extern "C"
{
#include "int_s.h"
}

#include "mockup_src_int_s.h"

TEST(int_s, test_value_uses_the_real_mockup_source)
{
    CREATE_MOCK(mymock);

    EXPECT_CALL(mymock, int_c_value()).Times(1).WillOnce(Return(1));

    EXPECT_EQ(42, int_s_value());
}
