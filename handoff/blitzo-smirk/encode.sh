set -e
ffmpeg -v error -y -framerate 30 -i /tmp/smportrait/portrait%03d.png -framerate 30 -i /tmp/smangle/angle%03d.png -framerate 30 -i /tmp/smdesk/desk%03d.png -framerate 30 -start_number 60 -i /tmp/smink/ink%03d.png -filter_complex '[0:v][1:v][2:v][3:v]concat=n=4:v=1:a=0[v]' -map '[v]' -c:v libx264 -threads 4 -crf 20 -maxrate 1350k -bufsize 1650k -pix_fmt yuv420p -movflags +faststart Blitzo-smirk.mp4
ffprobe -v error -show_entries stream=nb_frames,duration,width,height,r_frame_rate:format=size Blitzo-smirk.mp4
