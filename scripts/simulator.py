from pathlib import Path
import shutil
import subprocess
import tempfile
from xml.etree import ElementTree


ROOT = Path(__file__).resolve().parents[1]


def prepare(folder):
    folder.mkdir()
    for name in ("manifest.xml", "monkey.jungle"):
        shutil.copy(ROOT / name, folder)
    for name in ("source", "resources"):
        shutil.copytree(ROOT / name, folder / name, ignore=shutil.ignore_patterns("WakeServiceSettings.mc"))
    template = folder / "source/background/WakeServiceSettings.mc.template"
    shutil.copy(template, template.with_suffix(""))
    scripts = folder / "scripts"
    scripts.mkdir()
    return shutil.copy(ROOT / "scripts/simulate.sh", scripts)


def capture(output, configure, device="instinct3amoled45mm", *, light=False):
    with tempfile.TemporaryDirectory() as work:
        folder = Path(work) / "app"
        simulator = prepare(folder)
        if light:
            settings = folder / "resources/settings.xml"
            resources = ElementTree.parse(settings)
            resources.find("./properties/property[@id='look']").text = "1"
            resources.write(settings)
        demo = folder / "source/DemoModelsRepository.mc"
        demo.write_text(configure(demo.read_text()))
        subprocess.run(["bash", simulator, output, device], check=True)
