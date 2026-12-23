#!/bin/sh
# usage: run.sh <module> [names...]   builds models in parallel into ../game/assets/models (needs python with bpy + numpy: pip install bpy numpy)
cd "$(dirname "$0")"; m=$1; shift; mkdir -p ../game/assets/models
[ $# = 0 ] && set -- $(${PY:-python3} -W ignore -c "import $m; print(*$m.TYPES)")
echo "$@" | tr ' ' '\n' | xargs -P4 -I{} ${PY:-python3} -W ignore $m.py ../game/assets/models {}
