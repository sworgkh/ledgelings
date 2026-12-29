# Third-party notices

## TinyASR (GPL v3 or later)

`vendor/tinyasr/` is [TinyASR](https://github.com/dkaraush/tinyasr) by Telegram, commit
`8bdecc4d2bdd3eb53f3c7961372f8b102ea86dd0`, unchanged: its source, headers, README and licence.
Its models, demo pages and benchmarks are not included. It is under the GNU General Public License, version 3 or
later ([vendor/tinyasr/LICENSE](vendor/tinyasr/LICENSE)), with an extra permission for app
stores ([LICENSE-EXCEPTION.md](vendor/tinyasr/LICENSE-EXCEPTION.md)).

The apps contain it as a library (`Contents/Frameworks/libtinyasr.dylib` on macOS, `tinyasr.dll` on Windows), so **the built
app as a whole is distributed under the GPL, version 3 or later**. Ledgelings' own source files stay
under the MIT License. A build without the library (its file is absent) has no TinyASR in it, and this section does not apply to it. The complete source is this repository at the release's tag.

The language packs are not in this repository or in the app. The app fetches them from
[Telegram's page on Hugging Face](https://huggingface.co/TelegramMessenger/TinyASR), where they are under
the same licence. They were trained mainly on [YODAS v3](https://huggingface.co/datasets/espnet/yodas3)
(CC BY 3.0). The voice detector fetched with them is [Silero VAD](https://github.com/snakers4/silero-vad) (MIT).

## pixelfx

The effects in `Sources/LedgelingsCore/PixelFX/` (and their Windows twins) are a port of
[pixelfx](https://github.com/patch-gg/pixelfx), used under the MIT License:

```
MIT License

Copyright (c) 2026 Patch
Copyright (c) 2026 Hugo Duprez

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

pixelfx's own notices, which carry over to the port:


**Hugo Duprez.** `src/core/sim.js` and the effects that say so at the top of their file adapt Sprite Fusion's
open-source pixel art VFX (https://www.spritefusion.com/pixel-art-vfx), Copyright (c) 2026 Hugo Duprez, MIT License.

**Hollow Crown.** `src/core/act.js` adapts how Hollow Crown plays its skills (poses on 12 fps steps, hit-stops, the springy
straw target), from
https://github.com/rehan-remade/hollow-crown, Copyright (c) 2026 rehan-remade, MIT License.

**Patch Pixel.** The font in `gallery/fonts` is Patch's own and is not covered by this repository's MIT license. See
`gallery/fonts/NOTICE.md`.
