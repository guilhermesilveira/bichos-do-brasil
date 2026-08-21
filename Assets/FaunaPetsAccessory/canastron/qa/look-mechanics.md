# Canastron look mechanics

The lower torso, paws, tail base, and rigid geodesic shell stay anchored. Gaze is led by the pupils and the long snout, followed by a small natural head pitch or yaw; the shell never rotates to fake direction.

- `000 up`: pupils and snout pitch upward; more underside of the muzzle is visible while the paws and shell remain fixed.
- `090 screen-right`: head yaws toward the screen-right edge; the snout and pupils cross right of the head center and the left side of the face becomes more visible.
- `180 down`: pupils and snout aim below the head center; more of the top of the head is visible.
- `270 screen-left`: head yaws toward the screen-left edge; the snout and pupils cross left of the head center and the right side of the face becomes more visible.

Intermediate directions advance evenly in 22.5-degree steps. The head may compress slightly against the shell at downward angles, but body scale, paw baseline, shell geometry, and cyan strut pattern remain stable.

## Simplified convergence strategy

For the coherent look rows, use a body-locked construction. Treat the torso, four paws, tail base, complete shell silhouette, every violet triangular face, and every cyan strut as the same rigid model under a locked camera in all eight slots. Do not redraw the shell from a new perspective and do not progressively shrink, lower, yaw, or rotate the body.

Direction is expressed only inside the head zone: rotate the physical eyeball surfaces, reshape the eyelids, aim the long snout with a small hinge at its base, and allow only a very small local head pitch/yaw. The head must not pull the torso or shell with it. This deliberately smaller motion budget replaces broad pose changes after two row syntheses drifted in scale and shell topology.

### Fixed-head fallback for coherent row synthesis

The row generator must now keep even the outer head silhouette fixed and front-facing. Do not redraw the head from side or top views. Rotate the complete physical eyeball surfaces inside their sockets, reshape the eyelids, and shift the nose tip a small readable amount inside the same snout silhouette. Up/down additionally use eyelid compression and the visible placement of the nose on the fixed snout. The approved cardinal strip defines axis meaning only; it does not authorize changing the body, shell, camera, or head contour. This is the required convergence strategy after the generator repeatedly changed shell topology.
