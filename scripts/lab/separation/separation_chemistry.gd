extends RefCounted
class_name RigorLiquidSeparationChemistry
## Reference-density helpers for the immiscible water/vegetable-oil station.
## Density values are teaching assumptions near room temperature, not a product assay.

const WATER_DENSITY_G_ML := 0.998
const VEGETABLE_OIL_DENSITY_G_ML := 0.910
const DENSITY_TOLERANCE_G_ML := 0.0005


static func is_immiscible_pair(phase_a: String, phase_b: String) -> bool:
    return phase_a != phase_b and phase_a in ["water", "vegetable_oil"] and phase_b in ["water", "vegetable_oil"]


static func upper_phase_name(phase_a: String, density_a: float, phase_b: String, density_b: float) -> String:
    return phase_a if density_a < density_b else phase_b


static func lower_phase_name(phase_a: String, density_a: float, phase_b: String, density_b: float) -> String:
    return phase_a if density_a > density_b else phase_b


static func expected_upper_phase() -> String:
    return upper_phase_name("vegetable_oil", VEGETABLE_OIL_DENSITY_G_ML, "water", WATER_DENSITY_G_ML)


static func expected_lower_phase() -> String:
    return lower_phase_name("vegetable_oil", VEGETABLE_OIL_DENSITY_G_ML, "water", WATER_DENSITY_G_ML)


static func mass_g(volume_ml: float, density_g_ml: float) -> float:
    return maxf(0.0, volume_ml) * maxf(0.0, density_g_ml)


static func drained_volume_ml(current_ml: float, flow_ml_s: float, delta_s: float) -> float:
    return minf(maxf(0.0, current_ml), maxf(0.0, flow_ml_s) * maxf(0.0, delta_s))


static func is_density_order_correct(predicted_upper: String) -> bool:
    return predicted_upper == expected_upper_phase()
