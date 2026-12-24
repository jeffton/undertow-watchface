"""Capture native watch face layouts with deterministic demo inputs."""

from argparse import ArgumentParser
from functools import partial
from pathlib import Path
import re

from PIL import Image

from simulator import capture


STATES = {
    "fog": {},
    "winter": {
        "dayModel.date": '"MÅN 28"',
        "secondModel.heartRate": "199",
        "secondModel.notificationCount": "99",
        "weatherModel.temperature": '"-10°"',
        "weatherModel.windSpeed": '"25"',
        "weatherModel.seaTemperature": '"-2°"',
        "weatherModel.waveHeight": '"3.0"',
        "weatherModel.uvIndex": "11",
        "minuteModel.bodyBattery": "100",
        "minuteModel.steps": "new DailyWeekly(30000, 30000, 10000)",
    },
    "rain": {
        "dayModel.date": '"WED 30"',
        "minuteModel.steps": "new DailyWeekly(10000, 10000, 10000)",
        "secondModel.heartRate": '"--"',
        "secondModel.notificationCount": "0",
        "weatherModel.condition": '"heavy rain"',
        "weatherModel.windSpeed": '"17"',
        "weatherModel.temperature": '"7°"',
        "minuteModel.pressure": "null",
    },
    "night": {
        "demoHour": "22",
        "dayModel.date": '"MON 31"',
        "dayModel.alarm": "false",
        "minuteModel.steps": "new DailyWeekly(0, 0, 10000)",
        "secondModel.notificationCount": "1",
        "secondModel.isPhoneConnected": "false",
        "weatherModel.condition": '"snow"',
        "weatherModel.uvIndex": "0",
    },
    "inland": {
        "demoHour": "4",
        "dayModel.date": '"SÖN 3"',
        "secondModel.doNotDisturb": "true",
        "weatherModel.condition": '"thunder"',
        "weatherModel.seaTemperature": "null",
        "weatherModel.uvIndex": "null",
        "minuteModel.bodyBattery": "null",
    },
    "clear": {
        "demoHour": "15",
        "dayModel.date": '"FRI 8"',
        "secondModel.notificationCount": "9",
        "weatherModel.condition": '"sunny"',
        "weatherModel.uvIndex": "4",
        "minuteModel.steps": "new DailyWeekly(6500, 6500, 10000)",
    },
}


def configure(values, code):
    for field, value in values.items():
        pattern = rf"self\.{re.escape(field)} = [^;]+;"
        code, count = re.subn(pattern, f"self.{field} = {value};", code)
        if count != 1:
            raise ValueError(f"{field} matched {count} demo assignments")
    return code


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--device", choices=("instinct2", "instinct3amoled45mm"), default="instinct2")
    args = parser.parse_args()
    folder = args.output.resolve()
    amoled = args.device == "instinct3amoled45mm"
    size = 390 if amoled else 176
    sheets = {"": Image.new("RGB", (3 * size, 2 * size))}
    if amoled:
        sheets["-aod"] = Image.new("RGB", (3 * size, 2 * size))
    for index, (name, values) in enumerate(STATES.items()):
        capture(folder / name, partial(configure, values), args.device)
        for suffix, sheet in sheets.items():
            with Image.open(folder / name / f"watch-screen{suffix}.png") as screen:
                sheet.paste(screen, (index % 3 * size, index // 3 * size))
    for suffix, sheet in sheets.items():
        sheet.save(folder / f"states{suffix}.png")
    if not amoled:
        sheet = sheets[""]
        sheet.resize((sheet.width * 4, sheet.height * 4), Image.Resampling.NEAREST).save(folder / "states-4x.png")


if __name__ == "__main__":
    main()
