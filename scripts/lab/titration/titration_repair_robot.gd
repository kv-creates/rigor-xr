extends RefCounted
class_name RigorTitrationRepairRobot
## Deterministic, offline diagnosis from the learner's recorded actions and current apparatus state.

static func diagnose(state: Dictionary) -> Dictionary:
    var actions: Array = state.get("action_log", [])
    var seen: Dictionary = {}
    for entry in actions:
        if entry is Dictionary:
            seen[str(entry.get("action", ""))] = true
            seen[str(entry.get("case", "")) + ":" + str(entry.get("action", ""))] = true

    var mistakes: Array = state.get("mistakes", [])
    var transfer_fault := str(state.get("hidden_transfer_fault", ""))
    if transfer_fault == "air_bubble" and not seen.has("Transfer Bottle:flush_bubble"):
        return _result("air_bubble", "AIR BUBBLE IN THE BURETTE TIP", "Your transfer run still has an air pocket in the tip. The burette scale counts liquid displaced into the tip before it reaches the flask; flush it, then repeat the titre.", "Check for a continuous liquid column before taking the initial meniscus.")
    if not bool(state.get("burette_rinsed", false)) and bool(state.get("burette_filled", false)):
        return _result("burette_water", "BURETTE NOT RINSED WITH TITRANT", "Water remained in the burette and diluted the 0.100 mol/L NaOH. Your delivered solution is weaker than the label concentration.", "Rinse the burette with a small portion of NaOH, drain it through the tip, then refill.")
    if bool(state.get("funnel_inserted", false)) and bool(state.get("burette_filled", false)):
        return _result("funnel_left", "FUNNEL LEFT IN THE BURETTE", "The funnel was still in place when titration began. Liquid clinging to it can drain into the burette after the initial reading and invalidate the measured delivery.", "Remove the funnel before recording the initial meniscus.")
    if float(state.get("bubble_remaining_ml", 0.0)) > 0.0:
        return _result("air_bubble", "AIR BUBBLE IN THE BURETTE TIP", "The burette reading includes liquid that only filled the tip instead of reaching the flask. That makes the recorded titre too large.", "Flush the tip until the air bubble is gone before taking the initial meniscus.")
    if bool(state.get("flask_dirty", false)):
        return _result("dirty_flask", "FLASK CONTAMINATION", "The flask was not rinsed clean. A basic residue contributes hydroxide before any NaOH is delivered, shifting the endpoint.", "Rinse the flask with distilled water; the added water dilutes the contents but does not remove the acid moles.")
    if absf(float(state.get("last_reading_error_ml", 0.0))) > 0.05:
        return _result("parallax", "MENISCUS PARALLAX", "The meniscus was read from above or below eye level. The reading error is derived from your actual viewing angle.", "Move until your eye is level with the meniscus and read the bottom of the curve.")
    if float(state.get("last_overshoot_ml", 0.0)) > 0.10:
        return _result("overshoot", "ENDPOINT OVERSHOT", "The flask passed the first persistent pale-pink endpoint. The last additions were too large or the stopcock stayed open too long.", "Swirl continuously and switch to dropwise delivery as the indicator approaches pink.")
    if float(state.get("sample_volume_ml", 25.0)) < 24.9:
        return _result("pipette_volume", "PIPETTE DELIVERY ERROR", "The sample volume was not delivered with the volumetric pipette and filler. The calculation assumes the measured 25.0 mL aliquot.", "Use the pipette filler and let the calibrated 25.0 mL pipette drain correctly.")
    if not seen.has("swirl_flask"):
        return _result("mixing", "INSUFFICIENT MIXING", "Your action history contains no flask swirling during titration. Local colour can appear before the whole solution is mixed.", "Swirl the flask after each addition, especially near the endpoint.")
    if mistakes.size() > 0:
        var first: Dictionary = mistakes[0] if mistakes[0] is Dictionary else {}
        return _result(str(first.get("code", "technique")), str(first.get("title", "TECHNIQUE CHECK")), str(first.get("message", "Review the recorded technique steps.")), str(first.get("correction", "Repeat the procedure carefully.")))
    return _result("clear", "NO ACTIVE TECHNIQUE FAULT FOUND", "The action record shows no outstanding procedural fault. Compare your concordant titres and final concentration before submitting.", "Keep the burette vertical, read at eye level and add titrant dropwise near the endpoint.")


static func _result(code: String, title: String, message: String, correction: String) -> Dictionary:
    return {"code": code, "title": title, "message": message, "correction": correction}
