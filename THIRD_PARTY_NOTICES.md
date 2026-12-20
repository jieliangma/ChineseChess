# Third-Party Notices

The original code in this repository is licensed under the GNU General Public
License, version 3. See `LICENSE`.

## Pikafish

- Project: Pikafish
- Source: https://github.com/official-pikafish/Pikafish
- Version: tag `Pikafish-2026-09-06`, commit `4c17cee11f888ae1d48a9494f2e2239f019f0a1f`
- License: GNU General Public License, version 3
- Use here: downloaded and built locally from source by
  `Scripts/fetch-engine.sh`, then bundled as a separate UCI executable.
  The engine binary is not committed to this repository.
- License text: `Vendor/Pikafish/LICENSE` and inside the app at
  `Contents/Resources/Pikafish/LICENSE`.

## Pikafish NNUE network and training data

- Network file: `pikafish.nnue`, matching the Pikafish 2026-09-06 release.
- Network source: https://github.com/official-pikafish/Networks
- Training data: Pika Xiangqi Zero (PX0).
- SHA256: `7d13d73569a9b571ba0eb20cf1596247bc2a42738967e61afef6482b231e900e`
- License: see `Vendor/Pikafish/NNUE-License.md` and inside the app at
  `Contents/Resources/Pikafish/NNUE-License.md`. The weights are only for legal
  use and may not be used commercially without permission.
- The weights file is not committed to this repository; it is downloaded from
  the official release and verified by `Scripts/fetch-engine.sh`.

## Bundled sounds

- `Resources/Sounds/move.wav` and `Resources/Sounds/capture.wav`: wooden piece
  knock effects synthesized procedurally for this project; no third-party
  samples are used.
- `Resources/Sounds/check.wav` and `Resources/Sounds/in-check.wav`: “将军” and
  “被将军” prompts generated with the macOS `say` command (Tingting zh-CN
  voice).

## Other

The SwiftUI interface, Xiangqi rules engine, UCI client, and game flow use only
Apple system frameworks. No other third-party libraries are included.
