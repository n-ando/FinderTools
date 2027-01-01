"""Run the PDF loop locally without opening Finder, Word, or PowerPoint."""
import os
import subprocess
import tempfile
from pathlib import Path

from install import here, pdf_source


with tempfile.TemporaryDirectory(dir=here) as work:
    work = Path(work)
    events = work / 'events'
    events.touch()
    client = (here / 'client.sh').read_text()
    source = pdf_source(client + '\nprogress_start() { progress_file="$PDF_TEST_EVENTS"; }\n')
    files = [work / name for name in ['sample.txt', 'unsupported.zzz', 'invalid.png']]
    for item in files:
        item.write_text('Hello World')
    # Replace the interactive portions, keeping progress handling and cupsfilter.
    source = source[:source.index('on run')] + '''on run argv
set selectedItems to {}
repeat with p in argv
    set end of selectedItems to (POSIX file (contents of p)) as alias
end repeat
set convertedCount to 0
set failedItems to {}
set unsupportedItems to {}
''' + source[source.index('set processedCount'):]
    source = (source[:source.index('set msg to')] + 'return convertedCount\nend run\n'
              + source[source.index('on convertMarkdownByPandoc('):])
    result = subprocess.run(['/usr/bin/osascript', '-', *files], input=source, text=True,
                            env=dict(os.environ, HOME=str(work), TMPDIR=str(work), PDF_TEST_EVENTS=str(events)),
                            check=True, capture_output=True)
    assert result.stdout.strip() == '1', result
    assert (work / 'sample.pdf').read_bytes().startswith(b'%PDF')
    fields = events.read_bytes().decode().split('\0')
    assert fields[::3] == ['add'] * 3 + ['run', 'done', 'run', 'skip', 'run', 'failed', 'end', ''], fields
    print('PDF progress tests passed')
