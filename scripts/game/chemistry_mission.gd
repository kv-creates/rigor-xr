extends RefCounted
## One physical chemistry mission: determine an unknown HCl concentration by titration.

const MissionDefinitionScript = preload("res://scripts/catalog/mission_definition.gd")


static func build() -> RigorMissionDefinition:
    var definition := MissionDefinitionScript.new() as RigorMissionDefinition
    definition.mission_id = &"mystery_bottle"
    definition.title = "The Mystery Bottle"
    definition.discipline = "CHEMISTRY"
    definition.description = "Use standard 0.100 mol/L NaOH to determine the concentration of an unknown HCl solution. Handle the apparatus, obtain two concordant titres, submit the result on the bench keypad, diagnose a hidden transfer fault, sort waste and clean the glassware."
    definition.learning_outcome = "Apply 1:1 acid-base stoichiometry, understand how pH depends on actual moles and total volume, perform volumetric technique, identify parallax and delivery faults, and explain why dilution does not change the equivalence titre."
    definition.evidence_note = "VOLUMETRIC ANALYSIS  /  STRONG ACID–STRONG BASE TITRATION"
    definition.source_label = "Simulated analytical-chemistry practical. HCl and NaOH are modelled as strong monoprotic acid/base solutions."
    definition.level = "HANDS-ON TITRATION MISSION"
    definition.parameters = []
    if not definition.is_valid():
        push_error("The Mystery Bottle mission definition is invalid.")
        return null
    return definition
