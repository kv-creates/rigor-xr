extends RefCounted
## Single mission definition for the chemistry-only launch experience.

const MissionDefinitionScript = preload("res://scripts/catalog/mission_definition.gd")

static func build() -> RigorMissionDefinition:
    var definition := MissionDefinitionScript.new() as RigorMissionDefinition
    definition.mission_id = &"reaction_landscape"
    definition.title = "Chemistry Wing"
    definition.discipline = "CHEMISTRY"
    definition.description = "Inspect the sealed acetaldehyde shock tube. Predict what a higher temperature will do to its fitted rate constant, commit your answer on the physical RISE / FALL / SAME pad, then run the NIST-bounded Arrhenius model. Explain the evidence and solve the unseen 1700 K transfer case to restore the dark lab. The separate beaker is for sample-handling practice; it is not the source reaction vessel."
    definition.learning_outcome = "Use the Arrhenius relationship to explain why the fitted rate constant rises with temperature, distinguish evidence from extrapolation, and select a safe wafting technique instead of sniffing a sample."
    definition.evidence_note = "REACTION KINETICS CHALLENGE"
    definition.source_label = "NIST Chemical Kinetics Database, acetaldehyde decomposition / Bentz and Striebel (2008); educational fit, not a live chemical experiment."
    definition.level = "5–7 MIN FIELD INVESTIGATION"
    definition.parameters = [
        {
            "id": "temperature_k",
            "label": "Reaction temperature",
            "unit": "K",
            "min": 1250.0,
            "max": 1650.0,
            "step": 50.0,
            "default": 1450.0
        }
    ]
    if not definition.is_valid():
        push_error("The Chemistry Wing mission definition is invalid.")
        return null
    return definition
