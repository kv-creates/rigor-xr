# RIGOR XR — Reaction Kinetics Art Bible

**Status:** visual direction and asset specification only; not an implementation sign-off  
**Scope:** the Reaction Kinetics chemistry laboratory only  
**Reference basis:** the three chemistry-lab screenshots attached to the rebuild brief. The repository does not currently contain a `reference/` directory, so this document records the supplied attachments as the complete reference set available for this pass.  
**Important:** the hex values below are authored target swatches estimated from the displayed references and brief. They are not claimed to be exact sampled source-image values.

---

## 1. Visual target

The room should read as a bright, used, believable teaching/research chemistry lab—not a dark sci-fi chamber and not a diagram assembled from primitive shapes.

The references share five strong visual ideas:

1. **Bright architectural envelope:** pale cool walls, a white gridded ceiling and large luminous ceiling panels. The room remains readable beyond the hero bench.
2. **Warm floor against cool walls:** terracotta/red-brown tile or light neutral laboratory tile gives the room a distinct grounded material.
3. **Industrial laboratory furniture:** substantial benches, steel frames, dark equipment shelves, blue instrument housings, drawers, cables and wall services.
4. **Chemistry as the hero:** transparent round-bottom and Erlenmeyer glassware, visible coloured solutions, tubing, stands, digital controls and a recognisable reaction apparatus.
5. **A restrained first-person interface:** small white telemetry in the top-left, a fine central reticle, a short name label on the aimed object and brief control hints near the lower edge. The laboratory—not a HUD panel—owns the screen.

The supplied images are visual references only. Do not extract, trace or reuse their game assets, UI artwork, models or textures. Create original RIGOR XR assets that follow the broad visual language.

## 2. Palette

| Token | Target hex | Use |
|---|---:|---|
| `WALL_ICE` | `#DCEAF1` | Main wall paint |
| `WALL_HIGHLIGHT` | `#F3F7F8` | Ceiling, trim and bright wall planes |
| `WALL_COOL_SHADOW` | `#AABEC9` | Recesses and cool shaded wall planes |
| `TILE_TERRACOTTA` | `#A94F3D` | Warm red/terracotta floor tile |
| `TILE_GROUT` | `#553D38` | Tile joints and edge dirt |
| `BENCH_PORCELAIN` | `#D5DADD` | Ceramic/laminate bench worktop |
| `STEEL_BRUSHED` | `#89949B` | Stainless structures, rails and hardware |
| `EQUIPMENT_GRAPHITE` | `#343D48` | Instrument sides, shelf frames and housings |
| `INSTRUMENT_NAVY` | `#173D83` | Hero instrument shells and control bases |
| `INSTRUMENT_BLUE` | `#347AC5` | Secondary equipment accents |
| `LIQUID_VIOLET` | `#A77AE8` | Main reaction liquid accent |
| `LIQUID_MAGENTA` | `#E56EB9` | Secondary liquid / reaction cue |
| `LIQUID_MINT` | `#82CDAA` | Alternate solution cue |
| `SIGNAL_CYAN` | `#55C5D5` | Instrument indicators and small status lights |
| `WARNING_YELLOW` | `#F3C928` | Safety labels and hazard markings |
| `TEXT_PRIMARY` | `#FFFFFF` | Small high-contrast HUD copy |
| `TEXT_DARK` | `#202A32` | Screens, labels and printed information |

**Colour discipline:** 65–75% of the visible room should remain in pale architectural neutrals, stainless steel and charcoal equipment. Saturated blue, violet, magenta, mint and yellow are reserved for equipment identity, liquid, status and safety. Do not tint the entire room blue or purple.

## 3. Room envelope and spatial scale

Target dimensions are approximately **5 m wide × 6 m deep × 3 m high**.

- Player eye height: **1.65 m**.
- Main bench worktop: **0.90 m** high.
- Secondary bench or sink counter: **0.88–0.92 m** high.
- Common flasks and beakers: **0.15–0.30 m** high, with smaller glassware proportioned accordingly.
- Keep the central circulation path clear enough for first-person movement and object carrying.
- Use a gridded ceiling with two or three large bright luminous panels.
- Place service ducts, cable trays, sockets, switches and ventilation intentionally; no wall equipment should float or intersect.
- The hero chemistry bench must be visible immediately from the entry camera. Secondary storage and a sink/work area should give the opposite side of the room a useful visual silhouette.

