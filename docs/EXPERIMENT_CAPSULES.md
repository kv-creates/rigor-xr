# RIGOR experiment capsules

## Blind protocol capsule

A blind capsule is a small JSON handover containing only the experiment protocol. It intentionally excludes the first learner's prediction and computed result so the second learner cannot simply copy the answer.

Schema version 1:

    {
      "format": "rigor-blind-protocol",
      "schema_version": 1,
      "mission_id": "pendulum",
      "created_utc": "2026-12-27T00:00:00Z",
      "parameters": {
        "length_m": 0.5,
        "initial_angle_deg": 20.0,
        "gravity_m_s2": 9.81
      },
      "protocol_note": "This capsule contains the experiment protocol only. It intentionally excludes the original learner's prediction and outcome."
    }

The timestamp above is an illustrative schema example, not a real experiment record.

## Validation

Import rejects:
- Unknown format or schema version.
- Mission IDs outside the four supported missions.
- Missing/empty parameter dictionaries.
- Non-numeric or non-finite parameter values.

The mission science adapter then applies its own physical range validation. Capsule validation alone does not guarantee physically valid parameters.

## Privacy and integrity

- No learner name, email, account ID, device ID, or location is included.
- The capsule does not embed the original result or prediction.
- JSON is stored locally by default under the app's user data directory.
- A capsule is a protocol transfer format, not a cryptographic signature or proof of authorship.
- Never treat an imported capsule as trusted executable code.
