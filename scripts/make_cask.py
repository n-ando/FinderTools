"""Generate the tap artifact from the exact staged apps and final DMG."""
import hashlib
import re
import sys
from pathlib import Path


def render(dmg, staging):
    match = re.fullmatch(r"FinderTools-v?([0-9A-Za-z][0-9A-Za-z._-]*)\.dmg", dmg.name)
    if not match:
        raise ValueError(f"Unexpected DMG name: {dmg.name}")
    version = match.group(1)
    tag = dmg.stem[len("FinderTools-"):]
    if tag.startswith("v"):
        tag = "v#{version}"
    else:
        tag = "#{version}"
    sha = hashlib.sha256()
    with dmg.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            sha.update(block)

    apps = []
    for theme, target in [("Light Theme", "FinderTools"), ("Dark Theme", "FinderTools_dark")]:
        folder = staging / theme
        if not (folder / f"Shlink_{theme.split()[0].lower()}.app").is_dir():
            raise ValueError(f"Missing Shlink in {theme}")
        for app in sorted(folder.glob("*.app")):
            if not re.fullmatch(r"[A-Za-z0-9_-]+\.app", app.name):
                raise ValueError(f"Unexpected app name: {app.name}")
            apps.append(f'  app "{theme}/{app.name}", target: "{target}/{app.name}"')

    return f'''cask "findertools" do
  version "{version}"
  sha256 "{sha.hexdigest()}"

  url "https://github.com/n-ando/FinderTools/releases/download/{tag}/FinderTools-{tag}.dmg"
  name "FinderTools"
  desc "Finder toolbar utilities for macOS"
  homepage "https://github.com/n-ando/FinderTools"

  # FinderZIP: python3, 7zz / AnyToPDF: pandoc, LuaLaTeX, Word, PowerPoint
  # Shlink: ffmpeg, gs, magick / NewVSCode: code
  depends_on formula: ["ffmpeg", "ghostscript", "imagemagick", "pandoc", "python3", "sevenzip"]
  depends_on cask: ["mactex", "microsoft-powerpoint", "microsoft-word", "visual-studio-code"]
  depends_on macos: ">= :sonoma"

''' + "\n".join(apps) + """

  caveats <<~EOS
    Word と PowerPoint の利用には別途ライセンスと初期設定が必要です。
    MacTeX のインストール後はターミナルを開き直してください。
  EOS
end
"""


if __name__ == "__main__":
    image, root = map(Path, sys.argv[1:])
    output = image.with_name("findertools.rb")
    output.write_text(render(image, root))
    print(f"==> Cask: {output}")
