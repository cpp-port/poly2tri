cmake_minimum_required(VERSION 3.24)
project(poly2tri_external LANGUAGES C CXX)
include(ExternalProject)
include(ProcessorCount)

if(NOT WIN32 OR CMAKE_CONFIGURATION_TYPES)
    message(FATAL_ERROR "Use Windows with a single-configuration generator (Ninja) and separate Debug/Release directories")
endif()
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "poly2tri configuration" FORCE)
endif()
if(NOT CMAKE_BUILD_TYPE MATCHES "^(Debug|Release|RelWithDebInfo|MinSizeRel)$")
    message(FATAL_ERROR "Unsupported CMAKE_BUILD_TYPE: ${CMAKE_BUILD_TYPE}")
endif()

option(__REACTOS__ "Target Windows XP/ReactOS" OFF)
if(__REACTOS__)
    if(NOT MINGW OR NOT CMAKE_SIZEOF_VOID_P EQUAL 4)
        message(FATAL_ERROR "XP requires 32-bit MinGW targeting MSVCRT, without UCRT")
    endif()
    include(CheckCSourceCompiles)
    check_c_source_compiles("#include <_mingw.h>\n#ifdef _UCRT\n#error UCRT is unavailable on XP\n#endif\nint main(void) { return 0; }" POLY2TRI_XP_MSVCRT_TOOLCHAIN)
    if(NOT POLY2TRI_XP_MSVCRT_TOOLCHAIN)
        message(FATAL_ERROR "The XP toolchain must use MSVCRT, not UCRT")
    endif()
    set(profile xp)
else()
    if(NOT MSVC AND NOT MINGW)
        message(FATAL_ERROR "Supported Windows compilers: MSVC and MinGW")
    endif()
    set(profile windows)
endif()

set(POLY2TRI_VERSION "4732e46da88086c6b7b3935a5b4f6f87360062c3" CACHE STRING "Pinned poly2tri release")
set(POLY2TRI_SHA256 "" CACHE STRING "SHA256 for a custom release")
set(POLY2TRI_URL "" CACHE STRING "Optional archive URL or local file")
set(POLY2TRI_SOURCE_DIR "" CACHE PATH "Optional existing unmodified sources")
set(POLY2TRI_INSTALL_DIR "${CMAKE_CURRENT_BINARY_DIR}/install" CACHE PATH "Installed poly2tri SDK")

ProcessorCount(default_jobs)
if(NOT default_jobs)
    set(default_jobs 4)
endif()
set(POLY2TRI_JOBS "${default_jobs}" CACHE STRING "Parallel build jobs")
if(NOT POLY2TRI_JOBS MATCHES "^[1-9][0-9]*$")
    message(FATAL_ERROR "POLY2TRI_JOBS must be positive")
endif()

get_filename_component(POLY2TRI_INSTALL_DIR "${POLY2TRI_INSTALL_DIR}" ABSOLUTE)

set(hash_4732e46da88086c6b7b3935a5b4f6f87360062c3 65df56280d51aec49db0234e26e8b96d7c349324c667a156355d30c9bc0969f8)
if(POLY2TRI_SHA256)
    set(archive_hash "${POLY2TRI_SHA256}")
else()
    set(archive_hash "${hash_${POLY2TRI_VERSION}}")
endif()
if(NOT archive_hash AND NOT POLY2TRI_SOURCE_DIR)
    message(FATAL_ERROR "Supply POLY2TRI_SHA256 for unlisted releases")
endif()

if(CMAKE_CXX_COMPILER_ARCHITECTURE_ID STREQUAL "ARM64")
    set(target_arch arm64)
