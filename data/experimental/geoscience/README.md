# USGS global earthquake catalogue snapshot

## Attribution and licence

- Dataset project: Live Atlas, “USGS Earthquake Catalogs In CSV”.
- Project repository: https://github.com/liveatlasearth/earthquake-catalogs
- Original authoritative event source: USGS ComCat / FDSN Event Web Service, https://earthquake.usgs.gov/fdsnws/event/1/
- Dataset author credits: Live Atlas and original contributors listed in the upstream README.
- Upstream licence: Creative Commons Attribution 4.0 International (CC BY 4.0); the upstream licence text is included here.
- Source snapshot: 29 October 2026.
- Selected source file: data/world_m6_plus_since_1900.csv (14,477 events, magnitude 6 or greater).

## Fields

The source table records origin time, latitude, longitude, depth, magnitude, magnitude type, place, ComCat identifier, contributing network, review status, and last-updated timestamp. Blank depth values remain blank and are not imputed.

## RIGOR use

The Earth Science / Seismology mission:
- Filters the original catalogue by minimum magnitude and selected year.
- Counts actual catalogue events by year.
- Maps real event latitude/longitude and encodes real magnitude as marker size.
- Reports missing depth separately instead of inventing values.
- Keeps the catalogue's 29 October 2026 snapshot date visible in the UI.

The app does not synthesize earthquake locations, magnitudes, depths, or event times. It does not interpret these descriptive catalogues as a seismic hazard forecast.

## Important limitations

The M6+ threshold improves long-term catalogue comparability, but historical detection, magnitude scales, network coverage, and event review practice have changed through time. Magnitude values from different scales are not perfectly interchangeable. The app preserves the published magnitude and magnitude-type fields and does not reclassify them.
