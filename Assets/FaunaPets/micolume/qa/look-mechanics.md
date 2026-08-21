# Micolume look mechanics

Micolume keeps the feet, hips, and lower torso anchored at one stable baseline. The large eyes lead each gaze as physical eyeballs within the same sockets; the muzzle and head follow with a small natural pitch or yaw, and the golden mane, ears, shoulders, and tail respond subtly without changing identity or scale.

Motion budget: each 22.5-degree step moves the pupils, nose, head angle, and upper torso by a similar small amount. The body must never rotate as one flat sprite, slide within the cell, or change size. The long tail stays attached and mostly stable, with only restrained follow-through.

- 000 up: frontal body; chin and muzzle lift; pupils and eyelids clearly aim upward; both ears remain visible.
- 090 screen-right: head turns to screen-right; nose and pupils pass right of head center; the left cheek and mane become more visible while the far cheek recedes.
- 180 down: frontal body; chin and muzzle lower; pupils and eyelids clearly aim downward; mane compresses subtly under the lowered head.
- 270 screen-left: head turns to screen-left; nose and pupils pass left of head center; the right cheek and mane become more visible while the far cheek recedes.

Diagonals interpolate evenly between these pose families. No new eyes, props, effects, shadows, labels, or detached marks.
