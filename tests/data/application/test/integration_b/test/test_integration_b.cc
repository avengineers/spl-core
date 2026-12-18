#include <gtest/gtest.h>
using namespace testing;

extern "C"
{
#include "int_b.h"
}

#include "mockup_test_integration_b.h"

TEST(integration_b, test_b_with_mocked_m)
{
    CREATE_MOCK(mymock);

    EXPECT_CALL(mymock, int_m_value()).Times(1).WillOnce(Return(5));

    EXPECT_EQ(5, int_b_value());
}
