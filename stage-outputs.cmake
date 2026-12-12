set(headers "${SDK_DIR}/include/poly2tri")
if(NOT EXISTS "${headers}/poly2tri.h" OR NOT EXISTS "${IMPLIB}" OR
        NOT EXISTS "${SDK_DIR}/bin/poly2tri.dll")
    message(FATAL_ERROR "Incomplete Poly2Tri SDK: ${SDK_DIR}")
endif()
file(MAKE_DIRECTORY "${STORAGE_PROFILE_DIR}/include"
    "${STORAGE_PROFILE_DIR}/binary" "${STORAGE_PROFILE_DIR}/library")
file(COPY "${headers}" DESTINATION "${STORAGE_PROFILE_DIR}/include")
file(COPY "${IMPLIB}" DESTINATION "${STORAGE_PROFILE_DIR}/library")
file(COPY "${SDK_DIR}/bin/poly2tri.dll" DESTINATION "${STORAGE_PROFILE_DIR}/binary")
if(MSVC AND BUILD_TYPE STREQUAL "Debug")
    file(COPY "${SDK_DIR}/bin/poly2tri.pdb" DESTINATION "${STORAGE_PROFILE_DIR}/binary")
endif()
