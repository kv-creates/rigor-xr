extends RefCounted
class_name RigorEvidenceApparatus

const NOAA_MLO_PATH := "res://data/experimental/environment/noaa_mlo_monthly_co2.csv"
const EARTHQUAKE_PATH := "res://data/experimental/geoscience/usgs_world_m6_plus_since_1900.csv"
const OPENFLUME_PATH := "res://data/experimental/hydraulics/openflume_piv_speed_profiles.csv"


static func build_climate(lab: Node3D) -> void:
    var visualisation := Node3D.new()
    visualisation.name = "NOAACo2Visualisation"
    lab.add_child(visualisation)
    add_segment(visualisation, Vector3(-1.28, 1.0, -0.15), Vector3(1.28, 1.0, -0.15), 0.018, Color("#8295AC"))
    add_segment(visualisation, Vector3(-1.28, 1.0, -0.15), Vector3(-1.28, 2.3, -0.15), 0.018, Color("#8295AC"))
    var sums: Dictionary = {}
    var counts: Dictionary = {}
    var file := FileAccess.open(NOAA_MLO_PATH, FileAccess.READ)
    if file != null:
        file.get_csv_line()
        while not file.eof_reached():
            var columns := file.get_csv_line()
            if columns.size() < 3:
                continue
            if not columns[0].is_valid_int() and columns[0].length() < 7:
                continue
            var year_text := columns[0].substr(0, 4)
            if not year_text.is_valid_int() or not columns[2].is_valid_float():
                continue
            var year := int(year_text)
            var value := float(columns[2])
            if value <= 0.0:
                continue
            sums[year] = float(sums.get(year, 0.0)) + value
            counts[year] = int(counts.get(year, 0)) + 1
        file.close()
    var years: Array = sums.keys()
    years.sort()
    if years.is_empty():
        return
    var first_year := int(years.front())
    var last_year := int(years.back())
    for year_variant in years:
        var year := int(year_variant)
        var average := float(sums[year]) / float(counts[year])
        var progress := float(year - first_year) / maxf(1.0, float(last_year - first_year))
        var height := 0.12 + clampf((average - 300.0) / 140.0, 0.0, 1.0) * 1.08
        var bar := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.021, height, 0.055)
        bar.mesh = mesh
        bar.material_override = material(Color("#4A9EC8").lerp(Color("#E4A76C"), progress), 0.42, 0.12)
        bar.position = Vector3(-1.25 + progress * 2.5, 1.02 + height * 0.5, -0.15)
        visualisation.add_child(bar)
        if year % 10 == 0:
            var year_label := Label3D.new()
            year_label.text = str(year)
            year_label.font_size = 12
            year_label.pixel_size = 0.004
            year_label.modulate = Color("#A9BDCF")
            year_label.position = Vector3(-1.25 + progress * 2.5, 0.9, -0.08)
            visualisation.add_child(year_label)
    add_label(visualisation, "NOAA ATMOSPHERIC CO₂  /  MAUNA LOA MONTHLY MEASUREMENTS", Vector3(0.0, 2.5, -0.18), Color("#90D2EB"), 18)
    add_label(visualisation, "REAL OBSERVATIONS  /  NOT A CLIMATE FORECAST", Vector3(0.0, 2.27, -0.18), Color("#AFC0D0"), 12)


static func build_earthquake(lab: Node3D) -> MeshInstance3D:
    var globe := MeshInstance3D.new()
    globe.name = "EarthquakeGlobe"
    var sphere := SphereMesh.new()
    sphere.radius = 0.76
    sphere.height = 1.52
    globe.mesh = sphere
    globe.material_override = material(Color("#143C5B"), 0.72, 0.08)
    globe.position = Vector3(0.0, 1.46, -0.08)
    lab.add_child(globe)
    for latitude in [-60.0, -30.0, 0.0, 30.0, 60.0]:
        var ring := MeshInstance3D.new()
        var ring_mesh := TorusMesh.new()
        ring_mesh.inner_radius = 0.002
        ring_mesh.outer_radius = 0.004
        ring.mesh = ring_mesh
        var latitude_scale := cos(deg_to_rad(latitude))
        ring.scale = Vector3(latitude_scale, latitude_scale, 1.0)
        ring.rotation_degrees.x = 90.0
        ring.position = Vector3(0.0, sin(deg_to_rad(latitude)) * 0.76, 0.0)
        ring.material_override = material(Color("#4C7897"), 0.9, 0.02)
        globe.add_child(ring)
    add_label(lab, "GLOBAL M6+ EARTHQUAKE CATALOGUE  /  1900—2026", Vector3(0.0, 2.5, -0.18), Color("#F1C47C"), 17)
    add_label(lab, "USGS COMCAT-DERIVED OBSERVATIONS  /  NOT A FORECAST", Vector3(0.0, 2.27, -0.18), Color("#AFC0D0"), 11)
    var events := load_earthquake_events(1900, 6.0)
    update_earthquake_markers(globe, events)
    return globe


