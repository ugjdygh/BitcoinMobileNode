cmake_minimum_required(VERSION 3.22.1)
project(bionic_probe C)

add_library(bionic_probe SHARED bionic_probe.c)
target_compile_features(bionic_probe PRIVATE c_std_11)
target_compile_options(bionic_probe PRIVATE -Wall -Wextra -Werror)
