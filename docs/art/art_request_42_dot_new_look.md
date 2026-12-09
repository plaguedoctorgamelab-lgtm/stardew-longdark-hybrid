# Strange Ranger: Art Request 42, Dot's New Look

From the lab, 8 December 2026, for `docs/Town Talk Spec.md` (stage 3). Play testers mix Dot up with Agnes: both are older women with grey or white hair, glasses on a chain and a cardigan. Dot also no longer keeps the grocery. Mrs. Ferreira, its first clerk, is back behind that counter with her own pictures. Dot is now only the postmistress, so her look should say "post office" at a glance.

**Already in the game, so not asked for:** Mrs. Ferreira's pictures (her old sheet from 0.9.6), Agnes's pictures, the post office room, Dot's push-pin and her vignette.

There's one sheet.

## Rules for the sheet

The rules are the same as Art Requests 33 to 41:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Same sizes as today:** the walk sheet is 64 × 128 (four directions, four steps, like `npc_rosa`), and each portrait is 64 × 64.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

---

## D1. Dot Fairweather, postmistress

Dot is in her 60s: precise, cheerful and tidy, and she hums as she works. Keep her face and her neat grey bun with a pencil in it, so she's still herself. What changes is everything that made her look like Agnes:

- **A postmistress's cap:** a small, stiff, post-office-red peaked cap with a white band and a tiny brass badge.
- **A bright cardigan:** sunflower yellow (about `#f2c230`), buttoned, over a crisp white blouse. No navy and no plum, because Agnes wears plum.
- **No glasses on a chain.** Agnes keeps those. If Dot needs glasses, she has small round red frames.
- **A red satchel** on a strap across her body, with a white envelope sticking out.
- Sensible brown shoes and a grey skirt to the knee.

| Name | Size | What to draw |
| --- | --- | --- |
| `npc_dot` | 64 × 128 | Dot's walk sheet as above: four directions, four steps. The red cap and yellow cardigan should read clearly even at 16 pixels wide |
| `portrait_dot_neutral` | 64 × 64 | Dot's face: the red cap, the yellow cardigan collar, a pleasant, businesslike look |
| `portrait_dot_happy` | 64 × 64 | Humming, eyes closed, a little smile |
| `portrait_dot_sad` | 64 × 64 | A letter that didn't come: brows up, mouth a small line |
| `portrait_dot_surprised` | 64 × 64 | Eyebrows up and mouth open, one hand holding the cap on |

**Check against Agnes:** put the new portrait beside `portrait_agnes_neutral`. Before anything else, someone should see a red cap and a yellow cardigan next to white hair and plum.

---

## Questions, with the lab's suggestions

1. **The colours.** The lab suggests post-office red and sunflower yellow, which no other townsperson wears together. Or would you like a different bright colour?
2. **The cap indoors.** The lab suggests she wears it all the time, at work and around town, so you can always spot her.

---

Name the sheet `ar42_D1_dot_new_look.png`, or send the pictures one by one. The lab cuts them, drops them in and builds it.
