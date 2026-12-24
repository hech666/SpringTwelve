#!/bin/sh
# Repack the attached rootless SquidExtender 3.7.4-2 deb as a native
# RootHide package: package paths start at the jbroot root, the control
# architecture is iphoneos-arm64e, and every Mach-O carries only its
# arm64e slice.
set -eu
: "${LUROS_PACKAGE_DIR:?run this through luros_project_build}"
: "${LUROS_PROJECT_ROOT:?}" "${LUROS_BOOTSTRAP:?}" "${LUROS_ARCHITECTURE:?}"
: "${LUROS_BUILD_ID:?}" "${TMPDIR:?}"
: "${LUROS_PREFIX?}" # set, and empty on roothide

[ "${LUROS_BOOTSTRAP:?}" = "roothide" ] || {
    echo "This repack targets roothide only (got $LUROS_BOOTSTRAP)" >&2
    exit 1
}
[ "${LUROS_ARCHITECTURE:?}" = "iphoneos-arm64e" ] || {
    echo "This repack targets iphoneos-arm64e only (got $LUROS_ARCHITECTURE)" >&2
    exit 1
}

src="${LUROS_PROJECT_ROOT:?}/Attachments/4e953c42-16dc-4f79-8b4e-79a058d3c78f"
[ -f "$src" ] || {
    echo "Missing source package: $src" >&2
    exit 1
}

stage="$(mktemp -d "${TMPDIR:?}/squidextender-repack.XXXXXX")"
trap 'rm -rf -- "${stage:?}"' EXIT

mkdir -p "$stage/orig" "$stage/pkg/DEBIAN"
dpkg-deb -x "$src" "$stage/orig"
[ -d "$stage/orig/var/jb/Library" ] || {
    echo "Unexpected source layout: $src has no var/jb/Library" >&2
    exit 1
}

# RootHide packages live at the jbroot root; drop the rootless /var/jb prefix.
cp -a "$stage/orig/var/jb/Library" "$stage/pkg/Library"

# Thin every Mach-O to its arm64e slice and sign it again.
find "$stage/pkg" -type f | while IFS= read -r file; do
    info="$(lipo -info "$file" 2>/dev/null)" || continue
    case "$info" in
        *"Architectures in the fat file"*)
            case "$info" in
                *arm64e*) ;;
                *) echo "No arm64e slice in $file" >&2; exit 1 ;;
            esac
            lipo -thin arm64e "$file" -output "$file.arm64e"
            mv "$file.arm64e" "$file"
            ;;
        *"architecture: arm64e"*) ;;
        *)
            echo "Not an arm64e Mach-O: $file ($info)" >&2
            exit 1
            ;;
    esac
    ldid -S "$file"
done

# One final sweep: every Mach-O that remains must be a thin arm64e file.
find "$stage/pkg" -type f | while IFS= read -r file; do
    info="$(lipo -info "$file" 2>/dev/null)" || continue
    case "$info" in
        *"architecture: arm64e") ;;
        *) echo "Architecture check failed for $file: $info" >&2; exit 1 ;;
    esac
done

installed_size="$(du -sk "$stage/pkg/Library" | cut -f1)"
cat >"$stage/pkg/DEBIAN/control" <<EOF
Package: com.axs.squidextender
Name: SquidExtender(激活码版)
Description: 激活码用户或需要激活码的用户安装这个，非激活码用户不要安装！
Maintainer: SquidForce
Author: SquidForce
Section: Tweaks
Depends: mobilesubstrate, preferenceloader, com.opa334.libsandy
Conflicts: com.squidforce.squidextender
Architecture: iphoneos-arm64e
Version: 3.7.4-2
Installed-Size: $installed_size
Icon: https://axs66.github.io/pro/icon/squidextender.png
Sileodepiction: https://axs66.github.io/pro/sileodepiction/squidextender/js.json
EOF

out="${LUROS_PACKAGE_DIR:?}/com.axs.squidextender_3.7.4-2_iphoneos-arm64e.deb"
dpkg-deb --root-owner-group -Zxz -b "$stage/pkg" "$out" >/dev/null
echo "Built $out ($(du -sk "$out" | cut -f1) KiB, Installed-Size $installed_size KiB)"
