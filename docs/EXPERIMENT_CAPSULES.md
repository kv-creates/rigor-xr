# RIGOR blind experiment capsules

## Purpose

A capsule transports a protocol so another learner can reproduce the setup without seeing the original prediction or result.

## Schema version 1

    {
      "format": "rigor-blind-protocol",
      "schema_version": 1,
      "mission_id": "openflume_piv",
      "created_utc": "2026-12-27T00:00:00Z",
      "parameters": { "gate_condition_code": 22 },
      "protocol_note": "Protocol only. The original prediction and outcome are intentionally excluded."
    }

The timestamp is an illustrative example, not an experiment record.

## Supported mission IDs

- pendulum
- beam
- reaction_landscape
- diffusion
- climate_co2
- earthquake_catalog
- openflume_piv

## Validation and privacy

- Rejects unknown format/version and unsupported mission IDs.
- Requires a non-empty numeric parameter dictionary and finite numeric values.
- ScienceAdapter re-validates mission-specific bounds after import.
- No executable code, learner ID, email, device identifier or location is stored.
- The original learner's prediction and result are intentionally excluded.
- Local storage only; no network upload.
- A JSON capsule is not cryptographically signed and is not proof of authorship.
