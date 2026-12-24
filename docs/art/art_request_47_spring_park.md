# Strange Ranger: Art Request 47, the park in spring

**In the game since 0.11.66 (23 December 2026).** Mark sent three sheets and a sixth tree, a green birch; all are used. Cut by `tools/cut_ar47.py`.

From the lab, 23 December 2026, for `docs/Park in Spring Spec.md` (question 5, Mark's yes). Two small sheets, and a third if Mark wants it.

The lab photographed sixteen places in Lantern Meadows in spring, by day, at dusk, at night and in the rain. Most of it holds together. These things look unfinished (`ar47_as_it_is.png`: the cart trail, the high water, the trees):

1. **The cart trail** reads as crate slats. Every tile has a dark bar along its edge, so they never join into a road.
2. **The faint path** is speckled rather than worn, the same fault the art audit found.
3. **The high water** near the Old Cabin is a bare pool. Nothing says "the river came up over the trail".
4. **Maples, aspens and one birch are red and gold in spring** (`ar47_trees_today.png`). See the question at the end.

## Rules

- **Style:** the bright palette, a one-pixel dark outline on objects (never on ground tiles), light from the top left.
- **Drafts:** big drafts are fine. The lab cuts them down.
- **Ground tiles must join** to themselves on all four sides, with no border, frame or dark edge.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

---

## Sheet 1: the ground (`ar47_ground.png`)

Put `ground_trail` in the prompt as the reference: the same sandy dirt, seen from straight above. Two or three tones, big flat shapes.

| Name | Size | What to draw |
| --- | --- | --- |
| `ground_cart_trail` | 16 × 16 | The trail's dirt with two soft wheel ruts running top to bottom, a shade darker, the same distance apart on every tile |
| `ground_cart_trail_alt_1` | 16 × 16 | The same, one small stone between the ruts |
| `ground_cart_trail_alt_2` | 16 × 16 | The same, a tuft of grass between the ruts |
| `ground_cart_trail_alt_3` | 16 × 16 | The same, one rut a little deeper |
| `ground_cart_trail_alt_4` | 16 × 16 | The same, a few pebbles |
| `ground_cart_trail_alt_5` | 16 × 16 | The same, a dried puddle in one rut |
| `ground_faint_path_0` to `_3` | 16 × 16 each | Grass worn thin: a few flat patches of bare earth, see-through everywhere else so the ground shows. Four different patches |

## Sheet 2: the high water (`ar47_high_water.png`)

| Name | Size | What to draw |
| --- | --- | --- |
| `obj_high_water` | 32 × 32 | A trail post standing in water to its middle, a ripple round it and a small branch caught against it. This is what the ranger presses X on |
| `obj_flood_drift` | 32 × 16 | Drifted twigs, leaves and one floating plank, lying on water |
| `obj_flood_reeds` | 16 × 16 | Grass tips poking out of the water |

---

## Question

1. **The red and gold trees.** Two maples, two aspens and one birch are in autumn colors all year. Would you like green ones for spring and summer? Suggested: yes, as a third sheet, keeping today's pictures for autumn.

   | Name | Size | What to draw |
   | --- | --- | --- |
   | `obj_tree_maple`, `obj_tree_maple_alt_1` | 32 × 48 each | The same trees, fresh green leaves |
   | `obj_tree_aspen`, `obj_tree_aspen_alt_1` | 32 × 48 each | The same trees, pale green leaves |
   | `obj_tree_birch_alt_1` | 32 × 48 | The same tree, green leaves |
