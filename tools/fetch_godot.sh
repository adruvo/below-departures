#!/usr/bin/env sh
# Downloads the Godot of this project for CI (Linux, or Windows under Git Bash), checks it, and puts it on the
# path as `godot`. `--templates` brings the export templates too.
set -eu
VERSION="4.7.2"
URL="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"
LINUX="Godot_v${VERSION}-stable_linux.x86_64"
LINUX_SUM="9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65"
WINDOWS="Godot_v${VERSION}-stable_win64"
WINDOWS_SUM="83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993"
TEMPLATES="Godot_v${VERSION}-stable_export_templates.tpz"
TEMPLATES_SUM="ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079"

home="$HOME/godot-$VERSION"
mkdir -p "$home"
cd "$home"

fetch() {
	curl -fsSL --retry 5 --retry-delay 3 --retry-all-errors -o "$1" "$URL/$1"
	echo "$2  $1" | sha512sum -c -
	if command -v unzip >/dev/null; then
		unzip -q -o "$1"
	else
		# Windows brings a tar that reads zip files.
		"$(cygpath "$SYSTEMROOT")/System32/tar.exe" -xf "$1"
	fi
	rm "$1"
}

case "$(uname -s)" in
Linux)
	fetch "$LINUX.zip" "$LINUX_SUM"
	mv "$LINUX" godot
	;;
*)
	fetch "$WINDOWS.exe.zip" "$WINDOWS_SUM"
	mv "$WINDOWS.exe" godot.exe
	mv "${WINDOWS}_console.exe" godot.console.exe
	;;
esac
if [ "${1:-}" = "--templates" ]; then
	fetch "$TEMPLATES" "$TEMPLATES_SUM"
	target="$HOME/.local/share/godot/export_templates"
	mkdir -p "$target"
	mv templates "$target/$VERSION.stable"
fi
if [ -n "${GITHUB_PATH:-}" ]; then
	case "$(uname -s)" in
	Linux) echo "$home" >>"$GITHUB_PATH" ;;
	*) cygpath -w "$home" >>"$GITHUB_PATH" ;;
	esac
fi
echo "Godot $VERSION is in $home"