### Composition zones

1. **Hero reaction bench:** the strongest focal point; contains the reaction vessel, hotplate/magnetic stirrer, temperature probe, condenser/tubing, controls and grouped glassware.
2. **Back-wall storage:** shelves, labelled reagent bottles, cabinets, periodic table / chemistry poster and safety signage.
3. **Secondary work zone:** sink, wash bottles, glassware rack, notebook and small equipment.
4. **Overhead services:** extractor/hood geometry, ducts, cable routing and ceiling lights.
5. **Clear circulation:** leave enough open floor to move and pick up props; density should come from deliberate clusters, not clutter across the walking path.

## 4. Lighting and rendering

### Desktop — Forward+

- Use a bright high-key exposure; preserve wall and bench detail without clipping the ceiling panels.
- Build broad overhead illumination from two or three large luminous ceiling fixtures, supported by soft fill and controlled contact shadows.
- Bake static room illumination with **LightmapGI** after the layout and static materials are locked.
- Add at least one **ReflectionProbe** covering the glassware/bench zone; add a second only if the room layout demonstrably needs it.
- Use soft shadowing from a small number of deliberate dynamic lights. Avoid many overlapping high-cost shadow casters.
- Use filmic/AgX-style tonemapping, restrained SSAO and subtle glow only on emissive instrument indicators and reaction effects.
- Configure **4× MSAA** for the desktop profile.
- Round glass must remain optically smooth. Mesh density and shading must not produce visible low-poly facets in the vessel silhouette.
- Bevel visible hard edges. Use weighted normals or equivalent shading treatment on manufactured parts.

### Android / OpenXR fallback

Keep the same material identity and readable silhouettes, but use a documented lower-cost profile:
- baked/static lighting preferred; fewer dynamic shadow casters;
- lower-resolution and fewer reflection updates, or environment-based reflection fallback;
- simpler glass using Fresnel/rim highlights and opacity rather than expensive screen-space refraction;
- lower particle count and shorter particle lifetime;
- reduced SSAO or disabled SSAO if required by the target device;
- no assumption that desktop MSAA, glow or screen-space effects have equal cost or visual output on the headset.

The Android result is expected to differ. Record the exact fallback choices in the implementation notes after profiling on a real target headset.

## 5. Material language

| Material | Required finish and detail |
|---|---|
| Painted wall | Clean eggshell paint, subtle roughness, restrained panel seams |
| Floor tile | Repeated terracotta or laboratory tile, visible grout, mild wear; avoid a flat single-colour plane |
| Bench top | Pale ceramic/laminate, slight edge bevel, believable thickness |
| Stainless steel | Brushed directionality, soft highlights, rounded tube bends |
| Equipment housing | Powder-coated navy/blue, panel seams, rubber feet, vents, screws and small labels |
| Cabinetry | Painted metal, drawers/handles, hinges and inset kick plates |
| Glass | Smooth transparent shell, Fresnel rim, thickness cue and controlled reflections |
| Liquids | Coloured fill with a distinct meniscus and subtle surface movement; no fake opaque solid sphere |
| Rubber / tubing | Satin finish, physically plausible bend radii and connector ends |
| Paper / labels | Matte paper, legible large headings; no unreadable pseudo-text used as a focal detail |

No default sphere/cylinder/box geometry may stand in for missing hero assets. Purpose-built geometry is acceptable only when authored as a proper model with silhouette, bevels, shading, UV/material treatment and documented scale—not as a quick in-script placeholder.

## 6. Glass, liquid, outline and particles

### Glass shader

- Fresnel-weighted rim response with smooth normal transitions.
- Thickness/readability cue so the vessel is visible against both bright and dark backgrounds.
- Reflection and subtle refraction on desktop where stable.
- Android fallback uses a lighter Fresnel/opacity approximation.
- Avoid full-screen transparency sorting problems by keeping glass surfaces and contents separated into clearly authored meshes/materials.

### Liquid shader

