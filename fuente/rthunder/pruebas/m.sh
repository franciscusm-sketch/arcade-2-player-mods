#!/bin/bash
# m.sh rompath guion [extra]
rp=$1; g=$2; shift 2
timeout ${TO:-100} /usr/games/mame rthunder -rompath $rp -video none -sound none -nothrottle -skip_gameinfo -snapshot_directory snap -nvram_directory /tmp/nv$$ -cfg_directory /tmp/cfg$$ -autoboot_delay 0 -autoboot_script $g "$@" 2>&1 | grep -v -i -E "warn|alsa" | head -${H:-150}
