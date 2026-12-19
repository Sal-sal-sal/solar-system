# Solar System

A stylized animated solar system with eight planets, curved orbits and a warm sun.

[Project page](https://saladin-fun-staff.vercel.app/fun_staff/solar-system/) · [Download shader ZIP](https://saladin-fun-staff.vercel.app/fun_staff/solar-system.zip)

![Solar System running in Kitty](preview.webp)

## Requirements

- Kitty 0.51.1 is the tested baseline on macOS. Other builds need Kitty’s Slang custom shader support.
- Use a shell and Git for the clone commands, or a ZIP extractor for the downloadable bundle.
- Kitty compiles the included shader files when it loads the pipeline. No external shader compiler is required.

[Kitty custom shader documentation](https://sw.kovidgoyal.net/kitty/custom-shaders/)

## Try in a new window

```sh
git clone https://github.com/Sal-sal-sal/solar-system.git
cd solar-system
kitty -o "custom_shaders=$PWD/shaders/solar-system.pipeline"
```

The absolute path loads the pipeline from the checkout and leaves `kitty.conf` as it is.
For a ZIP download, extract it into an empty directory and run `kitty -o "custom_shaders=$PWD/solar-system.pipeline"` from the extracted folder.

## Install by preset name

From the repository root, copy the pipeline and its support files into the active Kitty shader directory.
If a file already exists, `cp -Ri` asks before replacing it.
Review differences before replacing a customized file.

```sh
kitty_dir="${KITTY_CONFIG_DIRECTORY:-${XDG_CONFIG_HOME:-$HOME/.config}/kitty}"
mkdir -p "$kitty_dir/shaders"
cp -Ri shaders/. "$kitty_dir/shaders/"
kitty -o custom_shaders=solar-system
```

For an extracted ZIP, copy the contents of the extracted folder instead of `shaders/.`.
Install alternate presets from their folders if this project lists them below.

## Enable at startup

Set the following line in `kitty.conf` inside the active Kitty configuration directory.

```text
custom_shaders solar-system
```

Replace an existing `custom_shaders` setting if you want this preset to take its place.
The change takes effect in a new Kitty process.
To disable it, remove the line or restore your previous setting and open Kitty again.


## Configure

Open the installed `solar-system.pipeline`.
Edit the existing ORIGIN line and add INTENSITY at the top.
Start a new Kitty process after saving.

```text
var float2 ORIGIN = float2(0.59, 0.48)
var float INTENSITY = 0.65
```

| Setting | Values | Effect |
| --- | --- | --- |
| `ORIGIN` | float2(x, y) | Sets the sun and orbit center in normalized coordinates measured from the lower-left corner. |
| `INTENSITY` | 0.0–1.0 | Try 0.65 to lower the glow. |

## Verify and troubleshoot

Try the launch command with debug output.

```sh
kitty --debug-rendering -o "custom_shaders=$PWD/shaders/solar-system.pipeline"
```

Confirm that the pipeline loads and the background appears behind normal terminal text.

- **No effect.** Check kitty --version, then try the absolute pipeline command. A relative preset name only works after installation in the active Kitty shader directory.
- **Missing shader.** Keep the dependency folders beside the pipeline. Open a fresh Kitty process with --debug-rendering to inspect shader errors.
- **Config change appears ignored.** Start a new Kitty process after editing a pipeline or kitty.conf. Check for duplicate custom_shaders settings and config includes.
- **Background is faint.** Try setting background_opacity to 1 for a quick comparison. Terminal opacity and theme colors affect how the shader looks.

## Agent skill

Use the [Kitty shader installation skill](https://saladin-fun-staff.vercel.app/fun_staff/skill/) for project selection, prerequisite checks, installation and verification.

## Contributing

Pull requests and issues are welcome.
See [CONTRIBUTING.md](CONTRIBUTING.md) for what to include.
