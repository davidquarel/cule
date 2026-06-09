#!/usr/bin/env bash
# Build CuLE on a MODERN toolchain (tested: torch 2.11 / CUDA 12.8 / gcc 11 / Python 3.11).
# Upstream CuLE (2019) does not build as-is. The source-level fixes (setup.py arch flags + C++14,
# torchcule/atari/rom.py ROM lookup, env.py optional atari_py) are already committed on this branch.
# The two submodule-level fixes can't live in this repo (agency/pybind11 are submodules), so this
# script applies them: an agency SFINAE/operator patch, and a pybind11 bump for Python 3.11.
#
# Run from the repo root after: git clone --recursive <this fork> && git checkout build-on-modern-cuda
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"

git submodule update --init --recursive

# agency: SFINAE-safe std::tuple_size + symmetric point*scalar (modern libstdc++ made tuple_size<T>
# a hard incomplete-type error for non-tuple T, breaking arithmetic_tuple_facade overload probing).
git -C third_party/agency apply "$HERE/patches/agency_modern_toolchain.patch" \
  || echo "(agency patch already applied or failed — check manually)"

# pybind11: the bundled 2018 version can't compile on Python 3.11 (PyFrameObject became opaque).
if ! grep -q "VERSION_MINOR 13" third_party/pybind11/include/pybind11/detail/common.h 2>/dev/null; then
  rm -rf third_party/pybind11
  git clone --depth 1 --branch v2.13.6 https://github.com/pybind/pybind11 third_party/pybind11
fi

CUDA_HOME="${CUDA_HOME:-/usr/local/cuda}" pip install . --no-build-isolation

echo "Built. Provide ROMs via CULE_ROM_DIR (a dir of <game>.bin), then e.g.:"
echo "  CULE_ROM_DIR=/path/to/roms python -c \"import torch; from torchcule.atari import Env; \\"
echo "    Env('PongNoFrameskip-v4', 8, color_mode='gray', device=torch.device('cuda:0'), rescale=True)\""
