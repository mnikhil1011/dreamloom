adb install -r apk/app-release.apk
adb shell am start -W -n com.dreamloom.idle/.MainActivity
sleep 25
adb exec-out screencap -p > shot.png
sudo apt-get install -y -q imagemagick >/dev/null 2>&1
convert shot.png -resize '1080x>' -crop 1080x1000+0+0 +repage -quality 92 shot.jpg
echo "PROBE-BEGIN"; base64 -w 180 shot.jpg; echo "PROBE-END"