- Distinct fill volume with a visible meniscus.
- Surface height follows the actual fill level.
- Gentle surface tilt/slosh driven by container motion; this is a visual effect, not a fluid solver.
- Small bubbles and reaction particles are separate effects.
- Use violet, magenta and mint only as distinguishable solution identities; do not imply scientifically measured colour where the source model does not provide it.

### Aimed-object feedback

- A thin, soft **white** outline or rim only on the current valid interaction target.
- Small floating name label near the target, not a large pop-up.
- The reticle remains a fine circular crosshair and should not dominate the apparatus.
- Do not outline every object or use constant neon edge glow.

### Particles

- Desktop GPU particles for vapour, bubbles and short reaction bursts.
- Effects should be local to the reaction vessel and respond to model state without implying an unimplemented chemical mechanism.
- Android uses lower counts, shorter lifetime and simpler billboard effects.

## 7. HUD and in-world information

The gameplay HUD must not contain a large persistent experiment panel.

| Position | Content |
|---|---|
| Top-left | Target distance, elapsed timer, task count, ingredient count; small white type with compact icons |
| Centre | Thin circular crosshair |
| Near aimed object | Floating name tag / interaction state |
| Bottom-left | Two or three short contextual hints, e.g. drop, throw, rotate |
| Bottom-right | Held-item name and small chemistry icon |
| In-world screen | Experiment instructions, scientific context, current condition and model result |

The HUD uses restrained white typography with a subtle dark shadow or very small translucent backing only where the scene makes text unreadable. No giant opaque panel should cover the central view. All instructional/scientific prose belongs on an in-world display, bench-mounted screen or clearly placed wall board.

## 8. Prop density and model inventory target

The finished room must have **at least 60 placed prop instances made from at least 25 distinct authored/imported models**. The inventory below is the planned minimum placement target, not a claim that assets have already been acquired or built.

| Planned model | Minimum instances | Source / production direction |
|---|---:|---|
| Modular laboratory bench | 2 | Custom Blender model |
| Wall shelving bay | 2 | Custom Blender model |
| Base cabinet module | 4 | Custom Blender model |
| Upper wall cabinet | 2 | Custom Blender model |
| Ventilated extraction hood | 1 | Custom Blender model |
| Ceiling light panel | 3 | Custom Blender model |
| Vent duct / grille | 3 | Custom Blender model |
| Laboratory chair | 2 | CC0 candidate, licence to verify |
| Laboratory stool | 1 | CC0 candidate, licence to verify |
| Digital hotplate / magnetic stirrer | 2 | Custom Blender model |
| Analytical balance | 1 | Custom Blender model |
| Reaction vessel / jacketed flask assembly | 1 | Custom Blender model |
| Erlenmeyer flask | 4 | Custom lathed glass profile |
| Round-bottom flask | 3 | Custom lathed glass profile |
| Volumetric flask | 2 | Custom lathed glass profile |
| 100 ml beaker | 4 | Custom lathed glass profile |
| 250 ml beaker | 4 | Custom lathed glass profile |
| Graduated cylinder | 3 | Custom lathed glass profile |
| Test tube | 8 | Custom lathed glass profile |
| Test-tube rack | 2 | Custom Blender model |
| Small reagent bottle | 6 | Custom lathed glass profile |
| Amber reagent bottle | 4 | Custom lathed glass profile |
| Wash bottle | 2 | Custom Blender/glass model |
| Pipette / dropper | 4 | Custom Blender model |
| Burette and clamp stand | 1 | Custom Blender model |
| Condenser assembly | 1 | Custom Blender model |
| Retort stand / clamp | 3 | Custom Blender model |
| Temperature probe / thermometer | 2 | Custom Blender model |
| Pressure / temperature gauge | 2 | Custom Blender model |
| Flexible laboratory tubing | 6 segments | Custom curve-based Blender model |
| Keypad / instrument controller | 1 | Custom Blender model |
| Periodic-table wall panel | 1 | Original graphic and mesh |
| Reaction pathway / safety poster | 2 | Original graphic and mesh |
| Chalkboard / writable panel | 1 | Custom Blender model |
| Notebook / clipboard | 3 | CC0 candidate or original model |
| Safety sign | 3 | Original graphic and mesh |
| Eyewash station | 1 | Custom Blender model |
| Fire extinguisher | 1 | CC0 candidate, licence to verify |
| Wall socket / service panel | 4 | Custom Blender model |
| Sink / faucet assembly | 1 | Custom Blender model |
| Wall clock | 1 | CC0 candidate, licence to verify |

