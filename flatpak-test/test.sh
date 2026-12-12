#!/bin/sh
set -u

installation=$1
out=$2
app=chat.simplex.simplex
d=$HOME/fonttest
config=$HOME/.var/app/$app/data/simplex/fontconfig.conf
wait_seconds=60

flatpak kill $app 2>/dev/null
rm -rf "$d" "$HOME/.var/app/$app"
mkdir -p "$d/fonts" "$out"
cp "$(fc-match -f '%{file}' sans-serif)" "$d/fonts/test.woff"
cat > "$d/fonts.conf" <<EOF
<fontconfig>
  <cachedir>$d/cache</cachedir>
  <include>/etc/fonts/fonts.conf</include>
  <dir>$d/fonts</dir>
  <match target="scan">
    <test name="file" compare="contains"><string>.woff</string></test>
    <edit name="family" mode="delete_all"/>
  </match>
</fontconfig>
EOF

flatpak info "$installation" $app | grep -E 'Version|Commit|Installation'
echo "runtime fontconfig: $(flatpak run "$installation" --command=fc-list $app --version 2>&1)"
echo "fonts without family: $(flatpak run "$installation" --command=fc-list --env=FONTCONFIG_PATH="$d" $app : family file | grep -c ': *$')"

flatpak run "$installation" --env=FONTCONFIG_PATH="$d" $app > "$out/app.log" 2>&1 &
sleep $wait_seconds
window=$(xwininfo -root -tree | grep '"SimpleX' | head -1)
echo "window: $window"
ps -eo pid,pcpu,etime,args --sort=-pcpu | head -4 | cut -c1-160
if [ -f "$config" ]; then
  cat "$config"
  echo "fonts without family with the app config: $(flatpak run "$installation" --command=fc-list --env=FONTCONFIG_PATH="$d" --env=FONTCONFIG_FILE="$config" $app : family file | grep -c ': *$')"
else
  echo "app config: absent"
fi
flatpak kill $app
[ -n "$window" ]
