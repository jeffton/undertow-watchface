from pathlib import Path
import shutil
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]


def prepare(folder):
    folder.mkdir()
    for name in ("manifest.xml", "monkey.jungle"):
        shutil.copy(ROOT / name, folder)
    for name in ("source", "source-instinct2", "source-amoled", "resources", "resources-amoled"):
        shutil.copytree(ROOT / name, folder / name, ignore=shutil.ignore_patterns("WakeServiceSettings.mc"))
    template = folder / "source/background/WakeServiceSettings.mc.template"
    shutil.copy(template, template.with_suffix(""))
    scripts = folder / "scripts"
    scripts.mkdir()
    return shutil.copy(ROOT / "scripts/simulate.sh", scripts)


def capture(output, configure, device="instinct2"):
    with tempfile.TemporaryDirectory() as work:
        folder = Path(work) / "app"
        simulator = prepare(folder)
        demo = folder / "source/DemoModelsRepository.mc"
        demo.write_text(configure(demo.read_text()))
        subprocess.run(["bash", simulator, output, device], check=True)
