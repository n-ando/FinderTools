"""Install the shared helper and refresh Automator actions before signing."""
import plistlib
import shutil
import sys
from pathlib import Path

here = Path(__file__).resolve().parent


def pdf_source(client):
    launch = client + '\nprogress_start AnyToPDF "$PPID"\nprintf %s "$progress_file"'
    literal = launch.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')
    source = (here.parent / 'AnyToPDF/src/workflow/apple_script.as').read_text()
    return source.replace('__LAUNCH__', literal)


def install(app, name, variant):
    contents = Path(app) / "Contents"
    helpers = contents / "Helpers"
    helpers.mkdir(exist_ok=True)
    shutil.copy2(here / "build/FinderProgress", helpers)
    workflow = contents / "document.wflow"
    doc = plistlib.loads(workflow.read_bytes())
    bundle_id = f"jp.go.aist.nando.{name}.{variant}"
    client = (here / "client.sh").read_text().replace("__BUNDLE_ID__", bundle_id)
    src = here.parent / name / "src/workflow"
    params = [a["action"]["ActionParameters"] for a in doc["actions"]]
    if name == "AnyToPDF":
        params[-1]["source"] = pdf_source(client)
    else:
        if name == "Shlink":
            params[0]["source"] = (src / "apple_script.as").read_text()
        params[-1]["COMMAND_STRING"] = (src / "script.sh").read_text().replace("# __PROGRESS_CLIENT__", client)
    workflow.write_bytes(plistlib.dumps(doc, sort_keys=False))


if __name__ == "__main__":
    install(*sys.argv[1:])