static func update_earthquake_markers(globe: MeshInstance3D, events: Array) -> void:
    var existing := globe.get_node_or_null("CatalogueMarkers")
    if is_instance_valid(existing):
        existing.queue_free()
    if events.is_empty():
        return
    var marker_mesh := SphereMesh.new()
    marker_mesh.radius = 0.012
    marker_mesh.height = 0.024
    var marker_material := StandardMaterial3D.new()
    marker_material.vertex_color_use_as_albedo = true
    marker_material.roughness = 0.4
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.use_colors = true
    multi.mesh = marker_mesh
    multi.instance_count = events.size()
    for index in range(events.size()):
        var event: Dictionary = events[index]
        var latitude := deg_to_rad(float(event.get("latitude", 0.0)))
        var longitude := deg_to_rad(float(event.get("longitude", 0.0)))
        var magnitude := float(event.get("magnitude", 6.0))
        var position := Vector3(
            0.775 * cos(latitude) * cos(longitude),
            0.775 * sin(latitude),
            0.775 * cos(latitude) * sin(longitude)
        )
        var intensity := clampf((magnitude - 6.0) / 3.0, 0.0, 1.0)
        var marker_scale := 0.65 + intensity * 0.85
        multi.set_instance_transform(index, Transform3D(Basis().scaled(Vector3.ONE * marker_scale), position))
        multi.set_instance_color(index, Color("#EFA86A").lerp(Color("#FF655C"), intensity))
    var instance := MultiMeshInstance3D.new()
    instance.name = "CatalogueMarkers"
    instance.multimesh = multi
    instance.material_override = marker_material
    globe.add_child(instance)


static func load_earthquake_events(start_year: int, minimum_magnitude: float) -> Array[Dictionary]:
    var events: Array[Dictionary] = []
    var file := FileAccess.open(EARTHQUAKE_PATH, FileAccess.READ)
    if file == null:
        return events
    file.get_csv_line()
    var source_index := 0
    while not file.eof_reached():
        var columns := file.get_csv_line()
        source_index += 1
        if columns.size() < 11 or columns[0].length() < 4:
            continue
        var year_text := columns[0].substr(0, 4)
        if not year_text.is_valid_int():
            continue
        if not columns[1].is_valid_float() or not columns[2].is_valid_float() or not columns[4].is_valid_float():
            continue
        if int(year_text) < start_year or float(columns[4]) < minimum_magnitude:
            continue
        if source_index % 7 != 0 and events.size() >= 120:
            continue
        events.append({
            "latitude": float(columns[1]),
            "longitude": float(columns[2]),
            "magnitude": float(columns[4])
        })
    file.close()
    return events


static func build_hydraulics(lab: Node3D, condition_code: int = 22) -> void:
    add_box(lab, Vector3(2.7, 0.08, 0.5), Vector3(0.0, 1.05, -0.1), Color("#35789B"))
    add_box(lab, Vector3(2.7, 0.55, 0.05), Vector3(0.0, 1.34, -0.35), Color("#6E8FA5"))
    add_box(lab, Vector3(2.7, 0.55, 0.05), Vector3(0.0, 1.34, 0.15), Color("#6E8FA5"))
    add_box(lab, Vector3(0.5, 0.55, 0.5), Vector3(-1.45, 1.34, -0.1), Color("#4D829B"))
    add_box(lab, Vector3(0.5, 0.55, 0.5), Vector3(1.45, 1.34, -0.1), Color("#4D829B"))
    add_box(lab, Vector3(0.025, 0.55, 0.5), Vector3(-0.95, 1.34, -0.1), Color("#D3A36C"))
    add_label(lab, "OPENFLUME  /  PARTICLE IMAGE VELOCIMETRY", Vector3(0.0, 2.42, -0.12), Color("#72C9E8"), 19)
    add_label(lab, "REAL MEASURED VELOCITY  /  SOURCE SAMPLE ORDER, NOT PHYSICAL COORDINATE", Vector3(0.0, 2.19, -0.12), Color("#AFC0D0"), 10)
    draw_openflume_profile(lab, condition_code)


