extends RefCounted
class_name RigorStopcockWristMath

## A deliberate wrist rotation threshold. This is an input quantiser only; it
## does not model stopcock torque, friction or tactile resistance.
const STEP_RADIANS := 0.41887902047864


static func twist_exceeded(previous_roll: float, current_roll: float) -> bool:
    return absf(wrapf(current_roll - previous_roll, -PI, PI)) >= STEP_RADIANS
