extends Node
## Shared, typed event surface for gameplay, technique assessment and sensory presentation.

signal lab_entered(wing_id: StringName)
signal titration_step_completed(step_id: StringName, evidence: Dictionary)
signal titration_measurement_recorded(trial_index: int, titre_ml: float, reading_error_ml: float)
signal titration_diagnosis_provided(mistake_id: StringName, message: String)
signal titration_transfer_completed(passed: bool, evidence: Dictionary)

signal sense_cue_requested(cue_id: StringName, payload: Dictionary)
signal sense_cue_completed(cue_id: StringName, payload: Dictionary)
signal audio_cue_requested(cue_id: StringName, payload: Dictionary)
signal haptic_cue_requested(hand: StringName, amplitude: float, duration_s: float, frequency_hz: float)
signal visual_cue_requested(cue_id: StringName, payload: Dictionary)
signal caption_requested(caption_id: StringName, text: String, priority: StringName)
signal technique_observed(technique_id: StringName, quality: StringName, evidence: Dictionary)

signal mastery_completed(score: float, evidence: Dictionary)
signal power_restored(evidence: Dictionary)
signal lab_exit_requested