static func draw_openflume_profile(lab: Node3D, condition_code: int) -> void:
    var old := lab.get_node_or_null("MeasuredPIVProfile")
    if is_instance_valid(old):
        old.queue_free()
    var group := Node3D.new()
    group.name = "MeasuredPIVProfile"
    lab.add_child(group)
    var points: Array[Dictionary] = []
    var file := FileAccess.open(OPENFLUME_PATH, FileAccess.READ)
    if file == null:
        return
    file.get_csv_line()
    while not file.eof_reached():
        var columns := file.get_csv_line()
        if columns.size() < 4 or not columns[0].is_valid_int():
            continue
        if int(columns[0]) != condition_code or not columns[1].is_valid_int() or not columns[2].is_valid_float():
            continue
        points.append({"index": int(columns[1]), "velocity": float(columns[2])})
    file.close()
    var previous := Vector3(-1.0, 1.52, -0.47)
    for point: Dictionary in points:
        var progress := float(point["index"]) / 57.0
        var normalised := clampf(float(point["velocity"]) / 60.0, 0.0, 1.0)
        var current := Vector3(-1.0 + progress * 2.0, 1.5 + normalised * 0.55, -0.47)
        add_sphere(group, 0.018, current, Color("#60C7E5"))
        if int(point["index"]) > 0:
            add_segment(group, previous, current, 0.012, Color("#60C7E5"))
        previous = current


static func add_label(parent: Node3D, value: String, position: Vector3, color: Color, font_size: int) -> void:
    var label := Label3D.new()
    label.text = value
    label.font_size = font_size
    label.pixel_size = 0.004
    label.modulate = color
    label.position = position
    parent.add_child(label)


