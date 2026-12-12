# Poly2Tri external build

The formula uses [upstream Poly2Tri](https://github.com/jhasse/poly2tri) at
`4732e46da88086c6b7b3935a5b4f6f87360062c3`. Upstream has no release tags.
CMake verifies the archive against the pinned SHA-256 before extraction.

Run `cmake --preset windows-debug` and `cmake --build --preset windows-debug`
from a Visual Studio developer prompt with CMake and Ninja. For Release use
`windows-release`. The `xp-debug` and `xp-release` presets use 32-bit
MinGW targeting MSVCRT. Set `POLY2TRI_JOBS` to limit nested Ninja jobs.

The `poly2tri_build` target installs the DLL, import library, public headers
under `include/poly2tri/`, and the MSVC Debug linker PDB. The formula exposes
`poly2tri::poly2tri` and stages the SDK in the matching Windows storage
profile. Shared sources and build work live in the workspace's sibling
`operating_system/external_build` directory. Legacy files are in `_collection`.
