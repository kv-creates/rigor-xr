extends RefCounted
class_name RigorTitrationChemistry
## Stoichiometric helpers for a strong-acid/strong-base HCl titration.
## Every pH calculation uses the actual moles and the actual liquid volume.

const PHENOLPHTHALEIN_TRANSITION_PH := 8.2
const KW := 1.0e-14
const MOLE_EPSILON := 1.0e-12


static func calculate_ph(acid_moles: float, hydroxide_moles: float, total_volume_ml: float) -> float:
    if total_volume_ml <= 0.0:
        return 7.0
    var excess_moles := acid_moles - hydroxide_moles
    if absf(excess_moles) <= MOLE_EPSILON:
        return 7.0
    var concentration := absf(excess_moles) / (total_volume_ml / 1000.0)
    concentration = maxf(concentration, 1.0e-14)
    if excess_moles > 0.0:
        return clampf(-log(concentration) / log(10.0), 0.0, 14.0)
    var poh := -log(concentration) / log(10.0)
    return clampf(14.0 - poh, 0.0, 14.0)


static func effective_titrant_molarity(stock_molarity: float, stock_volume_ml: float, residual_water_ml: float) -> float:
    if stock_volume_ml <= 0.0 or stock_molarity <= 0.0:
        return 0.0
    var total_volume := stock_volume_ml + maxf(residual_water_ml, 0.0)
    return stock_molarity * stock_volume_ml / total_volume


static func actual_delivered_volume(indicated_volume_ml: float, bubble_volume_ml: float) -> float:
    return maxf(indicated_volume_ml - maxf(bubble_volume_ml, 0.0), 0.0)


static func meniscus_reading_error_ml(view_angle_deg: float) -> float:
    # Simplified vertical parallax: 0.015 mL per degree, bounded to plausible error.
    return clampf(view_angle_deg * 0.015, -0.25, 0.25)


static func equivalence_titre_ml(acid_moles: float, titrant_molarity: float) -> float:
    if titrant_molarity <= 0.0:
        return 0.0
    return acid_moles / titrant_molarity * 1000.0


static func calculate_unknown_concentration(titre_ml: float, base_molarity: float, sample_volume_ml: float) -> float:
    if sample_volume_ml <= 0.0:
        return 0.0
    return base_molarity * titre_ml / sample_volume_ml


static func relative_error_percent(measured: float, accepted: float) -> float:
    if is_zero_approx(accepted):
        return 0.0 if is_zero_approx(measured) else 100.0
    return absf(measured - accepted) / absf(accepted) * 100.0


static func titres_concordant(first_ml: float, second_ml: float, tolerance_ml: float = 0.10) -> bool:
    return absf(first_ml - second_ml) <= tolerance_ml


static func indicator_is_pink(ph: float) -> bool:
    return ph >= PHENOLPHTHALEIN_TRANSITION_PH
