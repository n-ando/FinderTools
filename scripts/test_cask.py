"""Offline check of the release tag, checksum, dependencies and theme paths."""
import hashlib
from pathlib import Path
import tempfile

from make_cask import render

with tempfile.TemporaryDirectory(dir=Path(__file__).resolve().parent) as tmp:
    stage = Path(tmp)
    image = stage / 'FinderTools-v1.2.3.dmg'
    image.write_bytes(b'test release')
    for theme in ('light', 'dark'):
        for name in ('Shlink', 'FinderZIP'):
            (stage / f'{theme.title()} Theme' / f'{name}_{theme}.app').mkdir(parents=True)
    cask = render(image, stage)
    assert hashlib.sha256(image.read_bytes()).hexdigest() in cask
    assert 'version "1.2.3"' in cask
    assert '/download/v1.2.3/FinderTools-v1.2.3.dmg' in cask.replace('#{version}', '1.2.3')
    assert not any("microsoft-" in line for line in cask.splitlines() if line.strip().startswith("depends_on "))
    assert 'depends_on formula: ["ffmpeg", "ghostscript", "imagemagick", "pandoc", "python3", "sevenzip"]' in cask
    assert 'depends_on cask: ["mactex", "visual-studio-code"]' in cask
    assert 'app "Light Theme/Shlink_light.app", target: "FinderTools/Shlink_light.app"' in cask
    assert 'app "Dark Theme/Shlink_dark.app", target: "FinderTools_dark/Shlink_dark.app"' in cask
    assert cask.count('  app "') == 4
print('Cask generation tests passed')
