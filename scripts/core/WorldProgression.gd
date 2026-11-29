extends Node

signal region_unlocked(region_id: int)
signal tech_scavenged(tech_id: String, count: int, required: int)
signal transport_repaired(region_id: int)
signal milestone_completed(region_id: int, milestone_id: String)

enum Region {
	RUST_BASIN = 1,
	DROWNED_SECTOR = 2,
	CRATER_COLONY = 3
}

var current_region: int = Region.RUST_BASIN
var unlocked_regions: Array[int] = [Region.RUST_BASIN]
var repaired_transports: Array[int] = []
var completed_milestones: Dictionary = {} # region_id -> Array[String]

## Repair requirements for each regional transport barrier
const TRANSPORT_COSTS: Dictionary = {
	Region.DROWNED_SECTOR: {
		"scrap_metal": 40,
		"copper_wire": 12,
		"induction_motor": 1
	},
	Region.CRATER_COLONY: {
		"titanium_plate": 25,
		"hydraulic_pump": 8,
		"ceramic_turbine": 1
	}
}

func get_transport_requirements(target_region: int) -> Dictionary:
	return TRANSPORT_COSTS.get(target_region, {})

func can_hop(target_region: int) -> bool:
	if target_region in unlocked_regions:
		return true
	if target_region in repaired_transports:
		return true
	return false

func repair_transport(target_region: int) -> bool:
	if target_region in repaired_transports:
		return true
	
	var costs = get_transport_requirements(target_region)
	if costs.is_empty():
		return false
	
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null:
		return false
	
	if not inv.can_afford(costs):
		return false
	
	inv.spend_resources(costs)
	repaired_transports.append(target_region)
	if not target_region in unlocked_regions:
		unlocked_regions.append(target_region)
	
	transport_repaired.emit(target_region)
	region_unlocked.emit(target_region)
	return true

func complete_milestone(region_id: int, milestone_id: String) -> void:
	if not completed_milestones.has(region_id):
		completed_milestones[region_id] = []
	if not milestone_id in completed_milestones[region_id]:
		completed_milestones[region_id].append(milestone_id)
		milestone_completed.emit(region_id, milestone_id)
