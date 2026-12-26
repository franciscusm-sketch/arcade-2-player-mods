for cp in ${@:-0}; do CP=$((16#$cp)) TWO=${T:-1} N=${N:-6000} python3 -c "
import run,os;print(run.run('bench.lua',rom='/home/claude/rt/'+os.getenv('ROM','h2')).split('rt_r')[0].split('Average')[0].strip())"; done
