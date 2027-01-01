#!/bin/bash
#
# make_dmg.sh — FinderTools の全 .app を配布用 DMG にパッケージする
#
# 使い方:
#   $ make all        # 先にアプリをビルド (apps/ に .app が集約される)
#   $ ./scripts/make_dmg.sh
#
# 出力: dist/FinderTools-<version>.dmg
#
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APPS_DIR="${REPO_ROOT}/apps"
DIST_DIR="${REPO_ROOT}/dist"
VOL_NAME="FinderTools"

# バージョンは git タグ (v1.2.3 等) があればそれを、なければ短縮ハッシュを使用
VERSION="$(git -C "${REPO_ROOT}" describe --tags --always --dirty 2>/dev/null || date +%y%m%d)"
if [[ "${GITHUB_REF_TYPE:-}" == tag ]]; then
    VERSION="${GITHUB_REF_NAME:?}"
fi
[[ "$VERSION" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || { echo "Invalid DMG version: $VERSION" >&2; exit 1; }
DMG_PATH="${DIST_DIR}/FinderTools-${VERSION}.dmg"

if [ ! -d "${APPS_DIR}" ] || ! ls "${APPS_DIR}"/*.app >/dev/null 2>&1; then
    echo "エラー: apps/ に .app が見つかりません。先に 'make all' を実行してください。" >&2
    exit 1
fi

mkdir -p "$DIST_DIR"
STAGING="$(mktemp -d "$DIST_DIR/findertools_dmg.XXXXXX")"
trap 'rm -rf "${STAGING}"' EXIT

ROOT="${STAGING}/${VOL_NAME}"
mkdir -p "${ROOT}"

# ---- ライト/ダークテーマ別にフォルダ分けしてコピー -------------------
mkdir -p "${ROOT}/Light Theme" "${ROOT}/Dark Theme"
for app in "${APPS_DIR}"/*.app; do
    name="$(basename "${app}")"
    case "${name}" in
        *_light.app) cp -R "${app}" "${ROOT}/Light Theme/" ;;
        *_dark.app)  cp -R "${app}" "${ROOT}/Dark Theme/"  ;;
        *)           cp -R "${app}" "${ROOT}/"             ;;
    esac
done

# ---- ad-hoc 署名 (署名なしよりは Gatekeeper の挙動が安定する) ---------
find "${ROOT}" -name "*.app" -maxdepth 2 -print0 | while IFS= read -r -d '' app; do
    if [[ "$VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        plutil -replace CFBundleShortVersionString -string "${VERSION#v}" "$app/Contents/Info.plist"
    fi
    codesign --force --deep --sign - "${app}"
    codesign --verify --deep --strict "$app"
done

# ---- /Applications へのシンボリックリンクと README ------------------
ln -s /Applications "${ROOT}/Applications"
[ -f "${REPO_ROOT}/README.md" ] && cp "${REPO_ROOT}/README.md" "${ROOT}/README.md"

# ---- DMG 作成 (UDZO: zlib 圧縮・全 macOS で展開可能) ------------------
rm -f "${DMG_PATH}"
hdiutil create \
    -volname "${VOL_NAME}" \
    -srcfolder "${ROOT}" \
    -fs HFS+ \
    -format UDZO -imagekey zlib-level=9 \
    -ov "${DMG_PATH}"

echo ""
echo "==> 作成完了: ${DMG_PATH}"
hdiutil imageinfo "${DMG_PATH}" | grep -E "Format|total bytes" || true

python3 "$REPO_ROOT/scripts/make_cask.py" "$DMG_PATH" "$ROOT"