static func add_box(parent: Node3D, mesh_size: Vector3, position: Vector3, color: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = mesh_size
    instance.mesh = mesh
    instance.material_override = material(color, 0.68)
    instance.position = position
    parent.add_child(instance)


static func add_sphere(parent: Node3D, radius: float, position: Vector3, color: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    instance.mesh = mesh
    instance.material_override = material(color, 0.3, 0.1)
    instance.position = position
    parent.add_child(instance)


static func add_segment(parent: Node3D, start: Vector3, finish: Vector3, thickness: float, color: Color) -> void:
    var direction := finish - start
    if direction.length_squared() <= 0.000001:
        return
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(thickness, thickness, direction.length())
    instance.mesh = mesh
    instance.material_override = material(color, 0.5, 0.08)
    instance.position = (start + finish) * 0.5
    parent.add_child(instance)
    instance.look_at(finish, Vector3.FORWARD)


static func material(color: Color, roughness: float = 0.65, emission_energy: float = 0.0) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    if emission_energy > 0.0:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = emission_energy
    return mat


static func build_exoplanet_atlas(lab: Node3D, planets: Array) -> Node3D:
    var previous := lab.get_node_or_null("ExoplanetPopulationAtlas")
    if is_instance_valid(previous):
        previous.queue_free()
    var root := Node3D.new()
    root.name = "ExoplanetPopulationAtlas"
    lab.add_child(root)

    var star := MeshInstance3D.new()
    star.name = "SymbolicHostStar"
    var star_mesh := SphereMesh.new()
    star_mesh.radius = 0.19
    star_mesh.height = 0.38
    star.mesh = star_mesh
    star.material_override = material(Color("#F5C879"), 0.22, 0.9)
    star.position = Vector3(0.0, 1.62, -0.22)
    root.add_child(star)

    var count := mini(planets.size(), 4)
    for index in range(count):
        var planet: Dictionary = planets[index]
        var radius_earth := float(planet.get("radius_earth", 1.0))
        var period_days := float(planet.get("orbital_period_days", 1.0))
        var orbit_log := log(maxf(period_days, 0.01)) / log(10.0)
        var orbit_radius := 0.48 + clampf(orbit_log + 2.0, 0.0, 5.0) * 0.22
        var phase := TAU * float(index) / float(maxi(1, count))
        var centre := Vector3(0.0, 1.62, -0.22)
        var previous_point := centre + Vector3(orbit_radius, 0.0, 0.0)
        for segment in range(1, 49):
            var angle := TAU * float(segment) / 48.0
            var point := centre + Vector3(cos(angle) * orbit_radius, 0.0, sin(angle) * orbit_radius)
            add_segment(root, previous_point, point, 0.006, Color("#45647F"))
            previous_point = point
        var planet_position := centre + Vector3(cos(phase) * orbit_radius, 0.0, sin(phase) * orbit_radius)
        var body := MeshInstance3D.new()
        body.name = "CataloguedPlanet_" + str(index + 1)
        var body_mesh := SphereMesh.new()
        body_mesh.radius = clampf(sqrt(radius_earth) * 0.035, 0.025, 0.105)
        body_mesh.height = body_mesh.radius * 2.0
        body.mesh = body_mesh
        var planet_colors := [Color("#6CC7D9"), Color("#D4A66A"), Color("#A5AEEA"), Color("#D78376")]
        body.material_override = material(planet_colors[index], 0.36, 0.16)
        body.position = planet_position
        root.add_child(body)

        var record_label := Label3D.new()
        record_label.text = str(planet.get("name", "Catalogue planet")).substr(0, 20) + "\n" + String.num(radius_earth, 2) + " R⊕  /  " + String.num(period_days, 2) + " d"
        record_label.font_size = 12
        record_label.pixel_size = 0.004
        record_label.modulate = Color("#D5E1EC")
        record_label.position = planet_position + Vector3(0.0, 0.18, 0.0)
        root.add_child(record_label)

    add_label(root, "NASA EXOPLANET ARCHIVE  /  REAL CATALOGUE RECORDS", Vector3(0.0, 2.65, -0.22), Color("#88D6EA"), 17)
    add_label(root, "LOG-SPACED ORBIT INDEX  /  POSITIONS + SIZES NOT TO SCALE", Vector3(0.0, 2.42, -0.22), Color("#AFC0D0"), 10)
    add_label(root, str(count) + " REPRESENTATIVE PLANETS SELECTED FROM THE FILTERED SNAPSHOT", Vector3(0.0, 0.92, -0.22), Color("#B9C9D8"), 10)
    return root


static func build_battery_array(lab: Node3D, selected_index: int = 1) -> Node3D:
    var previous := lab.get_node_or_null("BatteryChemistryArray")
    if is_instance_valid(previous):
        previous.queue_free()
    var root := Node3D.new()
    root.name = "BatteryChemistryArray"
    lab.add_child(root)

    var labels := ["APR\nLiFePO₄", "BSE\nLiFePO₄", "SG\nNMC", "LG\nLiCoO₂", "OEM\nLiCoO₂", "LI\nLiPo", "AR\nNiCd", "AU\nNiMH"]
    var ids := ["BATT_001", "BATT_002", "BATT_003", "BATT_004", "BATT_005", "BATT_006", "BATT_007", "BATT_008"]
    var capacities := [1100, 1500, 2500, 1500, 1200, 2500, 800, 1500]
    var nominal_voltages := [3.3, 3.2, 3.6, 3.65, 3.7, 3.7, 1.2, 1.2]
    for index in range(8):
        var x := -1.35 + float(index) * 0.385
        var selected := index + 1 == selected_index
        var cell_root := Node3D.new()
        cell_root.name = ids[index]
        cell_root.position = Vector3(x, 1.54, -0.2)
        root.add_child(cell_root)

        var cell := MeshInstance3D.new()
        var cylinder := CylinderMesh.new()
        cylinder.top_radius = 0.105
        cylinder.bottom_radius = 0.105
        cylinder.height = 0.58 if index < 6 else 0.46
        cell.mesh = cylinder
        cell.material_override = material(Color("#56BED0") if selected else Color("#405A72"), 0.29, 0.23 if selected else 0.04)
        cell_root.add_child(cell)

        var cap := MeshInstance3D.new()
        var cap_mesh := CylinderMesh.new()
        cap_mesh.top_radius = 0.068
        cap_mesh.bottom_radius = 0.068
        cap_mesh.height = 0.035
        cap.mesh = cap_mesh
        cap.position.y = cylinder.height * 0.5 + 0.018
        cap.material_override = material(Color("#D5B17A"), 0.25, 0.08)
        cell_root.add_child(cap)

        var label := Label3D.new()
        label.text = labels[index]
        label.font_size = 11 if selected else 9
        label.pixel_size = 0.0045
        label.modulate = Color("#F5DCA8") if selected else Color("#B8C8D7")
        label.position = Vector3(0.0, 0.43, 0.0)
        cell_root.add_child(label)

        var spec := Label3D.new()
        spec.text = str(capacities[index]) + " mAh\n" + String.num(nominal_voltages[index], 2) + " V"
        spec.font_size = 9
        spec.pixel_size = 0.004
        spec.modulate = Color("#90A8BB")
        spec.position = Vector3(0.0, -0.42, 0.0)
        cell_root.add_child(spec)

    add_label(root, "ELECTROCHEMISTRY  /  EIGHT MEASURED CELLS", Vector3(0.0, 2.48, -0.18), Color("#83D4E4"), 18)
    add_label(root, "SELECTED SOURCE CELL IS HIGHLIGHTED  /  CELL MODELS NOT TO SCALE", Vector3(0.0, 2.25, -0.18), Color("#AFC0D0"), 10)
    add_label(root, "24 H OCV RELAXATION  /  SOURCE MEASUREMENTS AT 60 s INTERVALS", Vector3(0.0, 0.95, -0.18), Color("#C3D4E1"), 10)
    return root
