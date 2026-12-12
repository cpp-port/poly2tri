include("${SETTINGS_FILE}")

if(PHASE STREQUAL "configure")
    file(MAKE_DIRECTORY "${BINARY_DIR}")
    set(override "${BINARY_DIR}/install-poly2tri.cmake")
    file(CONFIGURE OUTPUT "${override}" CONTENT [=[
function(install_poly2tri)
    set_target_properties(poly2tri PROPERTIES PREFIX "" PDB_NAME "poly2tri")
    if(MINGW)
        set_target_properties(poly2tri PROPERTIES IMPORT_PREFIX "lib")
        target_link_options(poly2tri PRIVATE -static "LINKER:--exclude-libs,ALL")
    endif()
    install(TARGETS poly2tri RUNTIME DESTINATION bin ARCHIVE DESTINATION lib)
    install(DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/poly2tri" DESTINATION include
        FILES_MATCHING PATTERN "*.h")
    if(MSVC AND CMAKE_BUILD_TYPE STREQUAL "Debug")
        install(FILES "$<TARGET_PDB_FILE:poly2tri>" DESTINATION bin)
    endif()
endfunction()
cmake_language(DEFER CALL install_poly2tri)
]=] @ONLY)
    execute_process(COMMAND "${CMAKE_COMMAND}" -S "${SOURCE_DIR}" -B "${BINARY_DIR}" -G Ninja
        "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
        "-DCMAKE_MAKE_PROGRAM=${CMAKE_MAKE_PROGRAM}"
        "-DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}"
        "-DCMAKE_INSTALL_PREFIX=${POLY2TRI_INSTALL_DIR}"
        "-DCMAKE_PROJECT_poly2tri_INCLUDE=${override}"
        -DBUILD_SHARED_LIBS=ON -DP2T_BUILD_TESTS=OFF -DP2T_BUILD_TESTBED=OFF
        COMMAND_ERROR_IS_FATAL ANY)
elseif(PHASE STREQUAL "build")
    execute_process(COMMAND "${CMAKE_COMMAND}" --build "${BINARY_DIR}"
        --parallel "${POLY2TRI_JOBS}" COMMAND_ERROR_IS_FATAL ANY)
elseif(PHASE STREQUAL "install")
    execute_process(COMMAND "${CMAKE_COMMAND}" --install "${BINARY_DIR}"
        COMMAND_ERROR_IS_FATAL ANY)
else()
    message(FATAL_ERROR "Unknown PHASE: ${PHASE}")
endif()
