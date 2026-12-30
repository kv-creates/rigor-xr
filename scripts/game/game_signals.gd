extends Node
## Stable event surface shared by gameplay, room interaction, audio and Sense Layer agents.
## Signals are intentionally logic-free: emitters own gameplay state; subscribers own presentation.

signal lab_entered(mission_id: StringName)
signal prediction_committed(mission_id: StringName, prediction: Dictionary)
signal experiment_run_started(run_id: int, mission_id: StringName, parameters: Dictionary)
signal experiment_run_completed(run_id: int, mission_id: StringName, result: Dictionary)
signal explanation_step_completed(step_id: StringName, answer_id: StringName, correct: bool, evidence: Dictionary)
signal transfer_case_completed(temperature_k: float, passed: bool, evidence: Dictionary)
signal misconception_hint_requested(misconception_id: StringName, context: Dictionary)
signal misconception_hint_provided(misconception_id: StringName, message: String)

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
