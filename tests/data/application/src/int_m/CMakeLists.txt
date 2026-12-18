spl_add_source(src/int_m.c COMPILE_OPTIONS -DINT_M_FILE_OPTION)
spl_add_source(src/int_m.h)
spl_add_test_source(test/test_int_m.cc)
spl_create_component(LONG_NAME "IntM")
