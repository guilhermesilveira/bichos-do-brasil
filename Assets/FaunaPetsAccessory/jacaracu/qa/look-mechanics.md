# Jacaracu look mechanics

Jacaracu looks around by aiming his long snout and moving his pupils while the low torso, planted feet, belly, and tail base stay anchored. The head yaws or pitches from the neck; the tail tip may follow by one restrained increment. The amber dorsal plates and turquoise triangular tessellation are rigid anatomy: they stay attached to the back and reveal or occlude naturally as the head and upper torso turn, never sliding like an accessory.

Motion budget: each 22.5-degree step advances pupil position, snout aim, and head yaw or pitch evenly. Body scale, belly contact, tail base, armor geometry, and baseline remain stable. Do not rotate or tilt the whole sprite.

- `000 up`: snout pitches toward the top edge and foreshortens; pupils rise; more underside of the jaw is visible.
- `090 screen-right`: snout tip points unmistakably to the image's right; the left cheek and body side are most visible; pupils sit rightward.
- `180 down`: snout pitches toward the bottom edge and foreshortens; pupils lower; more top of the head is visible.
- `270 screen-left`: snout tip points unmistakably to the image's left; the right cheek and body side are most visible; pupils sit leftward.

Diagonals interpolate these families evenly. The tessellated dorsal ridge must remain a large, readable amber-and-turquoise mathematical structure in all sixteen directions.
