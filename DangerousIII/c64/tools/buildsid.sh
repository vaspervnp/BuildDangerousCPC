#!/bin/bash
# build/sid: tools/sid.cc with reSID, out of VICE's source (build/vice/vice-3.10.tar.gz: buildvice.sh says where that's from).
# Nothing of VICE's own build is run.
set -e
cd "$(dirname "$0")/.."
src=build/vice/vice-3.10.tar.gz
[ -f $src ] || { echo "needs $src (see tools/buildvice.sh)"; exit 1; }
to=$(mktemp -d); trap 'rm -rf "$to"' EXIT
tar xzf $src -C "$to" --strip-components=3 vice-3.10/src/resid
sed 's/@RESID_INLINING@/1/; s/@RESID_INLINE@/inline/; s/@RESID_BRANCH_HINTS@/1/; s/@NEW_8580_FILTER@/0/; s/@HAVE_[A-Z0-9_]*@/1/' \
    "$to/siddefs.h.in" > "$to/siddefs.h"
g++ -O2 -w -DVERSION='"3.10"' -I"$to" -o build/sid tools/sid.cc \
    "$to"/{sid,voice,wave,envelope,filter,extfilt,pot,dac,version}.cc
