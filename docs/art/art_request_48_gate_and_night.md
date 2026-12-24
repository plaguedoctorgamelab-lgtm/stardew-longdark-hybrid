# Strange Ranger: Art Request 48, the park gate and the night

From the lab, 24 December 2026, for `docs/Polish Pass Spec.md`. **The spec is approved (Mark, 24 Dec), so it's ready to draw.** Two sheets.

![The park gate today, at the left](polish/gate_today.png)

The gate is at the left edge: 27 pixels wide, beside a station about 160 wide.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

Big drafts are fine. The lab cuts them down.

## Sheet 1: the gate (`ar48_gate.png`)

Put `obj_park_sign` and the ranger station in the prompt as references: the same logs and the same carved board. A see-through background.

| Name | Size | What to draw |
| --- | --- | --- |
| `obj_park_arch` | 96 × 80 | A park entrance arch seen from the front: two thick log posts on stone feet, a heavy log across the top, a long blank board hanging from it on two chains, a small compass-with-eye emblem above the board. The road passes between the posts, so nothing stands there. **Leave the board blank:** the game carves the park's name on it |
| `obj_park_arch_snow` | 96 × 80 | The same, snow along the top log and the stone feet |
| `obj_park_arch_lantern` | 16 × 16 | One lit lantern to hang from a post at night |

## Sheet 2: the night (`ar48_night.png`)

Full-screen pictures, like `vig_first_night`. The same view each time: from the ranger's bed, through the station window, to the pines. The room is dark and warm, with a corner of quilt at the bottom.

| Name | Size | What to draw |
| --- | --- | --- |
| `vig_night_clear` | 240 × 135 | Stars over the pines. **No moon:** the game adds the right one |
| `vig_night_rain` | 240 × 135 | Rain on the glass, dark clouds |
| `vig_night_snow` | 240 × 135 | Snow falling, snow on the sill |
| `vig_night_dawn` | 240 × 135 | First light, pink over the pines |

A night under canvas or a night away from the station uses the same pictures for now.
