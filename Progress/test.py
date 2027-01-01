"""Offline workflow tests. Use private fixtures instead of Finder and Office."""
import os
from pathlib import Path
import subprocess
import tempfile
import zipfile

root = Path(__file__).resolve().parent.parent
client = (root / 'Progress/client.sh').read_text()
client += '\nprogress_start() { progress_file="$PWD/events"; }\n'


def workflow(name):
    return (root / name / 'src/workflow/script.sh').read_text().replace('# __PROGRESS_CLIENT__', client)


def run(script, *args):
    Path('events').write_bytes(b'')
    subprocess.run(['/bin/bash', '-c', script, 'test', *args], check=True)
    fields = Path('events').read_bytes().decode().split('\0')
    assert fields.pop() == '' and len(fields) % 3 == 0
    return list(zip(*[iter(fields)] * 3))


def test_zip():
    body = workflow('FinderZIP').split('compress_archive() {', 1)[1]
    script = client + '\nrelative_files=("$@")\ncompress_archive() {' + body
    files = ["日本 語's.txt", 'two.txt']
    for file in files:
        Path(file).write_text('test')
    for password in ['', 'p$[abc]']:
        output = 'protected.zip' if password else 'plain.zip'
        events = run(f"password='{password}'\noutput={output}\n" + script, *files)
        assert [value for op, _, value in events if op == 'archive'] == files, events
        assert events[-1][0] == 'end'
        with zipfile.ZipFile(output) as archive:
            assert len(archive.namelist()) == 2
            for file in archive.namelist():
                assert archive.read(file, pwd=password.encode()) == b'test'


def test_sevenzip_messages():
    # Mimic the order and -bb1 output of 7-Zip when it groups inputs by type.
    tool = Path('7zz')
    tool.write_text("""#!/bin/bash
[ "$1 $2 $3 $4" = "a -bb1 -bsp0 -t7z" ] || exit 1
touch archive.7z
printf '+ two.txt\\n+ one.txt\\n'
""")
    tool.chmod(0o700)
    body = workflow('FinderZIP').split('compress_archive() {', 1)[1]
    script = client + """
sevenzip=./7zz
choice=7zip
output=archive.7z
relative_files=(one.txt two.txt)
compress_archive() {""" + body
    events = run(script)
    assert [value for op, _, value in events if op == 'archive'] == ['two.txt', 'one.txt'], events


def test_shlink():
    with zipfile.ZipFile('slides.pptx', 'w') as office:
        office.writestr('ppt/media/a.jpg', os.urandom(4096))
        office.writestr('ppt/media/b.mp4', b'video')
    with zipfile.ZipFile('outer.zip', 'w') as archive:
        archive.write('slides.pptx')
    Path('broken.zip').write_text('broken')
    script = workflow('Shlink').replace('main "$@"', '''
notify() { :; }
shrink() { echo x > "${!#}"; }
IM_CMD=shrink
FFMPEG_CMD=
main "$@"''')
    events = run(script, '__FINDER_SHRINK_V2__', *(['ebook'] * 5),
                 str(Path('outer.zip').resolve()), str(Path('broken.zip').resolve()), 'none')
    paths = {value: row for op, row, value in events if op == 'add'}
    for path, state in [('ppt/media/a.jpg', 'done'), ('ppt/media/b.mp4', 'skip')]:
        row = paths[path]
        assert row.startswith('1.1.') and ('run', row, '') in events, events
        reason = 'FFmpeg が見つかりません' if state == 'skip' else ''
        assert (state, row, reason) in events, events
    assert ('done', '1', '') in events and ('failed', '2', '展開に失敗しました') in events, events
    assert events[-2:] == [('skip', '3', '通常のファイルではありません'), ('end', '', '')], events


def test_reasons():
    with zipfile.ZipFile('photos.zip', 'w') as archive:
        for i in range(7):
            archive.writestr(f'photos/{i}.jpg', b'jpeg')
    files = ['photos.zip', 'sample.pdf', 'clip.mp4', 'notes.txt']
    for name in files[1:]:
        Path(name).write_bytes(b'test')
    script = workflow('Shlink').replace('main "$@"', '''
notify() { :; }
IM_CMD=
GS_CMD=
FFMPEG_CMD=
main "$@"''')
    args = ['__FINDER_SHRINK_V2__', *(['ebook'] * 5)]
    events = run(script, *args, *[str(Path(f).resolve()) for f in files])
    assert events[0][0] == 'warning'
    assert events[0][2].endswith('brew install imagemagick ghostscript ffmpeg')
    skipped = {row: why for op, row, why in events if op == 'skip'}
    assert all(skipped[f'1.{i}'] == 'ImageMagick が見つかりません' for i in range(1, 8))
    assert 'Ghostscript' in skipped['2'] and 'FFmpeg' in skipped['3']
    assert skipped['4'] == '未対応のファイル形式です'
    Path('same.jpg').write_bytes(b'test')
    script = script.replace('IM_CMD=\nGS_CMD=\nFFMPEG_CMD=\n', '''
same_size() { cp "$1" "${!#}"; }
IM_CMD=same_size
GS_CMD=true
FFMPEG_CMD=true
''')
    events = run(script, *args, str(Path('same.jpg').resolve()))
    assert not any(op == 'warning' for op, _, _ in events)
    assert ('skip', '1', '縮小効果なし（4B → 4B）') in events, events


with tempfile.TemporaryDirectory(dir=root) as work:
    os.chdir(work)
    os.environ.update(HOME=work, TMPDIR=work)
    test_zip()
    test_sevenzip_messages()
    test_shlink()
    test_reasons()
    os.chdir(root)
print('Progress workflow tests passed')
