# Tucanto look mechanics

Tucanto looks around by turning and pitching his head and enormous bill while his torso, feet, and baseline stay anchored. His blue-ringed eye leads each step; the head and beak follow as one rigid anatomical unit. The gold astrolabe is fused into the beak base, so it follows the beak exactly without dangling, lagging, or changing shape.

Motion budget: every 22.5-degree step moves the pupil, head yaw/pitch, and bill aim by one even increment. Body scale, foot placement, lower-body anchor, bill length, astrolabe geometry, and baseline remain stable. Do not rotate or tilt the whole sprite.

- `000 up`: bill and face pitch clearly upward with some underside visible; pupil rises; torso remains front-readable.
- `090 screen-right`: bill tip and nose axis point unmistakably to the image's right; the left side of the head/bill is most visible; pupil sits rightward.
- `180 down`: bill and face pitch clearly downward with more upper bill visible; pupil lowers; feet and torso stay fixed.
- `270 screen-left`: bill tip and nose axis point unmistakably to the image's left; the right side of the head/bill is most visible; pupil sits leftward.

Diagonals interpolate the adjacent pose families evenly. The astrolabe may foreshorten with the bill but must remain a single thick gold cross-axis and tilted orbit physically embedded at the beak base in all sixteen directions.