elseif(CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(target_arch x64)
else()
    set(target_arch Win32)
endif()

if(MSVC)
    set(toolchain_name msvc)
else()
    set(toolchain_name mingw)
endif()

get_filename_component(default_external_root
    "${CMAKE_CURRENT_SOURCE_DIR}/../../../../operating_system/external_build" ABSOLUTE)
set(EXTERNAL_BUILD_ROOT "${default_external_root}" CACHE PATH "Shared external_build root")
get_filename_component(EXTERNAL_BUILD_ROOT "${EXTERNAL_BUILD_ROOT}" ABSOLUTE)

set(build_root "${EXTERNAL_BUILD_ROOT}/.build/poly2tri/${toolchain_name}/${target_arch}/${CMAKE_BUILD_TYPE}")
set(settings "${CMAKE_CURRENT_BINARY_DIR}/poly2tri-settings.cmake")
set(settings_content "# Generated poly2tri settings\n")
foreach(name IN ITEMS CMAKE_C_COMPILER CMAKE_CXX_COMPILER CMAKE_RC_COMPILER CMAKE_MAKE_PROGRAM
        CMAKE_SIZEOF_VOID_P CMAKE_CXX_COMPILER_ARCHITECTURE_ID CMAKE_BUILD_TYPE
        MSVC MINGW __REACTOS__ POLY2TRI_VERSION POLY2TRI_INSTALL_DIR POLY2TRI_JOBS)
    string(APPEND settings_content "set(${name} [==[${${name}}]==])\n")
endforeach()
file(CONFIGURE OUTPUT "${settings}" CONTENT "${settings_content}" @ONLY)

if(POLY2TRI_SOURCE_DIR)
    if(NOT EXISTS "${POLY2TRI_SOURCE_DIR}/CMakeLists.txt" OR NOT EXISTS "${POLY2TRI_SOURCE_DIR}/poly2tri/poly2tri.h")
        message(FATAL_ERROR "POLY2TRI_SOURCE_DIR must contain poly2tri sources")
    endif()
    set(source_arguments SOURCE_DIR "${POLY2TRI_SOURCE_DIR}" DOWNLOAD_COMMAND "")
else()
    if(POLY2TRI_URL)
        set(download_url "${POLY2TRI_URL}")
    else()
        set(download_url "https://codeload.github.com/jhasse/poly2tri/tar.gz/${POLY2TRI_VERSION}?archive=poly2tri.tar.gz")
    endif()
    set(source_arguments
        SOURCE_DIR "${EXTERNAL_BUILD_ROOT}/poly2tri/${POLY2TRI_VERSION}"
        DOWNLOAD_DIR "${EXTERNAL_BUILD_ROOT}/.downloads/poly2tri"
        DOWNLOAD_NAME "poly2tri-${POLY2TRI_VERSION}.tar.gz"
        URL "${download_url}"
        URL_HASH "SHA256=${archive_hash}"
        DOWNLOAD_EXTRACT_TIMESTAMP TRUE)
endif()

file(MAKE_DIRECTORY "${POLY2TRI_INSTALL_DIR}/include")
if(MSVC)
    set(implib "${POLY2TRI_INSTALL_DIR}/lib/poly2tri.lib")
else()
    set(implib "${POLY2TRI_INSTALL_DIR}/lib/libpoly2tri.dll.a")
endif()
set(dll "${POLY2TRI_INSTALL_DIR}/bin/poly2tri.dll")

add_library(poly2tri SHARED IMPORTED GLOBAL)
set_target_properties(poly2tri PROPERTIES
    IMPORTED_IMPLIB "${implib}"
    IMPORTED_LOCATION "${dll}"
    INTERFACE_INCLUDE_DIRECTORIES "${POLY2TRI_INSTALL_DIR}/include"
    INTERFACE_COMPILE_DEFINITIONS BUILD_SHARED_LIBS
    IMPORTED_NO_SYSTEM TRUE)
add_library(poly2tri::poly2tri ALIAS poly2tri)

ExternalProject_Add(poly2tri_build ${source_arguments}
    PREFIX "${build_root}"
    BINARY_DIR "${build_root}/build"
    CONFIGURE_COMMAND "${CMAKE_COMMAND}" "-DSETTINGS_FILE=${settings}"
        "-DSOURCE_DIR=<SOURCE_DIR>" "-DBINARY_DIR=<BINARY_DIR>" -DPHASE=configure
        -P "${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake"
    BUILD_COMMAND "${CMAKE_COMMAND}" "-DSETTINGS_FILE=${settings}"
        "-DBINARY_DIR=<BINARY_DIR>" -DPHASE=build
        -P "${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake"
    INSTALL_COMMAND "${CMAKE_COMMAND}" "-DSETTINGS_FILE=${settings}"
        "-DBINARY_DIR=<BINARY_DIR>" -DPHASE=install
        -P "${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake"
    BUILD_BYPRODUCTS "${implib}" "${dll}"
    LOG_DOWNLOAD ON LOG_CONFIGURE ON LOG_BUILD ON LOG_INSTALL ON LOG_OUTPUT_ON_FAILURE ON)

ExternalProject_Add_StepDependencies(poly2tri_build configure "${settings}"
    "${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake")

if(DEFINED EXTERNAL_BUILD_HEADER_STORAGE_ROOT)
    set(storage_root "${EXTERNAL_BUILD_HEADER_STORAGE_ROOT}")
else()
    get_filename_component(storage_root
        "${CMAKE_CURRENT_SOURCE_DIR}/../../../../operating_system/storage-windows" ABSOLUTE)
endif()

ExternalProject_Add_Step(poly2tri_build stage_outputs
    COMMAND "${CMAKE_COMMAND}"
        "-DSDK_DIR=${POLY2TRI_INSTALL_DIR}"
        "-DSTORAGE_PROFILE_DIR=${storage_root}/${target_arch}/${CMAKE_BUILD_TYPE}"
        "-DMSVC=${MSVC}" "-DBUILD_TYPE=${CMAKE_BUILD_TYPE}" "-DIMPLIB=${implib}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/stage-outputs.cmake"
    DEPENDEES install
    ALWAYS TRUE
    COMMENT "Staging poly2tri outputs into ${storage_root}/${target_arch}/${CMAKE_BUILD_TYPE}")

add_dependencies(poly2tri poly2tri_build)
message(STATUS "poly2tri ${POLY2TRI_VERSION}: ${profile}, ${target_arch}, ${CMAKE_BUILD_TYPE}, install=${POLY2TRI_INSTALL_DIR}")
