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
DMG_PATH="${DIST_DIR}/FinderTools-${VERSION}.dmg"

if [ ! -d "${APPS_DIR}" ] || ! ls "${APPS_DIR}"/*.app >/dev/null 2>&1; then
    echo "エラー: apps/ に .app が見つかりません。先に 'make all' を実行してください。" >&2
    exit 1
fi

STAGING="$(mktemp -d /tmp/findertools_dmg.XXXXXX)"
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
    codesign --force --deep --sign - "${app}"
done

# ---- /Applications へのシンボリックリンクと README ------------------
ln -s /Applications "${ROOT}/Applications"
[ -f "${REPO_ROOT}/README.md" ] && cp "${REPO_ROOT}/README.md" "${ROOT}/README.md"

# ---- DMG 作成 (UDZO: zlib 圧縮・全 macOS で展開可能) ------------------
mkdir -p "${DIST_DIR}"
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
