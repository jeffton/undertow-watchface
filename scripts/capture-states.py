"""Capture native Instinct 3 AMOLED watch face layouts with deterministic demo inputs."""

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
        "weatherModel.windSpeedValue": "25",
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
        "weatherModel.windSpeedValue": "17",
        "weatherModel.temperature": '"7°"',
        "minuteModel.pressure": "null",
    },
    "night": {
        "demoHour": "22",
        "dayModel.date": '"MON 31"',
        "secondModel.alarm": "false",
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
        "weatherModel.condition": '"clear"',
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


def readme_face(code):
    fields = {
        "demoHour": "9",
        "demoMinute": "38",
        "demoSecond": "36",
        "dayModel.date": '"LÖR 20"',
        "dayModel.weekday": "5",
        "minuteModel.stress": "66",
        "minuteModel.steps": "new DailyWeekly(5000, 5000, 10000)",
        "minuteModel.activeMinutes": "new DailyWeekly(40, 240, 300)",
        "minuteModel.bodyBattery": "81",
        "minuteModel.recoveryTime": "12",
        "weatherModel.temperature": '"22°"',
        "weatherModel.windSpeed": '"5"',
        "weatherModel.windSpeedValue": "5",
        "weatherModel.waveHeight": '"0.3"',
        "weatherModel.uvIndex": "3",
        "weatherModel.seaTemperature": '"18°"',
        "weatherModel.condition": '"partly cloudy 60"',
    }
    code = re.sub(r"DEMO_DAY_UTC as Number = \d+;", "DEMO_DAY_UTC as Number = 1781913600;", code)
    return configure(fields, code)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--readme", action="store_true", help="Capture only the two README images")
    parser.add_argument("--light", action="store_true", help="Render Undertow Light")
    args = parser.parse_args()
    folder = args.output.resolve()
    if args.readme:
        capture(folder, readme_face, light=args.light)
        return

    size = 390
    sheets = {
        "": Image.new("RGB", (3 * size, 2 * size)),
        "-aod": Image.new("RGB", (3 * size, 2 * size)),
    }
    for index, (name, values) in enumerate(STATES.items()):
        capture(folder / name, partial(configure, values), light=args.light)
        for suffix, sheet in sheets.items():
            with Image.open(folder / name / f"watch-screen{suffix}.png") as screen:
                sheet.paste(screen, (index % 3 * size, index // 3 * size))
    for suffix, sheet in sheets.items():
        sheet.save(folder / f"states{suffix}.png")


if __name__ == "__main__":
    main()
