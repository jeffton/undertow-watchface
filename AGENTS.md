Skip comments.

Use typing for everything the compiler permits. Let local variable types be inferred where Monkey C rejects explicit local typing.

## Linux build environment

The Arch server uses Connect IQ SDK 9.3.0 (20 October 2026), Instinct 3 AMOLED 45 mm device support and fonts under `~/.Garmin/ConnectIQ/`. The signing key is `~/.Garmin/ConnectIQ/Keys/developer_key.der`. `monkeyc` and `monkeydo` wrappers in `/usr/local/bin/` follow `current-sdk.cfg`.

`connect-iq-sdk-manager` 0.8.4 is installed in `~/.local/bin/`. Check Garmin's [SDK page](https://developer.garmin.com/connect-iq/sdk/) and the installed SDK's `doc/docs/Readme/History.html` before upgrading:

```bash
connect-iq-sdk-manager sdk list
connect-iq-sdk-manager sdk set <latest-stable-version>
connect-iq-sdk-manager device download --manifest=manifest.xml --include-fonts
```

The existing SDK login token is stored locally. If reauthentication is required, load the existing Garmin credentials into the manager's `GARMIN_USERNAME`/`GARMIN_PASSWORD` environment variables without printing them or passing them as command-line arguments.

## Configuration

`source/background/WakeServiceSettings.mc` is ignored by Git. For compile-only/demo work, copy the empty template if the generated file is missing:

```bash
cp source/background/WakeServiceSettings.mc.template source/background/WakeServiceSettings.mc
```

For a usable sideload build, generate it from the deployed Wake configuration without printing the API key:

```bash
python3 - <<'PY'
import json
from pathlib import Path
options = json.load(open('/etc/wake-service/options.json'))
key = next(item['key'] for item in options['apiKeys'] if item['type'] == 'full')
Path('source/background/WakeServiceSettings.mc').write_text(
    'import Toybox.Lang;\n\n(:background)\nmodule WakeServiceSettings {\n'
    '  const URL as String = "https://wake.roybot.se/sync";\n'
    f'  const API_KEY as String = "{key}";\n'
    '}\n'
)
PY
```

Never commit this generated file.

## Build

Always compile after changes:

```bash
mkdir -p bin
monkeyc -o bin/Undertow.prg -f monkey.jungle \
  -y "$HOME/.Garmin/ConnectIQ/Keys/developer_key.der" \
  -d instinct3amoled45mm_sim -l 1 -w
```

For a sideloadable release, use the real Wake configuration and add `-r`:

```bash
mkdir -p dist/instinct3amoled45mm
monkeyc -o dist/instinct3amoled45mm/Undertow.prg -f monkey.jungle \
  -y "$HOME/.Garmin/ConnectIQ/Keys/developer_key.der" \
  -d instinct3amoled45mm -l 1 -w -r
```

`bin/`, `dist/` and the generated Wake settings must remain uncommitted.

## Simulator and screenshots

The simulator requires legacy GTK/WebKit libraries absent on the host. Podman runs it with Xvfb in an Ubuntu 22.04 image; no host ports or network are exposed. Build the image once:

```bash
podman --cgroup-manager=cgroupfs build \
  -t localhost/garmin-connectiq-sim:22.04 -f scripts/Containerfile scripts
```

Run from the repo:

```bash
bash scripts/simulate.sh
python3 scripts/capture-states.py dist/states
python3 scripts/capture-states.py --readme dist/readme
python3 scripts/capture-states.py --light --readme dist/readme-light
python3 scripts/test-solar-curve.py
python3 scripts/test-amoled.py
```

Debug builds use `DemoModelsRepository`. The harness captures the simulator's native 390×390 export for `watch-screen.png` and switches to Always-On for `watch-screen-aod.png`, checking the lit-pixel budget against the circular display. The regression suite also verifies cold start without Wake data, workout ring states, recovery dial, solar curve continuity, and disjoint frames across consecutive minutes.

Device fonts and their existing Bitstream aliases are preserved in `~/.Garmin/ConnectIQ/Fonts/`. If setting up from scratch and Garmin's API rejects the three generic filenames containing spaces, install aliases from the corresponding Garmin fonts:

```bash
F="$HOME/.Garmin/ConnectIQ/Fonts"
cp "$F/FNT_006B388800_0000_GARMIN_16.cft" "$F/bitstreamVeraSans 16.cft"
cp "$F/FNT_006B388800_0000_GARMIN_20.cft" "$F/bitstreamVeraSans 21.cft"
cp "$F/FNT_006B388800_0000_GARMIN_30.cft" "$F/bitstreamVeraSans 27.cft"
```
