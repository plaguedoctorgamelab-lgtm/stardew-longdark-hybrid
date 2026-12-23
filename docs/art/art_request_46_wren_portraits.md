# Strange Ranger: Art Request 46, Wren's four faces

From the lab, 23 December 2026, for `docs/Four Townsfolk Spec.md` (question 4, Mark's yes). One small sheet.

In town, Wren wears a yellow apron over a white shirt. In her talk box she wears an olive field jacket, so the face and the person don't match. Her four faces also have no backdrop, while Marge's, Bev's and Sol's have a cream one.

**Already in the game, so not asked for:** Wren's walk sheet (`npc_wren`), which stays as it is, and every other face.

## Rules

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Drafts:** big drafts are fine.
- **Same size as today:** each portrait is 64 × 64, head and shoulders.
- **Same face:** put `portrait_wren_neutral` in the prompt as the reference. Only the clothes and the backdrop change.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

---

## Wren Okafor, who runs the Percolator

- **Keep:** her dark curly hair to the jaw, the small green leaf clip (on the right as you look at her), her freckles and her big dark eyes.
- **Change:** a sunflower-yellow barista apron (about `#e8a92c`, as on her walk sheet) with two straps over a white shirt with an open collar. No jacket.
- **Backdrop:** plain flat cream, about `#fdecd0`, filling the square to its edges, like Bev's and Sol's.

| Name | Size | What to draw |
| --- | --- | --- |
| `portrait_wren_neutral` | 64 × 64 | Calm, a little tired, looking at you |
| `portrait_wren_happy` | 64 × 64 | Eyes closed, a small open smile |
| `portrait_wren_sad` | 64 × 64 | Brows up in the middle, a small frown |
| `portrait_wren_surprised` | 64 × 64 | Eyes wide, mouth a small "o" |

**Check:** put the new face beside `npc_wren`. The yellow apron should be the first thing that matches.

---

Name the sheet `ar46_wren_portraits.png`, four faces in a row in the order above, or send them one by one. The lab cuts them and drops them in, with no other change.
