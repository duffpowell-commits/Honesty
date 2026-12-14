set -e
for mode in portrait angle desk ink; do
 "${GODOT:-godot}" --audio-driver Dummy --resolution 432x768 --fixed-fps 30 --script portrait.gd -- /tmp/sm$mode $mode > /tmp/sm$mode.log 2>&1 &
done
wait
