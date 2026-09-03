#!/bin/zsh
set -euo pipefail

project_root=${0:A:h:h}
support_dir="$HOME/Library/Application Support/Speak"
service_dir="$HOME/Library/Services/Speak.workflow"
template="$project_root/QuickActions/Speak.workflow/Contents/document.wflow"
info_plist="$project_root/QuickActions/Speak.workflow/Contents/Info.plist"
pronunciations="$project_root/config/pronunciations.fa.json"

cd "$project_root"
swift build -c release
binary_dir=$(swift build -c release --show-bin-path)

mkdir -p "$support_dir" "$service_dir/Contents"
install -m 755 "$binary_dir/speak" "$support_dir/speak"
if [[ ! -f "$support_dir/pronunciations.json" ]]; then
    install -m 644 "$pronunciations" "$support_dir/pronunciations.json"
fi
sed "s|__SPEAK_EXECUTABLE__|'$support_dir/speak'|g" "$template" > "$service_dir/Contents/document.wflow"
install -m 644 "$info_plist" "$service_dir/Contents/Info.plist"

echo "Installed: $service_dir"
echo "Next: assign Option-Escape to ‘Speak’ in System Settings > Keyboard > Keyboard Shortcuts > Services > Text."
