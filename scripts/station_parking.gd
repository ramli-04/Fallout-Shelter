extends RefCounted
## Reserve the generated station lots for their own fleets.
static func configure(map: Script) -> void:
	for lot in map.parking_lots:
		if lot.category not in ["police", "offices"]:
			continue
		var fire: bool = lot.category == "offices"
		lot.integrated_station = true
		lot.allowed_vehicle_kind = "Fire" if fire else "Police"
		if fire:
			var bays: Array = []
			for index in range(0, lot.bays.size(), 2):
				var bay: Dictionary = lot.bays[index]
				bay.position -= lot.normal * 10.0
				bay.approach[-1] = bay.position
				bay.length = 90
				bays.append(bay)
			lot.bays = bays

static func offset(uv: Vector2,width: float,height: float,ground_center: float,mirror: bool) -> Vector2:
	var sx: float=((1.0-uv.x if mirror else uv.x)-.5)*width
	var down: float=(uv.y-ground_center)*height
	return Vector2(sx+down/.5,-sx+down/.5)/sqrt(2.0)/.1

static func allows(lot: Dictionary,vehicle: Dictionary) -> bool:
	var restricted: String=str(lot.get("allowed_vehicle_kind",""))
	if not restricted.is_empty(): return vehicle.get("kind","")==restricted
	return true
