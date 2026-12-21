from pathlib import Path
import shutil
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]


def prepare(folder):
    folder.mkdir()
    for name in ("manifest.xml", "monkey.jungle"):
        shutil.copy(ROOT / name, folder)
    shutil.copytree(ROOT / "resources", folder / "resources")
    source = folder / "source"
    shutil.copytree(ROOT / "source", source, ignore=shutil.ignore_patterns("WakeServiceSettings.mc"))
    template = source / "background/WakeServiceSettings.mc.template"
    shutil.copy(template, template.with_suffix(""))
    scripts = folder / "scripts"
    scripts.mkdir()
    return shutil.copy(ROOT / "scripts/simulate.sh", scripts)


def capture(output, configure):
    with tempfile.TemporaryDirectory() as work:
        folder = Path(work) / "app"
        simulator = prepare(folder)
        demo = folder / "source/DemoModelsRepository.mc"
        demo.write_text(configure(demo.read_text()))
        subprocess.run(["bash", simulator, output], check=True)
