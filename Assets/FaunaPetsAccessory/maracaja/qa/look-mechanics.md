# Maracaja look mechanics

Maracaja looks around by moving his eyes first, then turning or pitching his head and ears while the chest, forepaws, haunches, and tail base stay anchored. The long tail tip may follow by one restrained increment. The deep-blue mantle is worn across one shoulder, so it follows the torso rigidly; the moon-phase disk stays attached to the mantle and changes only by perspective and natural occlusion.

Motion budget: every 22.5-degree step advances pupil position, head yaw or pitch, ear angle, and a small neck follow-through evenly. Body scale, paw placement, tail base, mantle attachment, lunar-disk design, and baseline remain stable. Do not rotate or tilt the whole sprite.

- `000 up`: muzzle pitches and foreshortens toward the top edge; pupils rise; ears angle slightly upward.
- `090 screen-right`: nose and pupils point unmistakably to the image's right; the left cheek and mantle shoulder are most visible.
- `180 down`: muzzle pitches and foreshortens toward the bottom edge; pupils lower; more crown is visible.
- `270 screen-left`: nose and pupils point unmistakably to the image's left; the right cheek is most visible and the mantle may be partially occluded naturally.

Diagonals interpolate these families evenly. The large moon-phase disk must remain a single readable mathematical identity element throughout all sixteen directions.
