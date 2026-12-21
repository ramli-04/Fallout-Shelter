extends RefCounted
## Explicit family links only. A brother can escort a sibling without being a guardian.
static func rank(child: Dictionary, candidate: Dictionary) -> int:
	var id: String = candidate.get("id","")
	if id.is_empty() or id == child.id or candidate.get("health",100) <= 0:
		return -1
	if candidate.get("state","") in ["infected","escaped","dead"] or candidate.get("medical_evacuated",false):
		return -1
	var parents: Array = child.get("guardians",[])
	if candidate.get("age",0) >= 18:
		if id == child.get("father_id",parents[0] if parents.size() else ""):
			return 0
		if id == child.get("mother_id",parents[1] if parents.size()>1 else ""):
			return 1
	if child.get("relationships",{}).get(id,"") == "sibling" and candidate.get("gender","") == "male":
		return 2
	if candidate.get("age",0) >= 18 and candidate.get("role","") == "Authority":
		return 3
	return -1

static func choose(child: Dictionary, candidates: Array) -> String:
	var best := ""
	var priority := 4
	var distance := INF
	for candidate in candidates:
		var value := rank(child,candidate)
		if value < 0 or value > priority or candidate.get("supervisor","") == child.id:
			continue
		var d: float = child.position.distance_squared_to(candidate.position)
		if value < priority or d < distance:
			best = candidate.id
			distance = d
			priority = value
	return best
