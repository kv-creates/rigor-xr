extends RefCounted
class_name RigorScenarioLibrary


static func get_scenarios(mission_id: StringName) -> Array[Dictionary]:
    if mission_id != &"reaction_landscape":
        return []
    return [
        {
            "title": "Cool chamber",
            "description": "Use the lower boundary of the source fit, then compare the rate with the reference condition.",
            "parameters": {"temperature_k": 1250.0}
        },
        {
            "title": "Reference condition",
            "description": "Return to the documented mid-range condition at 1450 K.",
            "parameters": {"temperature_k": 1450.0}
        },
        {
            "title": "Hot chamber",
            "description": "Use the upper boundary of the source fit. Do not extrapolate this model beyond 1650 K.",
            "parameters": {"temperature_k": 1650.0}
        }
    ]
