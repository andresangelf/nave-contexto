cd /tmp/w; T=2784; for i in 0 1 2 3; do node render.js $((T*i/4)) $((T*(i+1)/4)) p$i.mp4 & done; wait; ffmpeg -v error -y -f concat -i l.txt -c copy raw.mp4; echo listo
