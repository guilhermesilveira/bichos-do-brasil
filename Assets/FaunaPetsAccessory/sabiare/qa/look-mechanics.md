# Sabiare look mechanics

Sabiare looks around by turning and pitching his head, aiming his beak, and moving his pupil while the breast, feet, and baseline stay anchored. The neck gives a small natural follow-through. His indigo wing is part of the body, and the broad white sine wave is part of that wing surface; both remain attached and deform only with the wing's natural perspective.

Motion budget: every 22.5-degree step advances pupil position, beak aim, and head yaw or pitch by one even increment. Body scale, planted feet, orange breast, wing attachment, sine-wave topology, and baseline remain stable. Do not rotate the whole sprite.

- `000 up`: beak and face pitch toward the top edge and foreshorten; pupil rises; breast stays planted.
- `090 screen-right`: beak tip points unmistakably to the image's right; the left side of the face and indigo wing are most visible; pupil sits rightward.
- `180 down`: beak and face pitch toward the bottom edge and foreshorten; pupil lowers; more crown is visible.
- `270 screen-left`: beak tip points unmistakably to the image's left; the right side of the face is most visible and the transformed wing may partially occlude naturally; pupil sits leftward.

Diagonals interpolate these cardinal families evenly. Exactly one wide white sine curve must remain clear on exactly one indigo wing throughout all sixteen directions.