Placement must be clustered into believable work areas: glassware groups on trays, bottles on shelves, clamps aligned to stands, tubing connected to ports, notebooks on clear bench sections and safety objects mounted at reachable heights. The target count does not justify random clutter. Every instance needs a plausible support surface, mounting point or connection.

## 9. Asset format, source and licence rules

- Runtime models: **glTF 2.0 / `.glb` with PBR materials**.
- Custom source files and repeatable generation scripts: `tools/blender/`.
- Static room composition: a dedicated Reaction Kinetics `.tscn` scene with small component scripts rather than a single giant procedural room function.
- Generic asset candidates: Poly Haven, ambientCG, Kenney and Quaternius. Confirm the individual asset's licence and attribution conditions before inclusion; do not assume the whole library has one licence.
- Textures: use documented CC0 sources or original materials. Record the actual file/source, licence, author and local path in `THIRD_PARTY_NOTICES.md`.
- Custom lab models: generated by committed Blender Python scripts; retain the source script and export settings.
- Never check in an asset until its provenance is clear. No ripped/reference-game assets, no unlicensed marketplace assets, and no unverified downloads.

## 10. Three fixed comparison cameras

Use the same camera definitions for every shell/bench comparison capture. All heights are measured from the floor; each camera should use the same lens/FOV between iterations.

1. **CAM A — Entry wide:** at eye height (~1.65 m), near the room entrance, looking diagonally toward the hero bench and back wall. Must show room scale, floor, ceiling panels, bench silhouette and storage.
2. **CAM B — Hero bench:** at approximately 1.50–1.60 m, close to the reaction bench, framed on the instrument, glassware, tubing and in-world display. Must show material quality and readable scale.
3. **CAM C — Opposite corner:** at eye height (~1.65 m), from the opposite corner looking back across the secondary work zone toward the hero bench. Must expose prop density, cabinets, service details and circulation.

Captures must be made from the running Godot build. Never substitute concept art, rendered Blender previews or edited mock-ups for an in-game screenshot. Place the three RIGOR XR captures beside the corresponding supplied reference images and document visible differences honestly.

## 11. Acceptance gates by stage

| Stage | Gate before proceeding |
|---|---|
| **1 — Room shell** | Correct room scale, bright clean materials, tiled floor, ceiling grid, ceiling fixtures and readable lighting from CAM A/B/C. |
| **2 — Hero bench** | Imported reaction apparatus and glassware; smooth glass and liquid materials; no in-script primitive substitutes. |
| **3 — Full dressing** | At least 60 placed instances from 25+ distinct models; plausible support/contact; no floating/intersecting props. |
| **4 — Physics, hands and sound** | Jolt configured; stable dropped/thrown/stacked props; rigged hand animations; CC0 audio; material-aware impacts and glass break/spill cleanup. |
| **5 — HUD, experiment and XR fallback** | Minimal HUD; in-world scientific display; original Arrhenius result unchanged; desktop and documented Android fallback behaviour. |

Do not mark a gate complete until its running-build screenshots and relevant test output have been inspected. Do not proceed to the next stage without the requested review/approval.

## 12. Known comparison gaps to track

The references are more densely dressed and have stronger real-world prop silhouettes than the current RIGOR XR scene. The main differences to eliminate first are:

1. **Asset authenticity and silhouette:** replace diagram-like procedural apparatus with authored/imported bench, vessel, controller, shelf and glassware models.
2. **Environmental richness:** replace empty dark room planes with the bright envelope, tiled floor, ceiling grid, ducts, storage and clustered props.
3. **Material/light response:** introduce smooth glass, believable PBR surfaces, soft shadows, local reflections, restrained reaction particles and a readable high-key exposure.

The actual severity of these gaps must be reassessed against CAM A/B/C after the first playable shell is available. This document does not claim that any stage has been implemented or tested.
