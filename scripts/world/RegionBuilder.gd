class_name RegionBuilder
extends Node3D

const GaussianSplat4DScript = preload("res://scripts/world/GaussianSplat4D.gd")
const CharacterModelLoader = preload("res://scripts/core/CharacterModelLoader.gd")

const MODELS: Dictionary = {
	"crate_small": "res://assets/models/props/crate_small.glb",
	"crate_large": "res://assets/models/props/crate_large.glb",
	"fence": "res://assets/models/props/fence_industrial.glb",
	"chimney": "res://assets/models/props/chimney_brick.glb",
	"tank": "res://assets/models/props/tank_industrial.glb",
	"truck": "res://assets/models/props/truck_abandoned.glb",
	"tire": "res://assets/models/props/debris_tire.glb",
	"catwalk": "res://assets/models/props/catwalk_straight.glb",
	"catwalk_cross": "res://assets/models/props/catwalk_cross.glb",
	"conveyor": "res://assets/models/props/conveyor_unit.glb",
	"depot": "res://assets/models/props/building_depot.glb",
	"reactor": "res://assets/models/props/building_reactor.glb",
	"tower": "res://assets/models/props/building_tower.glb",
	"dumpster": "res://assets/models/props/dumpster.glb",
	"barrier_hazard": "res://assets/models/props/barrier_hazard.glb",
	"cone_hazard": "res://assets/models/props/cone_hazard.glb",
	"engine_block": "res://assets/models/props/engine_block.glb",
	"palm_tree": "res://assets/models/custom/palm_tree.glb",
	"lifeguard_tower": "res://assets/models/custom/lifeguard_tower.glb",
	"beach_house_pink": "res://assets/models/custom/beach_house_pink.glb",
	"beach_house_yellow": "res://assets/models/custom/beach_house_yellow.glb",
	"beach_house_dark": "res://assets/models/custom/beach_house_dark.glb",
	"beach_house_purple": "res://assets/models/custom/beach_house_purple.glb",
	"surfboard_upright_blue": "res://assets/models/custom/surfboard_upright_blue.glb",
	"surfboard_upright_orange": "res://assets/models/custom/surfboard_upright_orange.glb",
	"umbrella_striped_blue": "res://assets/models/custom/umbrella_striped_blue.glb",
	"umbrella_striped_red": "res://assets/models/custom/umbrella_striped_red.glb",
	"ferris_wheel": "res://assets/models/custom/ferris_wheel.glb",
	"beach_umbrella": "res://assets/models/custom/beach_umbrella.glb",
	"surfboard": "res://assets/models/custom/surfboard.glb",
	"pier_piling": "res://assets/models/custom/pier_piling.glb",
	"breakable_beach_umbrella": "res://assets/models/custom/breakable_beach_umbrella.glb",
	"breakable_surfboard": "res://assets/models/custom/breakable_surfboard.glb",
	"breakable_pier_piling": "res://assets/models/custom/breakable_pier_piling.glb",
	"cloud_gate": "res://assets/models/custom/cloud_gate.glb",
	"willis_tower": "res://assets/models/custom/willis_tower.glb",
	"trump_tower": "res://assets/models/custom/trump_tower.glb",
	"aon_center": "res://assets/models/custom/aon_center.glb",
	"carbide_carbon": "res://assets/models/custom/carbide_carbon.glb",
	"crain_communications": "res://assets/models/custom/crain_communications.glb",
	"smurfit_stone": "res://assets/models/custom/smurfit_stone.glb",
	"st_regis": "res://assets/models/custom/st_regis.glb",
	"john_hancock": "res://assets/models/custom/john_hancock.glb",
	# Chicago Landmarks (v2.6.0)
	"chicago_willis_tower": "res://assets/models/custom/chicago_willis_tower.glb",
	"chicago_john_hancock": "res://assets/models/custom/chicago_john_hancock.glb",
	"chicago_aon_center": "res://assets/models/custom/chicago_aon_center.glb",
	"chicago_trump_tower": "res://assets/models/custom/chicago_trump_tower.glb",
	"chicago_two_prudential": "res://assets/models/custom/chicago_two_prudential.glb",
	"chicago_one_prudential": "res://assets/models/custom/chicago_one_prudential.glb",
	"chicago_blue_cross": "res://assets/models/custom/chicago_blue_cross.glb",
	"chicago_chase_tower": "res://assets/models/custom/chicago_chase_tower.glb",
	"chicago_300_nlasalle": "res://assets/models/custom/chicago_300_nlasalle.glb",
	"chicago_leo_burnett": "res://assets/models/custom/chicago_leo_burnett.glb",
	"chicago_michigan_ave_bridge": "res://assets/models/custom/chicago_michigan_ave_bridge.glb",
	"chicago_wrigley_field": "res://assets/models/custom/chicago_wrigley_field.glb",
	"chicago_union_station": "res://assets/models/custom/chicago_union_station.glb",
	# Mountain/Hill Terrain (v2.6.0)
	"terrain_rolling_hill_s": "res://assets/models/props/terrain_rolling_hill_s.glb",
	"terrain_rolling_hill_m": "res://assets/models/props/terrain_rolling_hill_m.glb",
	"terrain_rolling_hill_l": "res://assets/models/props/terrain_rolling_hill_l.glb",
	"terrain_rolling_hill_xl": "res://assets/models/props/terrain_rolling_hill_xl.glb",
	"terrain_rolling_hills_chain_m": "res://assets/models/props/terrain_rolling_hills_chain_m.glb",
	"terrain_rolling_hills_chain_l": "res://assets/models/props/terrain_rolling_hills_chain_l.glb",
	"terrain_mesa_m": "res://assets/models/props/terrain_mesa_m.glb",
	"terrain_mesa_l": "res://assets/models/props/terrain_mesa_l.glb",
	"terrain_sand_dune_s": "res://assets/models/props/terrain_sand_dune_s.glb",
	"terrain_sand_dune_m": "res://assets/models/props/terrain_sand_dune_m.glb",
	"terrain_coastal_cliff_m": "res://assets/models/props/terrain_coastal_cliff_m.glb",
	"terrain_coastal_cliff_l": "res://assets/models/props/terrain_coastal_cliff_l.glb",
	"terrain_coastal_cliff_xl": "res://assets/models/props/terrain_coastal_cliff_xl.glb",
	"terrain_jagged_peak_m": "res://assets/models/props/terrain_jagged_peak_m.glb",
	"terrain_jagged_peak_l": "res://assets/models/props/terrain_jagged_peak_l.glb",
	"terrain_jagged_peak_xl": "res://assets/models/props/terrain_jagged_peak_xl.glb",
	"terrain_glacial_moraine_m": "res://assets/models/props/terrain_glacial_moraine_m.glb",
	"terrain_glacial_moraine_l": "res://assets/models/props/terrain_glacial_moraine_l.glb",
	# Chicago Landmarks v2.7.0+
	"chicago_marina_city": "res://assets/models/custom/chicago_marina_city.glb",
	"chicago_aqua_tower": "res://assets/models/custom/chicago_aqua_tower.glb",
	"chicago_tribune_tower": "res://assets/models/custom/chicago_tribune_tower.glb",
	"chicago_wrigley_building": "res://assets/models/custom/chicago_wrigley_building.glb",
	"chicago_water_tower_place": "res://assets/models/custom/chicago_water_tower_place.glb",
	"chicago_civic_opera": "res://assets/models/custom/chicago_civic_opera.glb",
	"chicago_merchandise_mart": "res://assets/models/custom/chicago_merchandise_mart.glb",
	"chicago_palmolive_building": "res://assets/models/custom/chicago_palmolive_building.glb",
	"chicago_londonhouse": "res://assets/models/custom/chicago_londonhouse.glb",
	# Chicago Landmarks v2.8.0+
	"chicago_st_regis": "res://assets/models/custom/chicago_st_regis.glb",
	"chicago_crain_communications": "res://assets/models/custom/chicago_crain_communications.glb",
	"chicago_smurfit_stone": "res://assets/models/custom/chicago_smurfit_stone.glb",
	"chicago_150_n_riverside": "res://assets/models/custom/chicago_150_n_riverside.glb",
	"chicago_legacy_millennium_park": "res://assets/models/custom/chicago_legacy_millennium_park.glb",
	# Santa Monica Assets v2.7.0+
	"santa_monica_pier": "res://assets/models/custom/santa_monica_pier.glb",
	"muscle_beach_gym": "res://assets/models/custom/muscle_beach_gym.glb",
	"palisades_park_bench": "res://assets/models/custom/palisades_park_bench.glb",
	"bike_path": "res://assets/models/custom/bike_path.glb",
	"will_rogers_beach": "res://assets/models/custom/will_rogers_beach.glb",
	"santa_monica_sign": "res://assets/models/custom/santa_monica_sign.glb",
	# Santa Monica Assets v2.8.0+
	"hotel_casa_del_mar": "res://assets/models/custom/hotel_casa_del_mar.glb",
	"looff_hippodrome": "res://assets/models/custom/looff_hippodrome.glb",
	"venice_skate_park": "res://assets/models/custom/venice_skate_park.glb",
	"third_st_promenade_kiosk": "res://assets/models/custom/third_st_promenade_kiosk.glb",
	"beach_volleyball_court": "res://assets/models/custom/beach_volleyball_court.glb",
	"lifeguard_tower_modern": "res://assets/models/custom/lifeguard_tower_modern.glb",
	"lifeguard_tower_classic": "res://assets/models/custom/lifeguard_tower_classic.glb",
	# Curated CC0 Urban & Vehicle Props (asset_grabber + blender_retopo)
	"vehicle_ambulance": "res://assets/models/props/vehicle_ambulance.glb",
	"vehicle_firetruck": "res://assets/models/props/vehicle_firetruck.glb",
	"vehicle_delivery": "res://assets/models/props/vehicle_delivery.glb",
	"vehicle_hatchback": "res://assets/models/props/vehicle_hatchback.glb",
	"vehicle_garbage_truck": "res://assets/models/props/vehicle_garbage_truck.glb",
	"urban_bench": "res://assets/models/props/urban_bench.glb",
	"urban_traffic_light": "res://assets/models/props/urban_traffic_light.glb",
	"urban_barrier_damaged": "res://assets/models/props/urban_barrier_damaged.glb",
	"urban_dumpster_open": "res://assets/models/props/urban_dumpster_open.glb",
	"urban_awning_wide": "res://assets/models/props/urban_awning_wide.glb",
	# Stone & Rock Architectural Props (generate_stones.py)
	"stone_seaworn_boulder_s": "res://assets/models/props/stone_seaworn_boulder_s.glb",
	"stone_seaworn_boulder_m": "res://assets/models/props/stone_seaworn_boulder_m.glb",
	"stone_seaworn_boulder_l": "res://assets/models/props/stone_seaworn_boulder_l.glb",
	"stone_seaworn_boulder_xl": "res://assets/models/props/stone_seaworn_boulder_xl.glb",
	"stone_pier_stone": "res://assets/models/props/stone_pier_stone.glb",
	"stone_beach_cobbles": "res://assets/models/props/stone_beach_cobbles.glb",
	"stone_limestone_block_s": "res://assets/models/props/stone_limestone_block_s.glb",
	"stone_limestone_block_m": "res://assets/models/props/stone_limestone_block_m.glb",
	"stone_limestone_block_l": "res://assets/models/props/stone_limestone_block_l.glb",
	"stone_granite_boulder_s": "res://assets/models/props/stone_granite_boulder_s.glb",
	"stone_granite_boulder_m": "res://assets/models/props/stone_granite_boulder_m.glb",
	"stone_granite_boulder_l": "res://assets/models/props/stone_granite_boulder_l.glb",
	"stone_sandstone_slab_m": "res://assets/models/props/stone_sandstone_slab_m.glb",
	"stone_sandstone_slab_l": "res://assets/models/props/stone_sandstone_slab_l.glb",
	"stone_basalt_column_s": "res://assets/models/props/stone_basalt_column_s.glb",
	"stone_basalt_column_m": "res://assets/models/props/stone_basalt_column_m.glb",
	"stone_basalt_column_l": "res://assets/models/props/stone_basalt_column_l.glb",
	"stone_vesicular_lava_s": "res://assets/models/props/stone_vesicular_lava_s.glb",
	"stone_vesicular_lava_m": "res://assets/models/props/stone_vesicular_lava_m.glb",
	"stone_obsidian_shard": "res://assets/models/props/stone_obsidian_shard.glb",
	"stone_cairn": "res://assets/models/props/stone_cairn.glb",
	"stone_dry_wall": "res://assets/models/props/stone_dry_wall.glb",
	"stone_stepping": "res://assets/models/props/stone_stepping.glb",
	"stone_bench": "res://assets/models/props/stone_bench.glb",
	"stone_millstone": "res://assets/models/props/stone_millstone.glb",
	"stone_foundation_ruin": "res://assets/models/props/stone_foundation_ruin.glb",
	# Curated CC0 Commercial & Industrial District Buildings (asset_grabber + retopo)
	"commercial_shop_a": "res://assets/models/props/commercial_shop_a.glb",
	"commercial_shop_b": "res://assets/models/props/commercial_shop_b.glb",
	"commercial_cafe_d": "res://assets/models/props/commercial_cafe_d.glb",
	"commercial_tower_a": "res://assets/models/props/commercial_tower_a.glb",
	"industrial_factory_a": "res://assets/models/props/industrial_factory_a.glb",
	"industrial_refinery_c": "res://assets/models/props/industrial_refinery_c.glb",
	"industrial_silo_h": "res://assets/models/props/industrial_silo_h.glb",
	"industrial_warehouse_l": "res://assets/models/props/industrial_warehouse_l.glb",
	# Curated CC0 Space Kit Exo-Habitat Assets (Crater Colony)
	"space_craft_cargo": "res://assets/models/props/space_craft_cargo.glb",
	"space_craft_miner": "res://assets/models/props/space_craft_miner.glb",
	"space_hangar_large": "res://assets/models/props/space_hangar_large.glb",
	"space_dome_glass": "res://assets/models/props/space_dome_glass.glb",
	"space_rocket_base": "res://assets/models/props/space_rocket_base.glb",
	"space_speeder": "res://assets/models/props/space_speeder.glb",
	# Curated CC0 Nature Kit Park Trees & Coastal Shrubs (Chicago & Santa Monica)
	"nature_tree_autumn": "res://assets/models/props/nature_tree_autumn.glb",
	"nature_tree_oak": "res://assets/models/props/nature_tree_oak.glb",
	"nature_tree_park": "res://assets/models/props/nature_tree_park.glb",
	"nature_bush_coastal": "res://assets/models/props/nature_bush_coastal.glb",
	# Curated CC0 Survival Kit Camp Props (Regional NPC Hubs)
	"camp_tent": "res://assets/models/props/camp_tent.glb",
	"camp_tent_open": "res://assets/models/props/camp_tent_open.glb",
	"camp_barrel_water": "res://assets/models/props/camp_barrel_water.glb",
	"camp_chest": "res://assets/models/props/camp_chest.glb",
	"camp_workbench": "res://assets/models/props/camp_workbench.glb",
	"camp_firepit": "res://assets/models/props/camp_firepit.glb",
	# Curated CC0 Suburban Kit Bluff Houses (Santa Monica & Chicago Perimeter)
	"suburban_house_a": "res://assets/models/props/suburban_house_a.glb",
	"suburban_house_b": "res://assets/models/props/suburban_house_b.glb",
	"suburban_house_c": "res://assets/models/props/suburban_house_c.glb",
	"suburban_house_d": "res://assets/models/props/suburban_house_d.glb",
	# Curated CC0 Roadway & Boulevard Infrastructure (Rust Basin, Santa Monica & Chicago)
	"road_worklight": "res://assets/models/props/road_worklight.glb",
	"road_power_pole": "res://assets/models/props/road_power_pole.glb",
	"road_boulevard_lamp": "res://assets/models/props/road_boulevard_lamp.glb",
	"road_overpass": "res://assets/models/props/road_overpass.glb",
	# Curated CC0 Train & Tram Transit Props (Regional Tram Stations)
	"rail_diesel_engine": "res://assets/models/props/rail_diesel_engine.glb",
	"rail_freight_car": "res://assets/models/props/rail_freight_car.glb",
	"tram_classic": "res://assets/models/props/tram_classic.glb",
	"tram_chicago_l": "res://assets/models/props/tram_chicago_l.glb",
	# Curated CC0 Watercraft Harbor Boats (Santa Monica Coast & Chicago Waterfront)
	"boat_tugboat": "res://assets/models/props/boat_tugboat.glb",
	"boat_sailboat": "res://assets/models/props/boat_sailboat.glb",
	"boat_fishing": "res://assets/models/props/boat_fishing.glb",
	"boat_cargo_ship": "res://assets/models/props/boat_cargo_ship.glb",
	# Curated CC0 Space Station Kit Sci-Fi Command Props (Crater Colony)
	"station_holo_planet": "res://assets/models/props/station_holo_planet.glb",
	"station_console": "res://assets/models/props/station_console.glb",
	"station_pod": "res://assets/models/props/station_pod.glb",
	"station_barrier": "res://assets/models/props/station_barrier.glb",
}

const CUSTOM_MODEL_KEYS: Array = [
	"palm_tree", "lifeguard_tower", "beach_house_pink", "beach_house_yellow",
	"beach_house_dark", "beach_house_purple",
	"surfboard_upright_blue", "surfboard_upright_orange",
	"umbrella_striped_blue", "umbrella_striped_red",
	"ferris_wheel", "beach_umbrella", "surfboard", "pier_piling",
	"breakable_beach_umbrella", "breakable_surfboard", "breakable_pier_piling",
	"cloud_gate", "willis_tower", "trump_tower", "aon_center",
	"carbide_carbon", "crain_communications", "smurfit_stone", "st_regis", "john_hancock",
	# Chicago Landmarks (v2.6.0)
	"chicago_willis_tower", "chicago_john_hancock", "chicago_aon_center",
	"chicago_trump_tower", "chicago_two_prudential", "chicago_one_prudential",
	"chicago_blue_cross", "chicago_chase_tower", "chicago_300_nlasalle",
	"chicago_leo_burnett", "chicago_michigan_ave_bridge", "chicago_wrigley_field",
	"chicago_union_station",
	# Chicago Landmarks v2.7.0+
	"chicago_marina_city", "chicago_aqua_tower", "chicago_tribune_tower",
	"chicago_wrigley_building", "chicago_water_tower_place", "chicago_civic_opera",
	"chicago_merchandise_mart", "chicago_palmolive_building", "chicago_londonhouse",
	# Chicago Landmarks v2.8.0+
	"chicago_st_regis", "chicago_crain_communications", "chicago_smurfit_stone",
	"chicago_150_n_riverside", "chicago_legacy_millennium_park",
	# Stone assets
	"stone_seaworn_boulder_s", "stone_seaworn_boulder_m", "stone_seaworn_boulder_l", "stone_seaworn_boulder_xl",
	"stone_pier_stone", "stone_beach_cobbles",
	"stone_limestone_block_s", "stone_limestone_block_m", "stone_limestone_block_l",
	"stone_granite_boulder_s", "stone_granite_boulder_m", "stone_granite_boulder_l",
	"stone_sandstone_slab_m", "stone_sandstone_slab_l",
	"stone_basalt_column_s", "stone_basalt_column_m", "stone_basalt_column_l",
	"stone_vesicular_lava_s", "stone_vesicular_lava_m",
	"stone_obsidian_shard",
	"stone_cairn", "stone_dry_wall", "stone_stepping", "stone_bench",
	"stone_millstone", "stone_foundation_ruin",
	# Mountain/Hill Terrain (v2.6.0)
	"terrain_rolling_hill_s", "terrain_rolling_hill_m", "terrain_rolling_hill_l", "terrain_rolling_hill_xl",
	"terrain_rolling_hills_chain_m", "terrain_rolling_hills_chain_l",
	"terrain_mesa_m", "terrain_mesa_l",
	"terrain_sand_dune_s", "terrain_sand_dune_m",
	"terrain_coastal_cliff_m", "terrain_coastal_cliff_l", "terrain_coastal_cliff_xl",
	"terrain_jagged_peak_m", "terrain_jagged_peak_l", "terrain_jagged_peak_xl",
	"terrain_glacial_moraine_m", "terrain_glacial_moraine_l",
	# Santa Monica Assets v2.7.0+
	"santa_monica_pier", "muscle_beach_gym", "palisades_park_bench",
	"bike_path", "will_rogers_beach", "santa_monica_sign",
	# Santa Monica Assets v2.8.0+
	"hotel_casa_del_mar", "looff_hippodrome", "venice_skate_park",
	"third_st_promenade_kiosk", "beach_volleyball_court",
	"lifeguard_tower_modern", "lifeguard_tower_classic",
	# CC0 Urban & Vehicle Props
	"vehicle_ambulance", "vehicle_firetruck", "vehicle_delivery",
	"vehicle_hatchback", "vehicle_garbage_truck",
	"urban_bench", "urban_traffic_light", "urban_barrier_damaged",
	"urban_dumpster_open", "urban_awning_wide",
	# CC0 Commercial & Industrial District Buildings
	"commercial_shop_a", "commercial_shop_b", "commercial_cafe_d", "commercial_tower_a",
	"industrial_factory_a", "industrial_refinery_c", "industrial_silo_h", "industrial_warehouse_l",
	# CC0 Space Kit Exo-Habitat Assets
	"space_craft_cargo", "space_craft_miner", "space_hangar_large",
	"space_dome_glass", "space_rocket_base", "space_speeder",
	# CC0 Nature Kit Park Trees & Coastal Shrubs
	"nature_tree_autumn", "nature_tree_oak", "nature_tree_park", "nature_bush_coastal",
	# CC0 Survival Kit Camp Props
	"camp_tent", "camp_tent_open", "camp_barrel_water",
	"camp_chest", "camp_workbench", "camp_firepit",
	# CC0 Suburban Kit Bluff Houses
	"suburban_house_a", "suburban_house_b", "suburban_house_c", "suburban_house_d",
	# CC0 Roadway & Boulevard Infrastructure
	"road_worklight", "road_power_pole", "road_boulevard_lamp", "road_overpass",
	# CC0 Train & Tram Transit Props
	"rail_diesel_engine", "rail_freight_car", "tram_classic", "tram_chicago_l",
	# CC0 Watercraft Harbor Boats
	"boat_tugboat", "boat_sailboat", "boat_fishing", "boat_cargo_ship",
	# CC0 Space Station Kit Sci-Fi Command Props
	"station_holo_planet", "station_console", "station_pod", "station_barrier",
]

const PROP_PALETTE: Dictionary = {
	"crate_small": Palette.METAL_MID,
	"crate_large": Palette.BORDER,
	"fence": Palette.METAL_MID,
	"chimney": Palette.TEXT_MUTED,
	"tank": Palette.METAL_MID,
	"truck": Palette.METAL_MID,
	"tire": Palette.SURFACE_RAISED,
	"catwalk": Palette.METAL_MID,
	"catwalk_cross": Palette.METAL_MID,
	"conveyor": Palette.BORDER,
	"depot": Palette.BORDER,
	"reactor": Palette.TEXT_MUTED,
	"tower": Palette.TEXT_MUTED,
	"dumpster": Palette.METAL_MID,
	"barrier_hazard": Palette.WARNING,
	"cone_hazard": Palette.PRIMARY,
	"engine_block": Palette.BORDER,
	"palm_tree": Palette.SECONDARY,
	"lifeguard_tower": Palette.PRIMARY,
	"cloud_gate": Palette.SECONDARY,
	"willis_tower": Palette.TEXT_MUTED,
	"trump_tower": Palette.TEXT_MUTED,
	"aon_center": Palette.TEXT_MUTED,
	"carbide_carbon": Palette.BORDER,
	"crain_communications": Palette.TEXT_MUTED,
	"smurfit_stone": Palette.BORDER,
	"st_regis": Palette.TEXT_MUTED,
	"john_hancock": Palette.TEXT_MUTED,
	# Stone assets - Coastal
	"stone_seaworn_boulder_s": Palette.DROWNED_MURKY_TEAL,
	"stone_seaworn_boulder_m": Palette.DROWNED_MURKY_TEAL,
	"stone_seaworn_boulder_l": Palette.DROWNED_MURKY_TEAL,
	"stone_seaworn_boulder_xl": Palette.DROWNED_MURKY_TEAL,
	"stone_pier_stone": Palette.DROWNED_WET_ASPHALT,
	"stone_beach_cobbles": Palette.DROWNED_MURKY_TEAL,
	# Stone assets - Inland/Industrial
	"stone_limestone_block_s": Palette.RUST_RAW_CONCRETE,
	"stone_limestone_block_m": Palette.RUST_RAW_CONCRETE,
	"stone_limestone_block_l": Palette.RUST_RAW_CONCRETE,
	"stone_granite_boulder_s": Palette.RUST_CORRUGATED_TIN,
	"stone_granite_boulder_m": Palette.RUST_CORRUGATED_TIN,
	"stone_granite_boulder_l": Palette.RUST_CORRUGATED_TIN,
	"stone_sandstone_slab_m": Palette.RUST_RUST_ORANGE,
	"stone_sandstone_slab_l": Palette.RUST_RUST_ORANGE,
	# Stone assets - Volcanic/Exotic
	"stone_basalt_column_s": Palette.CRATER_CARBON_BLACK,
	"stone_basalt_column_m": Palette.CRATER_CARBON_BLACK,
	"stone_basalt_column_l": Palette.CRATER_CARBON_BLACK,
	"stone_vesicular_lava_s": Palette.CRATER_REGOLITH,
	"stone_vesicular_lava_m": Palette.CRATER_REGOLITH,
	"stone_obsidian_shard": Palette.CRATER_CARBON_BLACK,
	# Stone assets - Decorative
	"stone_cairn": Palette.CRATER_REGOLITH,
	"stone_dry_wall": Palette.CRATER_REGOLITH,
	"stone_stepping": Palette.CHICAGO_PLAZA_GREY,
	"stone_bench": Palette.CHICAGO_BUILDING_DARK,
	"stone_millstone": Palette.CHICAGO_PLAZA_GREY,
	"stone_foundation_ruin": Palette.CHICAGO_BUILDING_DARK,
	# Coastal custom assets
	"beach_umbrella": Palette.SECONDARY,
	"surfboard": Palette.PRIMARY,
	"pier_piling": Palette.BORDER,
	"breakable_beach_umbrella": Palette.SECONDARY,
	"breakable_surfboard": Palette.PRIMARY,
	"breakable_pier_piling": Palette.BORDER,
	# Chicago Landmarks (v2.6.0)
	"chicago_willis_tower": Palette.TEXT_MUTED,
	"chicago_john_hancock": Palette.TEXT_MUTED,
	"chicago_aon_center": Palette.TEXT_MUTED,
	"chicago_trump_tower": Palette.TEXT_MUTED,
	"chicago_two_prudential": Palette.TEXT_MUTED,
	"chicago_one_prudential": Palette.TEXT_MUTED,
	"chicago_blue_cross": Palette.BORDER,
	"chicago_chase_tower": Palette.TEXT_MUTED,
	"chicago_300_nlasalle": Palette.TEXT_MUTED,
	"chicago_leo_burnett": Palette.TEXT_MUTED,
	"chicago_michigan_ave_bridge": Palette.BORDER,
	"chicago_wrigley_field": Palette.PRIMARY,
	"chicago_union_station": Palette.INFO,
	# Mountain/Hill Terrain (v2.6.0)
	"terrain_rolling_hill_s": Palette.RUST_RAW_CONCRETE,
	"terrain_rolling_hill_m": Palette.RUST_RAW_CONCRETE,
	"terrain_rolling_hill_l": Palette.RUST_RAW_CONCRETE,
	"terrain_rolling_hill_xl": Palette.RUST_RAW_CONCRETE,
	"terrain_rolling_hills_chain_m": Palette.RUST_RAW_CONCRETE,
	"terrain_rolling_hills_chain_l": Palette.RUST_RAW_CONCRETE,
	"terrain_mesa_m": Palette.RUST_RAW_CONCRETE,
	"terrain_mesa_l": Palette.RUST_RAW_CONCRETE,
	"terrain_sand_dune_s": Palette.DROWNED_WET_ASPHALT,
	"terrain_sand_dune_m": Palette.DROWNED_WET_ASPHALT,
	"terrain_coastal_cliff_m": Palette.DROWNED_MURKY_TEAL,
	"terrain_coastal_cliff_l": Palette.DROWNED_MURKY_TEAL,
	"terrain_coastal_cliff_xl": Palette.DROWNED_MURKY_TEAL,
	"terrain_jagged_peak_m": Palette.CRATER_CARBON_BLACK,
	"terrain_jagged_peak_l": Palette.CRATER_CARBON_BLACK,
	"terrain_jagged_peak_xl": Palette.CRATER_CARBON_BLACK,
	"terrain_glacial_moraine_m": Palette.CRATER_REGOLITH,
	"terrain_glacial_moraine_l": Palette.CRATER_REGOLITH,
	# Chicago Landmarks v2.7.0+
	"chicago_marina_city": Palette.TEXT_MUTED,
	"chicago_aqua_tower": Palette.CHICAGO_STEEL_BLUE,
	"chicago_tribune_tower": Palette.BORDER,
	"chicago_wrigley_building": Palette.SECONDARY,
	"chicago_water_tower_place": Palette.CHICAGO_STEEL_BLUE,
	"chicago_civic_opera": Palette.BORDER,
	"chicago_merchandise_mart": Palette.TEXT_MUTED,
	"chicago_palmolive_building": Palette.BORDER,
	"chicago_londonhouse": Palette.CHICAGO_STEEL_BLUE,
	# Chicago Landmarks v2.8.0+
	"chicago_st_regis": Palette.SECONDARY,
	"chicago_crain_communications": Palette.TEXT_MUTED,
	"chicago_smurfit_stone": Palette.BORDER,
	"chicago_150_n_riverside": Palette.CHICAGO_STEEL_BLUE,
	"chicago_legacy_millennium_park": Palette.CHICAGO_STEEL_BLUE,
	# Santa Monica Assets v2.7.0+
	"santa_monica_pier": Palette.DROWNED_MURKY_TEAL,
	"muscle_beach_gym": Palette.RUST_RAW_CONCRETE,
	"palisades_park_bench": Palette.DROWNED_WET_ASPHALT,
	"bike_path": Palette.DROWNED_WET_ASPHALT,
	"will_rogers_beach": Palette.DROWNED_MURKY_TEAL,
	"santa_monica_sign": Palette.BORDER,
	# Santa Monica Assets v2.8.0+
	"hotel_casa_del_mar": Palette.SECONDARY,
	"looff_hippodrome": Palette.PRIMARY,
	"venice_skate_park": Palette.RUST_RAW_CONCRETE,
	"third_st_promenade_kiosk": Palette.INFO,
	"beach_volleyball_court": Palette.DROWNED_WET_ASPHALT,
	"lifeguard_tower_modern": Palette.PRIMARY,
	"lifeguard_tower_classic": Palette.RUST_RAW_CONCRETE,
}

var _mat_cache: Dictionary = {}

var _world_normal_cache: Dictionary = {}
var _shader_cache: Dictionary = {}

func _get_cached_shader(path: String) -> Shader:
	if _shader_cache.has(path):
		return _shader_cache[path] as Shader
	if not ResourceLoader.exists(path):
		return null
	var sh := load(path) as Shader
	if sh != null:
		_shader_cache[path] = sh
	return sh

func _get_world_normal_tex(freq: float = 0.08, bump: float = 3.2) -> NoiseTexture2D:
	var key := "%.3f_%.2f" % [freq, bump]
	if _world_normal_cache.has(key):
		return _world_normal_cache[key]
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = freq
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.as_normal_map = true
	tex.bump_strength = bump
	tex.noise = noise
	_world_normal_cache[key] = tex
	return tex

func _get_prop_material(model_key: String, metallic_override: float = -1.0) -> StandardMaterial3D:
	var cache_key = "%s_%.2f" % [model_key, metallic_override]
	if _mat_cache.has(cache_key):
		return _mat_cache[cache_key]
	var mat = StandardMaterial3D.new()
	mat.albedo_color = PROP_PALETTE.get(model_key, Palette.METAL_MID)
	mat.roughness = 0.58
	mat.normal_enabled = true
	mat.normal_texture = _get_world_normal_tex(0.08, 3.2)
	mat.normal_scale = 0.45
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	if metallic_override >= 0.0:
		mat.metallic = metallic_override
	elif model_key in ["tank", "fence", "conveyor", "catwalk", "catwalk_cross", "dumpster", "engine_block"]:
		mat.metallic = 0.38
	else:
		mat.metallic = 0.08
	_mat_cache[cache_key] = mat
	return mat

func _apply_prop_palette(root_node: Node, model_key: String) -> void:
	if model_key in CUSTOM_MODEL_KEYS:
		return
	var mat = _get_prop_material(model_key)
	for child in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi = child as MeshInstance3D
		if mi != null:
			mi.material_override = mat

func add_floor(size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.position = pos
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = size
	col.shape = box_s
	body.add_child(col)
	
	var mi = MeshInstance3D.new()
	var box_m = BoxMesh.new()
	box_m.size = size
	
	var grid_shader = _get_cached_shader("res://assets/shaders/ground_grid.gdshader")
	if grid_shader != null:
		var smat = ShaderMaterial.new()
		smat.shader = grid_shader
		smat.set_shader_parameter("base_color", color)
		smat.set_shader_parameter("alt_color", color.lightened(0.08))
		smat.set_shader_parameter("line_color", Palette.BORDER)
		smat.set_shader_parameter("tile_size", 3.5)
		box_m.material = smat
	else:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.75
		box_m.material = mat
	mi.mesh = box_m
	body.add_child(mi)
	add_child(body)
	return body

func add_water_plane(size: Vector2, y_level: float, color: Color) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.position = Vector3(0, y_level, 0)
	var plane = PlaneMesh.new()
	plane.size = size
	var water_shader = _get_cached_shader("res://assets/shaders/water_shimmer.gdshader")
	if water_shader != null:
		var smat = ShaderMaterial.new()
		smat.shader = water_shader
		smat.set_shader_parameter("deep_color", color.darkened(0.18))
		smat.set_shader_parameter("foam_color", color.lightened(0.28))
		plane.material = smat
	else:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.22
		mat.metallic = 0.18
		plane.material = mat
	mi.mesh = plane
	add_child(mi)
	return mi

func add_chicago_riverwalk(river_z: float = -46.0) -> Node3D:
	var rw_root := Node3D.new()
	rw_root.name = "ChicagoRiverwalk"

	# 1. Dark shimmering Chicago River with golden/silver/cobalt skyline reflections
	var river_mi := MeshInstance3D.new()
	river_mi.name = "ChicagoRiverWater"
	river_mi.position = Vector3(0.0, -0.32, river_z)
	var river_plane := PlaneMesh.new()
	river_plane.size = Vector2(150.0, 20.0)
	var river_shader := _get_cached_shader("res://assets/shaders/chicago_river_night.gdshader")
	if river_shader != null:
		var rmat := ShaderMaterial.new()
		rmat.shader = river_shader
		river_plane.material = rmat
	else:
		var fallback_mat := StandardMaterial3D.new()
		fallback_mat.albedo_color = Color(0.035, 0.043, 0.059)
		fallback_mat.roughness = 0.14
		fallback_mat.metallic = 0.25
		river_plane.material = fallback_mat
	river_mi.mesh = river_plane
	river_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rw_root.add_child(river_mi)

	# 2. South & North Stone Riverwalk Seawall Parapets + Warm Promenade Trim
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.24, 0.25, 0.28)
	wall_mat.roughness = 0.72
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(110.0, 0.9, 1.4)
	wall_mesh.material = wall_mat
	for z_off in [10.4, -10.4]:
		var wall := MeshInstance3D.new()
		wall.mesh = wall_mesh
		wall.position = Vector3(0.0, 0.15, river_z + z_off)
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rw_root.add_child(wall)

	# 3. Golden Riverwalk Bollard Lights (batched MultiMesh) & 2 Shadowless Warm Promenade OmniLights
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.98, 0.80, 0.38)
	bmat.emission_enabled = true
	bmat.emission = Color(0.98, 0.80, 0.38)
	bmat.emission_energy_multiplier = 1.35
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bollard_positions: Array[Vector3] = []
	for bx in range(-36, 38, 6):
		bollard_positions.append(Vector3(float(bx), 0.75, river_z + 10.6))
	WorldBatcher.spawn_cylinder_multimesh(rw_root, 0.14, 0.16, 1.05, bmat, bollard_positions, 95.0, "RiverwalkBollards")
	for lx in [-14.0, 14.0]:
		var olight := OmniLight3D.new()
		olight.shadow_enabled = false
		olight.light_color = Color(0.98, 0.80, 0.38)
		olight.light_energy = 1.25
		olight.omni_range = 16.0
		olight.position = Vector3(lx, 2.4, river_z + 11.0)
		rw_root.add_child(olight)

	# 4. String-Lit Golden Riverwalk Trees (batched trunks & canopies via WorldBatcher MultiMesh)
	var lit_canopies: Array[Vector3] = []
	var trunk_positions: Array[Vector3] = []
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.18, 0.15, 0.13)
	for tx in [-30.0, -21.0, -12.0, 12.0, 21.0, 30.0]:
		trunk_positions.append(Vector3(tx, 1.0, river_z + 12.0))
		lit_canopies.append(Vector3(tx, 2.55, river_z + 12.0))
	WorldBatcher.spawn_cylinder_multimesh(rw_root, 0.14, 0.18, 2.0, tmat, trunk_positions, 110.0, "RiverwalkTrunks")
	WorldBatcher.spawn_sphere_multimesh(rw_root, 0.95, Color(0.992, 0.878, 0.451), lit_canopies, 110.0, "RiverwalkLitTrees")

	# 5. Illuminated Chicago River Night Tour Boat gliding past Wrigley & DuSable Bridge
	var boat := Node3D.new()
	boat.name = "ChicagoRiverTourBoat"
	boat.position = Vector3(-9.5, -0.25, river_z + 1.2)
	boat.rotation_degrees.y = 8.0
	var hull := MeshInstance3D.new()
	var hull_box := BoxMesh.new()
	hull_box.size = Vector3(7.6, 0.85, 2.5)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.12, 0.14, 0.18)
	hmat.metallic = 0.35
	hmat.roughness = 0.45
	hull_box.material = hmat
	hull.mesh = hull_box
	hull.position = Vector3(0.0, 0.42, 0.0)
	boat.add_child(hull)

	var cabin := MeshInstance3D.new()
	var cab_box := BoxMesh.new()
	cab_box.size = Vector3(4.8, 0.72, 2.0)
	var cab_mat := StandardMaterial3D.new()
	cab_mat.albedo_color = Color(0.98, 0.90, 0.64)
	cab_mat.emission_enabled = true
	cab_mat.emission = Color(0.98, 0.88, 0.56)
	cab_mat.emission_energy_multiplier = 1.25
	cab_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cab_box.material = cab_mat
	cabin.mesh = cab_box
	cabin.position = Vector3(-0.3, 1.15, 0.0)
	boat.add_child(cabin)

	var bow_glow := MeshInstance3D.new()
	var bow_sph := SphereMesh.new()
	bow_sph.radius = 0.22
	bow_sph.height = 0.44
	var bow_mat := StandardMaterial3D.new()
	bow_mat.albedo_color = Color(0.25, 0.55, 1.0)
	bow_mat.emission_enabled = true
	bow_mat.emission = Color(0.25, 0.55, 1.0)
	bow_mat.emission_energy_multiplier = 1.5
	bow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bow_sph.material = bow_mat
	bow_glow.mesh = bow_sph
	bow_glow.position = Vector3(3.4, 0.95, 0.0)
	boat.add_child(bow_glow)

	WorldPropAnimator.attach(boat, WorldPropAnimator.Mode.CRUISE_X, 1.0, 0.14, 18.0)
	rw_root.add_child(boat)
	add_child(rw_root)
	return rw_root

func add_road_strip(pos: Vector3, size: Vector2, color: Color = Palette.SURFACE) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.position = Vector3(pos.x, 0.02, pos.z)
	var plane = PlaneMesh.new()
	plane.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.92
	mat.normal_enabled = true
	mat.normal_texture = _get_world_normal_tex(0.18, 4.0)
	mat.normal_scale = 0.55
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	plane.material = mat
	mi.mesh = plane
	var stripe_mat = StandardMaterial3D.new()
	stripe_mat.albedo_color = Palette.ACCENT
	var stripe_mesh = BoxMesh.new()
	stripe_mesh.size = Vector3(0.20, 0.02, 1.4)
	stripe_mesh.material = stripe_mat
	var stripe_positions: Array[float] = []
	var z_pos: float = -size.y * 0.42
	while z_pos <= size.y * 0.42:
		stripe_positions.append(z_pos)
		z_pos += 3.2
	if not stripe_positions.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = stripe_mesh
		mm.instance_count = stripe_positions.size()
		for i in range(stripe_positions.size()):
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, 0.015, stripe_positions[i])))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 120.0
		mi.add_child(mmi)
	add_child(mi)
	return mi

func add_streetlamp(pos: Vector3, glow_color: Color = Palette.ACCENT, with_light: bool = true) -> Node3D:
	var root = Node3D.new()
	root.position = pos
	
	var pole = MeshInstance3D.new()
	var pm = CylinderMesh.new()
	pm.top_radius = 0.07
	pm.bottom_radius = 0.12
	pm.height = 4.0
	var pmat = StandardMaterial3D.new()
	pmat.albedo_color = Palette.BORDER
	pmat.metallic = 0.55
	pmat.roughness = 0.42
	pmat.normal_enabled = true
	pmat.normal_texture = _get_world_normal_tex(0.12, 2.5)
	pmat.normal_scale = 0.3
	pmat.uv1_triplanar = true
	pmat.uv1_world_triplanar = true
	pm.material = pmat
	pole.mesh = pm
	pole.visibility_range_end = 110.0
	pole.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	pole.position = Vector3(0, 2.0, 0)
	root.add_child(pole)
	
	var bulb = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(0.55, 0.16, 0.30)
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = glow_color
	bmat.emission_enabled = true
	bmat.emission = glow_color
	bmat.emission_energy_multiplier = 0.85
	bm.material = bmat
	bulb.mesh = bm
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bulb.visibility_range_end = 110.0
	bulb.position = Vector3(0, 4.05, 0)
	root.add_child(bulb)
	
	if with_light:
		var light = OmniLight3D.new()
		light.name = "OmniLight3D"
		light.light_color = glow_color
		light.light_energy = 0.85
		light.omni_range = 4.2
		light.omni_attenuation = 1.4
		light.shadow_enabled = false
		light.position = Vector3(0, 3.8, 0)
		root.add_child(light)
	else:
		var halo = MeshInstance3D.new()
		halo.name = "EmissiveHalo"
		var hsphere = SphereMesh.new()
		hsphere.radius = 0.42
		hsphere.height = 0.84
		hsphere.radial_segments = 8
		hsphere.rings = 4
		var hmat = StandardMaterial3D.new()
		hmat.albedo_color = Color(glow_color.r, glow_color.g, glow_color.b, 0.30)
		hmat.emission_enabled = true
		hmat.emission = glow_color
		hmat.emission_energy_multiplier = 0.95
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hsphere.material = hmat
		halo.mesh = hsphere
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.visibility_range_end = 95.0
		halo.position = Vector3(0, 3.95, 0)
		root.add_child(halo)
	
	add_child(root)
	return root

func add_landmark(model_key: String, pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 2.5) -> Node3D:
	var path: String = MODELS.get(model_key, "")
	var inst: Node3D
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			inst = packed.instantiate() as Node3D
	if inst == null:
		# Fallback: create a simple primitive mesh based on model key
		inst = _create_fallback_model(model_key)
		if inst == null:
			return null
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = Vector3.ONE * scale_f
	_apply_prop_palette(inst, model_key)
	WORLD_SHADERS.apply(inst, model_key)
	_ground_mesh_to_y(inst, pos.y, scale_f)
	var disable_shadow: bool = model_key.begins_with("terrain_") or model_key.begins_with("chicago_") or pos.length() > 28.0
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi != null:
			if disable_shadow:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 135.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(inst)
	return inst

func _ground_mesh_to_y(inst: Node3D, target_y: float, scale_f: float) -> void:
	if inst == null:
		return
	var min_y: float = INF
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi != null and mi.mesh != null:
			var aabb := mi.mesh.get_aabb()
			var local_min_y := (mi.position.y + aabb.position.y) * scale_f
			if local_min_y < min_y:
				min_y = local_min_y
	if min_y < INF and absf(min_y) > 0.05:
		inst.position.y = target_y - min_y

func _create_fallback_model(model_key: String) -> Node3D:
	# Create simple fallback models for mountain/hill terrain
	var mi = MeshInstance3D.new()
	var mat = StandardMaterial3D.new()
	mat.albedo_color = PROP_PALETTE.get(model_key, Palette.METAL_MID)
	mat.roughness = 0.72
	mat.normal_enabled = true
	mat.normal_texture = _get_world_normal_tex(0.06, 3.5)
	mat.normal_scale = 0.45
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mi.material_override = mat
	
	if model_key.begins_with("terrain_rolling_hill"):
		var box = BoxMesh.new()
		box.size = Vector3(8.0, 3.0, 8.0)
		mi.mesh = box
	elif model_key.begins_with("terrain_rolling_hills_chain"):
		var box = BoxMesh.new()
		box.size = Vector3(20.0, 3.0, 12.0)
		mi.mesh = box
	elif model_key.begins_with("terrain_mesa"):
		var box = BoxMesh.new()
		box.size = Vector3(12.0, 5.0, 8.0)
		mi.mesh = box
	elif model_key.begins_with("terrain_sand_dune"):
		var box = BoxMesh.new()
		box.size = Vector3(6.0, 2.5, 4.0)
		mi.mesh = box
	elif model_key.begins_with("terrain_coastal_cliff"):
		var box = BoxMesh.new()
		box.size = Vector3(15.0, 10.0, 8.0)
		mi.mesh = box
	elif model_key.begins_with("terrain_jagged_peak"):
		var box = BoxMesh.new()
		box.size = Vector3(10.0, 12.0, 10.0)
		mi.mesh = box
	elif model_key.begins_with("terrain_glacial_moraine"):
		var box = BoxMesh.new()
		box.size = Vector3(10.0, 3.0, 8.0)
		mi.mesh = box
	else:
		# Generic fallback
		var box = BoxMesh.new()
		box.size = Vector3(2.0, 2.0, 2.0)
		mi.mesh = box
	
	return mi

func add_breakable(
	obj_id: int,
	model_key: String,
	pos: Vector3,
	tier: int,
	hp: float,
	drop_id: String,
	min_amt: int,
	max_amt: int,
	col_size: Vector3 = Vector3(1.2, 1.2, 1.2),
	model_scale: float = 1.2,
	bonus_id: String = "",
	bonus_amt: int = 0,
	medkit_drop: bool = false
) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = tier
	b.max_health = hp
	b.drop_item_id = drop_id
	b.drop_amount_min = min_amt
	b.drop_amount_max = max_amt
	b.bonus_drop_item_id = bonus_id
	b.bonus_drop_amount = bonus_amt
	b.drops_medkit_on_break = medkit_drop
	b.position = pos
	
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = col_size
	col.shape = box_s
	col.position = Vector3(0, col_size.y * 0.5, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	var path: String = MODELS.get(model_key, "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			inst.scale = Vector3.ONE * model_scale
			_apply_prop_palette(inst, model_key)
			holder.add_child(inst)
	else:
		# Fallback for mountain/hill terrain models
		if model_key.begins_with("terrain_"):
			var inst = _create_fallback_model(model_key)
			if inst != null:
				inst.scale = Vector3.ONE * model_scale
				holder.add_child(inst)
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	
	add_child(b)
	return b

func _make_world_label(text: String, y_offset: float, color: Color) -> Label3D:
	var lbl = Label3D.new()
	lbl.text = text
	lbl.position = Vector3(0, y_offset, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 36
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.no_depth_test = true
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.visibility_range_end = 55.0
	return lbl

func add_crafting_bench(pos: Vector3, title: String) -> CraftingBench:
	var bench = CraftingBench.new()
	bench.name = "CraftingBench"
	bench.bench_title = title
	bench.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 2.6
	cyl.height = 2.0
	col.shape = cyl
	col.position = Vector3(0, 1.0, 0)
	bench.add_child(col)
	
	# Ground safety pad
	var pad = MeshInstance3D.new()
	var pmesh = CylinderMesh.new()
	pmesh.top_radius = 2.1
	pmesh.bottom_radius = 2.2
	pmesh.height = 0.12
	var pmat = StandardMaterial3D.new()
	pmat.albedo_color = Palette.BORDER
	pmesh.material = pmat
	pad.mesh = pmesh
	pad.position = Vector3(0, 0.06, 0)
	bench.add_child(pad)
	
	# Workbench table + anvil top
	var base_m = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(1.8, 0.9, 1.1)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.METAL_MID
	box.material = mat
	base_m.mesh = box
	base_m.position = Vector3(0, 0.45, 0)
	bench.add_child(base_m)
	
	var beacon = MeshInstance3D.new()
	var orb = SphereMesh.new()
	orb.radius = 0.28
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Palette.ACCENT
	bmat.emission_enabled = true
	bmat.emission = Palette.ACCENT
	bmat.emission_energy_multiplier = 0.85
	orb.material = bmat
	beacon.mesh = orb
	beacon.position = Vector3(0, 1.35, 0)
	bench.add_child(beacon)
	
	bench.add_child(_make_world_label("WORKBENCH\n[UPGRADE / REST]", 2.4, Palette.TEXT))
	add_child(bench)
	add_campfire(pos + Vector3(-1.8, 0.0, 0.85))
	return bench

func add_regional_npc(
	pos: Vector3,
	npc_id: String,
	display_name: String,
	role_title: String,
	region_id: int,
	quest_id: String,
	greeting_line: String,
	accent_color: Color = Palette.SUCCESS,
	give_item: String = "scrap_metal",
	give_cost: int = 6,
	receive_item: String = "medkit",
	receive_amount: int = 1
) -> RegionalNPC:
	var npc := RegionalNPC.new()
	npc.name = "RegionalNPC_%s" % npc_id
	npc.npc_id = npc_id
	npc.display_name = display_name
	npc.role_title = role_title
	npc.region_id = region_id
	npc.quest_id = quest_id
	npc.greeting_line = greeting_line
	npc.trade_give_item = give_item
	npc.trade_give_cost = give_cost
	npc.trade_receive_item = receive_item
	npc.trade_receive_amount = receive_amount
	npc.position = pos

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 3.2
	col.shape = sph
	npc.add_child(col)

	var npc_model := CharacterModelLoader.try_attach_glb(npc, "res://assets/models/custom/scavenger_character.glb")
	if npc_model.get("loaded", false):
		var mroot := npc_model.get("root") as Node3D
		if mroot != null:
			mroot.name = "NPCCharacterModel"
		CharacterModelLoader.play_anim(npc_model.get("anim_player") as AnimationPlayer, ["idle", "Idle"])
	else:
		var body_mi := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.36
		cap.height = 1.65
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = accent_color
		bmat.roughness = 0.65
		cap.material = bmat
		body_mi.mesh = cap
		body_mi.position = Vector3(0, 0.85, 0)
		npc.add_child(body_mi)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 0.9
	torus.rings = 16
	torus.ring_segments = 6
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = accent_color
	rmat.emission_enabled = true
	rmat.emission = accent_color
	rmat.emission_energy_multiplier = 0.75
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = rmat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0, 0.06, 0)
	npc.add_child(ring)

	npc.add_child(_make_world_label("%s\n[%s]" % [display_name.to_upper(), role_title.to_upper()], 2.35, accent_color))
	add_child(npc)
	return npc

func add_survivor_camp(center: Vector3, rot_y_deg: float = 0.0) -> void:
	var rad := deg_to_rad(rot_y_deg)
	var basis_y := Basis(Vector3.UP, rad)
	add_landmark("camp_tent", center + basis_y * Vector3(2.0, 0.0, 1.4), rot_y_deg - 25.0, 1.85)
	add_landmark("camp_tent_open", center + basis_y * Vector3(-2.1, 0.0, 1.6), rot_y_deg + 20.0, 1.75)
	add_landmark("camp_barrel_water", center + basis_y * Vector3(1.5, 0.0, -1.1), rot_y_deg, 1.45)
	add_landmark("camp_chest", center + basis_y * Vector3(-1.3, 0.0, -0.9), rot_y_deg + 15.0, 1.45)
	add_landmark("camp_workbench", center + basis_y * Vector3(0.3, 0.0, 2.2), rot_y_deg, 1.5)
	add_landmark("camp_firepit", center + basis_y * Vector3(-0.2, 0.0, 0.4), rot_y_deg, 1.45)

func add_transport_hub(pos: Vector3, target_region: int, title: String, beacon_color: Color) -> TransportHub:
	var hub = TransportHub.new()
	hub.name = "TransportHub_%d" % target_region
	hub.target_region = target_region
	hub.hub_title = title
	hub.position = pos
	hub.collision_layer = 4
	hub.collision_mask = 2
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 3.5
	cyl.height = 2.2
	col.shape = cyl
	col.position = Vector3(0, 1.1, 0)
	hub.add_child(col)
	
	var pad = MeshInstance3D.new()
	var pmesh = CylinderMesh.new()
	pmesh.top_radius = 2.8
	pmesh.bottom_radius = 3.1
	pmesh.height = 0.28
	var pmat = StandardMaterial3D.new()
	pmat.albedo_color = Palette.BORDER
	pmat.metallic = 0.3
	pmesh.material = pmat
	pad.mesh = pmesh
	pad.position = Vector3(0, 0.14, 0)
	hub.add_child(pad)
	
	var pillar = MeshInstance3D.new()
	var cmesh = CylinderMesh.new()
	cmesh.top_radius = 0.24
	cmesh.bottom_radius = 0.38
	cmesh.height = 3.4
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = beacon_color
	bmat.emission_enabled = true
	bmat.emission = beacon_color
	bmat.emission_energy_multiplier = 0.85
	cmesh.material = bmat
	pillar.mesh = cmesh
	pillar.position = Vector3(0, 1.7, 0)
	hub.add_child(pillar)
	
	hub.add_child(_make_world_label(title.to_upper(), 4.1, Palette.TEXT))
	var hub_splat = GaussianSplat4DScript.new()
	hub_splat.name = "HubSplatAura"
	hub_splat.position = Vector3(0.0, 3.5, 0.0)
	hub_splat.splat_size = 0.09
	hub_splat.populate_procedural_anomaly(36, 0.9, beacon_color)
	hub.add_child(hub_splat)
	add_child(hub)
	return hub


func add_gaussian_anomaly(pos: Vector3, count: int = 72, radius: float = 1.6, color: Color = Palette.INFO) -> MultiMeshInstance3D:
	var splat = GaussianSplat4DScript.new()
	splat.name = "GaussianAnomaly"
	splat.position = pos
	splat.splat_size = 0.11
	splat.populate_procedural_anomaly(count, radius, color)
	add_child(splat)
	return splat

static func _infer_enemy_type(e_name: String, is_boss: bool, is_ranged: bool, is_exploder: bool) -> int:
	var low: String = e_name.to_lower()
	if is_exploder or "exploder" in low or "sapper" in low or "bloater" in low:
		return EnemyUnit.EnemyType.BLOATER
	if is_ranged or "watcher" in low or "turret" in low or "spitter" in low or "ornament" in low:
		return EnemyUnit.EnemyType.SPITTER
	if is_boss:
		if "reactor" in low or "bean" in low or "skyway" in low or "hulk" in low:
			return EnemyUnit.EnemyType.HULK
		return EnemyUnit.EnemyType.TANK
	if "stalker" in low or ("facade" in low and not " b" in low):
		return EnemyUnit.EnemyType.STALKER
	if "bruiser" in low or "enforcer" in low or "reactor drone" in low or "charger" in low:
		return EnemyUnit.EnemyType.CHARGER
	if "reactor guard" in low:
		return EnemyUnit.EnemyType.HULK
	if "security bot b" in low or "facade guardian b" in low or "screamer" in low:
		return EnemyUnit.EnemyType.SCREAMER
	if "marauder" in low or "sentry b" in low or "relay" in low or "runner" in low:
		return EnemyUnit.EnemyType.RUNNER
	return EnemyUnit.EnemyType.SHAMBLER

func add_enemy(
	e_name: String,
	pos: Vector3,
	hp: float,
	speed: float,
	dmg: float,
	color: Color,
	drop_id: String,
	drop_amt: int,
	bonus_id: String = "",
	bonus_amt: int = 0,
	is_boss: bool = false,
	is_ranged: bool = false,
	is_exploder: bool = false,
	enemy_type: int = -1
) -> EnemyUnit:
	var e = EnemyUnit.new()
	e.name = e_name.replace(" ", "_")
	e.enemy_name = e_name
	e.enemy_type = enemy_type if enemy_type >= 0 else _infer_enemy_type(e_name, is_boss, is_ranged, is_exploder)
	e.max_health = hp
	e.move_speed = speed
	e.attack_damage = dmg
	e.drop_item_id = drop_id
	e.drop_amount = drop_amt
	e.bonus_drop_item_id = bonus_id
	e.bonus_drop_amount = bonus_amt
	e.is_boss = is_boss
	e.is_ranged = is_ranged
	e.is_exploder = is_exploder
	e.position = pos
	if is_boss:
		e.scale = Vector3(1.28, 1.28, 1.28)
	
	var col = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.48
	cap.height = 1.5
	col.shape = cap
	col.position = Vector3(0, 0.75, 0)
	e.add_child(col)
	
	# Stylized multi-part Scrap Bot chassis + glowing visor
	var body_root = MeshInstance3D.new()
	body_root.name = "MeshInstance3D"
	var hull = BoxMesh.new()
	hull.size = Vector3(0.95, 0.85, 0.85)
	var hull_mat = StandardMaterial3D.new()
	hull_mat.albedo_color = color.darkened(0.25)
	hull_mat.metallic = 0.5
	hull_mat.roughness = 0.45
	hull.material = hull_mat
	body_root.mesh = hull
	body_root.position = Vector3(0, 0.95, 0)
	e.add_child(body_root)
	
	var visor = MeshInstance3D.new()
	var vmesh = BoxMesh.new()
	vmesh.size = Vector3(0.72, 0.22, 0.14)
	var vmat = StandardMaterial3D.new()
	vmat.albedo_color = color.lightened(0.3)
	vmat.emission_enabled = true
	vmat.emission = color
	vmat.emission_energy_multiplier = 0.85
	vmesh.material = vmat
	visor.mesh = vmesh
	visor.position = Vector3(0, 0.15, 0.42)
	body_root.add_child(visor)
	
	# Legs
	for x_off in [-0.28, 0.28]:
		var leg = MeshInstance3D.new()
		var lmesh = CylinderMesh.new()
		lmesh.top_radius = 0.12
		lmesh.bottom_radius = 0.14
		lmesh.height = 0.55
		lmesh.material = hull_mat
		leg.mesh = lmesh
		leg.position = Vector3(x_off, -0.62, 0)
		body_root.add_child(leg)
	
	# Distinct 3D Archetype Silhouettes
	if is_exploder:
		var drum = MeshInstance3D.new()
		var dmesh = CylinderMesh.new()
		dmesh.top_radius = 0.26
		dmesh.bottom_radius = 0.26
		dmesh.height = 0.62
		var dmat = StandardMaterial3D.new()
		dmat.albedo_color = Palette.PRIMARY
		dmat.emission_enabled = true
		dmat.emission = Palette.PRIMARY
		dmat.emission_energy_multiplier = 0.85
		dmesh.material = dmat
		drum.mesh = dmesh
		drum.position = Vector3(0, 0.15, -0.45)
		body_root.add_child(drum)
	if is_ranged:
		for sx in [-0.56, 0.56]:
			var wing = MeshInstance3D.new()
			var wmesh = BoxMesh.new()
			wmesh.size = Vector3(0.20, 0.52, 0.45)
			wmesh.material = hull_mat
			wing.mesh = wmesh
			wing.position = Vector3(sx, 0.12, -0.08)
			body_root.add_child(wing)
	if is_boss:
		for px in [-0.62, 0.62]:
			var pauldron = MeshInstance3D.new()
			var pmesh = BoxMesh.new()
			pmesh.size = Vector3(0.32, 0.36, 0.65)
			pmesh.material = vmat
			pauldron.mesh = pmesh
			pauldron.position = Vector3(px, 0.40, 0.0)
			body_root.add_child(pauldron)
	
	add_child(e)
	return e

func add_link_tower(pos: Vector3, region_id: int, title: String) -> LinkTower:
	var tower = LinkTower.new()
	tower.name = "LinkTower"
	tower.region_id = region_id
	tower.tower_name = title
	tower.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 2.8
	cyl.height = 2.4
	col.shape = cyl
	col.position = Vector3(0, 1.2, 0)
	tower.add_child(col)
	
	# Steel antenna spire
	var spire = MeshInstance3D.new()
	var smesh = CylinderMesh.new()
	smesh.top_radius = 0.14
	smesh.bottom_radius = 0.45
	smesh.height = 4.6
	var smat = StandardMaterial3D.new()
	smat.albedo_color = Palette.BORDER
	smat.metallic = 0.65
	smat.roughness = 0.38
	smat.normal_enabled = true
	smat.normal_texture = _get_world_normal_tex(0.1, 2.8)
	smat.normal_scale = 0.35
	smat.uv1_triplanar = true
	smat.uv1_world_triplanar = true
	smesh.material = smat
	spire.mesh = smesh
	spire.visibility_range_end = 135.0
	spire.position = Vector3(0, 2.3, 0)
	tower.add_child(spire)
	
	# Signal orb beacon
	var orb = MeshInstance3D.new()
	var omesh = SphereMesh.new()
	omesh.radius = 0.42
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Palette.DANGER
	bmat.emission_enabled = true
	bmat.emission = Palette.DANGER
	bmat.emission_energy_multiplier = 0.85
	omesh.material = bmat
	orb.mesh = omesh
	orb.position = Vector3(0, 4.8, 0)
	tower.add_child(orb)
	
	var lbl = _make_world_label(title.to_upper(), 5.8, Palette.TEXT)
	tower.add_child(lbl)
	
	var light = OmniLight3D.new()
	light.name = "OmniLight3D"
	light.light_color = Palette.DANGER
	light.light_energy = 0.85
	light.omni_range = 4.5
	light.omni_attenuation = 1.3
	light.shadow_enabled = false
	light.position = Vector3(0, 4.8, 0)
	tower.add_child(light)
	
	tower.setup_visual_refs(bmat, lbl, light)
	
	add_child(tower)
	return tower

var arena_bounds: Rect2 = Rect2()

func add_perimeter_walls(half_w: float, half_d: float, center_z: float, wall_color: Color, height: float = 1.6) -> void:
	arena_bounds = Rect2(-half_w + 0.9, center_z - half_d + 0.9, max(2.0, (half_w - 0.9) * 2.0), max(2.0, (half_d - 0.9) * 2.0))
	var mat = StandardMaterial3D.new()
	mat.albedo_color = wall_color
	mat.roughness = 0.85
	mat.metallic = 0.2
	mat.normal_enabled = true
	mat.normal_texture = _get_world_normal_tex(0.06, 3.6)
	mat.normal_scale = 0.45
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	
	var segments = [
		{"pos": Vector3(0, height * 0.5, center_z - half_d), "size": Vector3(half_w * 2.0, height, 0.8)},
		{"pos": Vector3(0, height * 0.5, center_z + half_d), "size": Vector3(half_w * 2.0, height, 0.8)},
		{"pos": Vector3(-half_w, height * 0.5, center_z), "size": Vector3(0.8, height, half_d * 2.0)},
		{"pos": Vector3(half_w, height * 0.5, center_z), "size": Vector3(0.8, height, half_d * 2.0)}
	]
	for seg in segments:
		var body = StaticBody3D.new()
		body.position = seg["pos"]
		var col = CollisionShape3D.new()
		var bs = BoxShape3D.new()
		var seg_sz: Vector3 = seg["size"]
		bs.size = Vector3(seg_sz.x + 1.6, max(seg_sz.y, 3.6), seg_sz.z + 1.6)
		col.shape = bs
		body.add_child(col)
		var mi = MeshInstance3D.new()
		var bm = BoxMesh.new()
		bm.size = seg["size"]
		bm.material = mat
		mi.mesh = bm
		mi.visibility_range_end = 140.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		body.add_child(mi)
		add_child(body)
	var pilaster_positions: Array[Vector3] = []
	var px: float = -half_w
	while px <= half_w:
		pilaster_positions.append(Vector3(px, (height + 0.25) * 0.5, center_z - half_d))
		pilaster_positions.append(Vector3(px, (height + 0.25) * 0.5, center_z + half_d))
		px += 8.0
	var pz: float = center_z - half_d + 8.0
	while pz <= center_z + half_d - 8.0:
		pilaster_positions.append(Vector3(-half_w, (height + 0.25) * 0.5, pz))
		pilaster_positions.append(Vector3(half_w, (height + 0.25) * 0.5, pz))
		pz += 8.0
	if not pilaster_positions.is_empty():
		var p_mat := StandardMaterial3D.new()
		p_mat.albedo_color = wall_color.darkened(0.18)
		p_mat.metallic = 0.35
		p_mat.roughness = 0.65
		preload("res://scripts/world/WorldBatcher.gd").spawn_box_multimesh(self, Vector3(1.05, height + 0.25, 1.05), p_mat, pilaster_positions, 140.0)

func add_medkit(pos: Vector3) -> void:
	LootPickup.spawn_loot(self, Vector3(pos.x, 0.55, pos.z), "medkit", 1)

func add_scrap_pile(pos: Vector3, drop_id: String = "scrap_metal") -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "ScrapPile"
	b.hardness_tier = 1
	b.max_health = 18.0
	b.drop_item_id = drop_id
	b.drop_amount_min = 2
	b.drop_amount_max = 3
	b.regrow_on_hop = true
	b.position = pos
	
	var col = CollisionShape3D.new()
	var bs = BoxShape3D.new()
	bs.size = Vector3(1.1, 0.7, 1.1)
	col.shape = bs
	col.position = Vector3(0, 0.35, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	var mi = MeshInstance3D.new()
	var pm = PrismMesh.new()
	pm.size = Vector3(1.0, 0.6, 1.0)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.METAL_MID
	mat.roughness = 0.85
	pm.material = mat
	mi.mesh = pm
	mi.position = Vector3(0, 0.3, 0)
	holder.add_child(mi)
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	
	add_child(b)
	return b

func add_poi(poi_id: String, pos: Vector3, title: String, reward_id: String, reward_amt: int) -> PointOfInterest:
	var poi = PointOfInterest.new()
	poi.name = "POI_%s" % poi_id
	poi.poi_id = poi_id
	poi.poi_title = title
	poi.reward_item_id = reward_id
	poi.reward_amount = reward_amt
	poi.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 2.4
	cyl.height = 2.0
	col.shape = cyl
	col.position = Vector3(0, 1.0, 0)
	poi.add_child(col)
	
	var lockbox = MeshInstance3D.new()
	var lb_mesh = BoxMesh.new()
	lb_mesh.size = Vector3(1.1, 0.65, 0.85)
	var lb_mat = StandardMaterial3D.new()
	lb_mat.albedo_color = Palette.SURFACE_RAISED
	lb_mat.metallic = 0.55
	lb_mat.roughness = 0.4
	lb_mesh.material = lb_mat
	lockbox.mesh = lb_mesh
	lockbox.position = Vector3(0, 0.32, 0)
	poi.add_child(lockbox)
	
	var mast = MeshInstance3D.new()
	var mm = CylinderMesh.new()
	mm.top_radius = 0.04
	mm.bottom_radius = 0.05
	mm.height = 0.85
	mm.material = lb_mat
	mast.mesh = mm
	mast.position = Vector3(0.32, 1.0, -0.22)
	poi.add_child(mast)
	
	var orb = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radius = 0.22
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.ACCENT
	mat.emission_enabled = true
	mat.emission = Palette.ACCENT
	mat.emission_energy_multiplier = 0.85
	sm.material = mat
	orb.mesh = sm
	orb.position = Vector3(0.32, 1.50, -0.22)
	poi.add_child(orb)
	poi.set_beacon(orb)
	
	add_child(poi)
	return poi

func add_landmark_zone(poi_id: String, pos: Vector3, title: String, reward_id: String, reward_amt: int, radius: float = 4.2) -> PointOfInterest:
	var poi = PointOfInterest.new()
	poi.name = "LandmarkZone_%s" % poi_id
	poi.poi_id = poi_id
	poi.poi_title = title
	poi.reward_item_id = reward_id
	poi.reward_amount = reward_amt
	poi.position = pos
	poi.add_to_group("landmark_zone")

	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = 2.4
	col.shape = cyl
	col.position = Vector3(0, 1.2, 0)
	poi.add_child(col)

	var ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = max(radius * 0.48, 1.4)
	torus.outer_radius = max(radius * 0.56, 1.65)
	torus.rings = 20
	torus.ring_segments = 6
	var rmat = StandardMaterial3D.new()
	rmat.albedo_color = Palette.ACCENT
	rmat.emission_enabled = true
	rmat.emission = Palette.ACCENT
	rmat.emission_energy_multiplier = 0.85
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = rmat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0, 0.08, 0)
	poi.add_child(ring)
	poi.set_beacon(ring)

	poi.add_child(_make_world_label("LANDMARK\n%s" % title.to_upper(), 2.6, Palette.ACCENT))
	add_child(poi)
	return poi

func set_region_atmosphere(sky_top: Color, horizon: Color, fog_color: Color, fog_density: float = 0.005) -> WorldEnvironment:
	# Prefer the scene host's single WorldEnvironment so active WorldEnvironments never collide
	var existing := find_child("PostProcessing", false, false) as WorldEnvironment
	var host_we: WorldEnvironment = null
	if is_inside_tree() and get_tree() != null:
		host_we = get_tree().get_first_node_in_group("host_world_environment") as WorldEnvironment
	var we: WorldEnvironment = null
	if host_we != null and is_instance_valid(host_we):
		if existing != null and existing != host_we:
			existing.queue_free()
		we = host_we
	else:
		we = existing if existing != null else WorldEnvironment.new()
		we.name = "RegionAtmosphere"
	var env: Environment = we.environment if we.environment != null else Environment.new()
	var sky: Sky = env.sky if env.sky != null else Sky.new()
	var mat: ProceduralSkyMaterial = sky.sky_material as ProceduralSkyMaterial
	if mat == null:
		mat = ProceduralSkyMaterial.new()
	mat.sky_top_color = sky_top
	mat.sky_horizon_color = horizon
	mat.ground_bottom_color = sky_top.darkened(0.25)
	mat.ground_horizon_color = horizon
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.65
	env.ambient_light_color = horizon.lerp(Palette.METAL_MID, 0.5)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_hdr_threshold = 0.88
	env.fog_enabled = true
	env.fog_light_color = fog_color
	env.fog_density = min(fog_density, 0.0055)
	env.set_meta("base_ambient_energy", 0.9)
	env.set_meta("base_fog_color", fog_color)
	env.set_meta("base_fog_density", env.fog_density)
	we.environment = env
	if we.get_parent() == null:
		add_child(we)
	return we

func add_explosive_barrel(obj_id: int, pos: Vector3) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "ExplosiveBarrel_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = 1
	b.max_health = 25.0
	b.drop_item_id = "scrap_metal"
	b.drop_amount_min = 1
	b.drop_amount_max = 2
	b.explosive_on_break = true
	b.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = 1.3
	col.shape = cyl
	col.position = Vector3(0, 0.65, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.45
	cm.height = 1.2
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.DANGER
	mat.roughness = 0.45
	mat.metallic = 0.35
	cm.material = mat
	mi.mesh = cm
	mi.position = Vector3(0, 0.6, 0)
	holder.add_child(mi)
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	
	add_child(b)
	return b

func add_ambient_particles(color: Color, speed: float = 0.8) -> CPUParticles3D:
	var p = CPUParticles3D.new()
	p.name = "AmbientParticles"
	p.add_to_group("ambient_particles")
	p.position = Vector3(0, 3.2, -3.0)
	p.amount = 28
	p.lifetime = 4.5
	p.preprocess = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(22.0, 2.2, 22.0)
	p.gravity = Vector3(0.15, -0.12, 0.08)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.10, 0.10, 0.10)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.85
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	p.mesh = mesh
	
	add_child(p)
	return p

static func apply_weather_to_particles(tree: SceneTree, weather: String) -> void:
	if tree == null:
		return
	var nodes = tree.get_nodes_in_group("ambient_particles")
	for n in nodes:
		if is_instance_valid(n) and n is CPUParticles3D:
			var p = n as CPUParticles3D
			var target_color: Color = Palette.TEXT_MUTED
			var target_grav: Vector3 = Vector3(0.15, -0.12, 0.08)
			var target_speed: float = 0.8
			var target_amount: int = 28
			match weather:
				"DUST_STORM":
					target_color = Palette.WARNING
					target_grav = Vector3(0.6, -0.25, 0.4)
					target_speed = 1.8
					target_amount = 48
				"HIGH_TIDE":
					target_color = Palette.INFO
					target_grav = Vector3(0.1, -0.6, 0.1)
					target_speed = 2.4
					target_amount = 50
				"RAD_FLARE":
					target_color = Palette.DANGER
					target_grav = Vector3(0.05, 0.35, 0.05)
					target_speed = 1.2
					target_amount = 40
				"WIND_SHEAR":
					target_color = Palette.SECONDARY
					target_grav = Vector3(1.1, -0.35, -0.25)
					target_speed = 2.6
					target_amount = 48
				_:
					target_color = Palette.TEXT_MUTED
					target_grav = Vector3(0.15, -0.12, 0.08)
					target_speed = 0.8
					target_amount = 28
			
			p.gravity = target_grav
			p.initial_velocity_min = target_speed * 0.4
			p.initial_velocity_max = target_speed
			p.amount = target_amount
			if p.mesh != null and p.mesh.material is StandardMaterial3D:
				var mat = p.mesh.material as StandardMaterial3D
				mat.albedo_color = target_color
				mat.emission = target_color

func add_campfire(pos: Vector3) -> Node3D:
	var cf: Node3D = Node3D.new()
	cf.name = "Campfire"
	cf.position = pos
	var log_mat: StandardMaterial3D = StandardMaterial3D.new()
	log_mat.albedo_color = Palette.BORDER
	log_mat.roughness = 0.9
	for rot_y in [-0.6, 0.6]:
		var lg: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.10
		cm.bottom_radius = 0.12
		cm.height = 0.95
		cm.material = log_mat
		lg.mesh = cm
		lg.rotation_degrees = Vector3(78, rad_to_deg(rot_y), 0)
		lg.position = Vector3(0, 0.14, 0)
		cf.add_child(lg)
	var ember: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.24
	var emat: StandardMaterial3D = StandardMaterial3D.new()
	emat.albedo_color = Palette.WARNING
	emat.emission_enabled = true
	emat.emission = Palette.WARNING
	emat.emission_energy_multiplier = 0.85
	sm.material = emat
	ember.mesh = sm
	ember.position = Vector3(0, 0.22, 0)
	cf.add_child(ember)
	
	var light = OmniLight3D.new()
	light.name = "OmniLight3D"
	light.light_color = Palette.WARNING
	light.light_energy = 0.90
	light.omni_range = 3.8
	light.omni_attenuation = 1.5
	light.shadow_enabled = false
	light.position = Vector3(0, 0.45, 0)
	cf.add_child(light)
	
	add_child(cf)
	return cf

func add_boulder(pos: Vector3, scale_f: float = 1.4, col: Color = Palette.BORDER) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	var cs: CollisionShape3D = CollisionShape3D.new()
	var ss: SphereShape3D = SphereShape3D.new()
	ss.radius = 0.75 * scale_f
	cs.shape = ss
	cs.position = Vector3(0, 0.5 * scale_f, 0)
	body.add_child(cs)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sp: SphereMesh = SphereMesh.new()
	sp.radius = 0.8 * scale_f
	sp.height = 1.15 * scale_f
	sp.radial_segments = 7
	sp.rings = 4
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.92
	sp.material = mat
	mi.mesh = sp
	mi.position = Vector3(0, 0.45 * scale_f, 0)
	body.add_child(mi)
	add_child(body)
	return body

func add_jersey_barrier(pos: Vector3, rot_y_deg: float = 0.0) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	var cs: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(2.8, 0.95, 0.65)
	cs.shape = bs
	cs.position = Vector3(0, 0.47, 0)
	body.add_child(cs)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(2.8, 0.95, 0.65)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Palette.METAL_MID
	mat.roughness = 0.88
	bm.material = mat
	mi.mesh = bm
	mi.position = Vector3(0, 0.47, 0)
	body.add_child(mi)
	add_child(body)
	return body

func add_crystal_cluster(pos: Vector3, col: Color = Palette.INFO) -> Node3D:
	var root_n: Node3D = Node3D.new()
	root_n.position = pos
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.albedo_color = col
	cmat.emission_enabled = true
	cmat.emission = col
	cmat.emission_energy_multiplier = 0.85
	cmat.roughness = 0.25
	for i in range(3):
		var spike: MeshInstance3D = MeshInstance3D.new()
		var pm: CylinderMesh = CylinderMesh.new()
		pm.top_radius = 0.02
		pm.bottom_radius = 0.24
		pm.height = 1.3 + float(i) * 0.35
		pm.material = cmat
		spike.mesh = pm
		spike.position = Vector3((float(i) - 1.0) * 0.32, 0.65, 0.0)
		spike.rotation_degrees.z = (float(i) - 1.0) * 16.0
		root_n.add_child(spike)
	add_child(root_n)
	return root_n

func add_zone_sign(pos: Vector3, title: String, col: Color = Palette.ACCENT) -> Node3D:
	var s: Node3D = Node3D.new()
	s.position = pos
	var post: MeshInstance3D = MeshInstance3D.new()
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.08
	pm.height = 2.0
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Palette.BORDER
	pm.material = pmat
	post.mesh = pm
	post.position = Vector3(0, 1.0, 0)
	s.add_child(post)
	s.add_child(_make_world_label(title.to_upper(), 2.35, col))
	add_child(s)
	return s

func add_pier_timber_piling(pos: Vector3, height: float = 3.8) -> Node3D:
	var root_p = Node3D.new()
	root_p.name = "PierTimberPiling"
	root_p.position = pos
	
	var mi = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.26
	cyl.height = height
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.BORDER
	mat.roughness = 0.85
	cyl.material = mat
	mi.mesh = cyl
	mi.position = Vector3(0, height * 0.5, 0)
	root_p.add_child(mi)
	
	# Metal collar bracket
	var collar = MeshInstance3D.new()
	var collar_mesh = CylinderMesh.new()
	collar_mesh.top_radius = 0.28
	collar_mesh.bottom_radius = 0.28
	collar_mesh.height = 0.22
	var collar_mat = StandardMaterial3D.new()
	collar_mat.albedo_color = Palette.METAL_MID
	collar_mat.metallic = 0.75
	collar_mesh.material = collar_mat
	collar.mesh = collar_mesh
	collar.position = Vector3(0, height * 0.75, 0)
	root_p.add_child(collar)
	
	add_child(root_p)
	return root_p

func add_beach_umbrella(pos: Vector3, rot_y_deg: float = 0.0, canopy_col: Color = Palette.ACCENT) -> Node3D:
	var root_u = Node3D.new()
	root_u.name = "BeachUmbrella"
	root_u.position = pos
	root_u.rotation_degrees.y = rot_y_deg
	
	# Slender metal pole
	var pole = MeshInstance3D.new()
	var pole_mesh = CylinderMesh.new()
	pole_mesh.top_radius = 0.03
	pole_mesh.bottom_radius = 0.03
	pole_mesh.height = 2.4
	var pole_mat = StandardMaterial3D.new()
	pole_mat.albedo_color = Palette.METAL_MID
	pole_mat.metallic = 0.65
	pole_mesh.material = pole_mat
	pole.mesh = pole_mesh
	pole.position = Vector3(0, 1.2, 0)
	root_u.add_child(pole)
	
	# Slanted canopy cone
	var canopy = MeshInstance3D.new()
	var cone = CylinderMesh.new()
	cone.top_radius = 0.04
	cone.bottom_radius = 1.6
	cone.height = 0.65
	var cmat = StandardMaterial3D.new()
	cmat.albedo_color = canopy_col
	cmat.roughness = 0.8
	cone.material = cmat
	canopy.mesh = cone
	canopy.position = Vector3(0, 2.3, 0)
	canopy.rotation_degrees.z = 8.0
	root_u.add_child(canopy)
	
	add_child(root_u)
	return root_u

func add_surfboard(pos: Vector3, rot_y_deg: float = 0.0, board_col: Color = Palette.PRIMARY) -> Node3D:
	var root_s = Node3D.new()
	root_s.name = "Surfboard"
	root_s.position = pos
	root_s.rotation_degrees.y = rot_y_deg
	root_s.rotation_degrees.z = 12.0  # Leaning against scenery
	
	var board = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.38, 1.9, 0.07)
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = board_col
	bmat.roughness = 0.35
	box.material = bmat
	board.mesh = box
	board.position = Vector3(0, 0.95, 0)
	root_s.add_child(board)
	
	# Accent center stripe
	var stripe = MeshInstance3D.new()
	var sbox = BoxMesh.new()
	sbox.size = Vector3(0.08, 1.92, 0.08)
	var smat = StandardMaterial3D.new()
	smat.albedo_color = Palette.SECONDARY
	sbox.material = smat
	stripe.mesh = sbox
	stripe.position = Vector3(0, 0.95, 0)
	root_s.add_child(stripe)
	
	add_child(root_s)
	return root_s

const COASTAL_PROPS := preload("res://scripts/world/WorldCoastalProps.gd")

func add_breakable_surfboard(obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, board_col: Color = Palette.PRIMARY) -> BreakableObject:
	return COASTAL_PROPS.add_surfboard(self, obj_id, pos, rot_y_deg, board_col)

func add_breakable_beach_umbrella(obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, canopy_col: Color = Palette.ACCENT) -> BreakableObject:
	return COASTAL_PROPS.add_beach_umbrella(self, obj_id, pos, rot_y_deg, canopy_col)

func add_breakable_pier_piling(obj_id: int, pos: Vector3, height: float = 3.8) -> BreakableObject:
	return COASTAL_PROPS.add_pier_piling(self, obj_id, pos, height)

func add_coastal_boulevard(pos: Vector3, length: float = 38.0, width: float = 6.4) -> Node3D:
	var root_b = Node3D.new()
	root_b.name = "CoastalBoulevard"
	root_b.position = pos
	
	# 1. Main dark asphalt roadbed
	var road_mi = MeshInstance3D.new()
	var road_mesh = BoxMesh.new()
	road_mesh.size = Vector3(width, 0.04, length)
	var road_mat = StandardMaterial3D.new()
	road_mat.albedo_color = Palette.SURFACE
	road_mat.roughness = 0.92
	road_mesh.material = road_mat
	road_mi.mesh = road_mesh
	road_mi.position = Vector3(0, 0.02, 0)
	root_b.add_child(road_mi)
	
	# 2. Yellow dashed center lane markings (batched MultiMesh)
	var stripe_mat = StandardMaterial3D.new()
	stripe_mat.albedo_color = Palette.ACCENT
	var stripe_positions: Array[Vector3] = []
	var z_step: float = 3.6
	var z_pos: float = -length * 0.45
	while z_pos <= length * 0.45:
		stripe_positions.append(Vector3(0, 0.045, z_pos))
		z_pos += z_step
	WorldBatcher.spawn_box_multimesh(root_b, Vector3(0.22, 0.02, 1.8), stripe_mat, stripe_positions, 95.0)
	
	# 3. Solid white shoulder lane boundaries
	var shoulder_mat = StandardMaterial3D.new()
	shoulder_mat.albedo_color = Palette.BORDER
	var shoulder_mesh = BoxMesh.new()
	shoulder_mesh.size = Vector3(0.14, 0.02, length)
	shoulder_mesh.material = shoulder_mat
	
	var left_shoulder = MeshInstance3D.new()
	left_shoulder.mesh = shoulder_mesh
	left_shoulder.position = Vector3(-width * 0.46, 0.045, 0)
	root_b.add_child(left_shoulder)
	
	var right_shoulder = MeshInstance3D.new()
	right_shoulder.mesh = shoulder_mesh
	right_shoulder.position = Vector3(width * 0.46, 0.045, 0)
	root_b.add_child(right_shoulder)
	
	# 4. Drainage storm grates along curb line
	var grate_mesh = BoxMesh.new()
	grate_mesh.size = Vector3(0.5, 0.02, 1.1)
	var grate_mat = StandardMaterial3D.new()
	grate_mat.albedo_color = Palette.METAL_MID
	grate_mat.metallic = 0.75
	grate_mat.roughness = 0.5
	grate_mesh.material = grate_mat
	
	var grate_left = MeshInstance3D.new()
	grate_left.mesh = grate_mesh
	grate_left.position = Vector3(-width * 0.44, 0.046, -length * 0.25)
	root_b.add_child(grate_left)
	
	var grate_right = MeshInstance3D.new()
	grate_right.mesh = grate_mesh
	grate_right.position = Vector3(width * 0.44, 0.046, length * 0.25)
	root_b.add_child(grate_right)
	
	add_child(root_b)
	return root_b

func add_coastal_palm_tree(pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> Node3D:
	return add_landmark("palm_tree", pos, rot_y, scale_f)

func add_breakable_palm_tree(obj_id: int, pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> BreakableObject:
	var b = add_breakable(
		obj_id,
		"palm_tree",
		pos,
		HardnessData.Tier.SOFT_METAL,
		75.0,
		"scrap_wood",
		2,
		4,
		Vector3(1.2, 5.8, 1.2) * scale_f,
		scale_f,
		"scrap_resin",
		2
	)
	if b != null:
		var model = b.get_node_or_null("Model")
		if model != null:
			model.rotation_degrees.y = rot_y
	return b

func add_coastal_lifeguard_tower(pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> Node3D:
	return add_landmark("lifeguard_tower", pos, rot_y, scale_f)

func add_breakable_lifeguard_tower(obj_id: int, pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> BreakableObject:
	var b = add_breakable(
		obj_id,
		"lifeguard_tower",
		pos,
		HardnessData.Tier.HEAVY_WOOD,
		160.0,
		"scrap_wood",
		4,
		6,
		Vector3(2.6, 4.8, 2.4) * scale_f,
		scale_f,
		"scrap_cloth",
		2
	)
	if b != null:
		var model = b.get_node_or_null("Model")
		if model != null:
			model.rotation_degrees.y = rot_y
	return b

func _apply_palette_shader(root_node: Node) -> void:
	var palette_shader = load("res://assets/shaders/palette_surface.gdshader")
	var palette_texture = load("res://assets/textures/coastal_palette.png")
	if palette_shader == null or palette_texture == null:
		return
	var mat = ShaderMaterial.new()
	mat.shader = palette_shader
	mat.set_shader_parameter("palette_texture", palette_texture)
	mat.set_shader_parameter("roughness_override", 0.6)
	mat.set_shader_parameter("metallic_override", 0.0)
	for child in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi = child as MeshInstance3D
		if mi != null:
			mi.material_override = mat

const WORLD_ATMOSPHERE := preload("res://scripts/world/WorldAtmosphere.gd")

func setup_post_processing() -> WorldEnvironment:
	var we: WorldEnvironment = WORLD_ATMOSPHERE.setup_post_processing(self)
	_bind_base_turrets()
	return we

func _setup_weather_particles(reg_id: int) -> void:
	WORLD_ATMOSPHERE.setup_weather_particles(self, reg_id)

const BASE_STRUCTURES := preload("res://scripts/world/WorldBaseStructures.gd")

func _spawn_base_structure_mesh(sid: String, gpos: Vector3, turret_script: Script) -> void:
	BASE_STRUCTURES.spawn_mesh(self, sid, gpos, turret_script)

func _bind_base_turrets() -> void:
	BASE_STRUCTURES.bind_region(self)

const WORLD_SHADERS := preload("res://scripts/world/WorldShaderLibrary.gd")

func _apply_chicago_shader(root_node: Node, model_key: String) -> void:
	WORLD_SHADERS.apply(root_node, model_key)

func add_cloud_gate(pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var root = Node3D.new()
	root.name = "CloudGate"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.scale = Vector3.ONE * scale_f
	
	var path = MODELS.get("cloud_gate", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_chicago_shader(inst, "cloud_gate")
			root.add_child(inst)
			add_child(root)
			return root
	
	# Fallback: simple ovoid
	var mi = MeshInstance3D.new()
	var sph = SphereMesh.new()
	sph.radius = 3.2 * scale_f
	sph.height = 4.8 * scale_f
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.85, 0.88)
	mat.metallic = 1.0
	mat.roughness = 0.02
	sph.material = mat
	mi.mesh = sph
	mi.position = Vector3(0, 2.4 * scale_f, 0)
	root.add_child(mi)
	
	add_child(root)
	return root

func _try_mount_chicago_hd(root: Node3D, hd_key: String, legacy_key: String, scale_f: float) -> bool:
	var use_key: String = hd_key if (MODELS.has(hd_key) and ResourceLoader.exists(MODELS[hd_key])) else legacy_key
	var path: String = MODELS.get(use_key, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return false
	var packed = load(path) as PackedScene
	if packed == null:
		return false
	var inst = packed.instantiate() as Node3D
	if inst == null:
		return false
	if use_key == hd_key:
		root.scale = Vector3.ONE * (scale_f * 0.62)
	_apply_chicago_shader(inst, use_key)
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi != null:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 160.0
	root.add_child(inst)
	add_child(root)
	return true

func add_willis_tower(pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var root = Node3D.new()
	root.name = "WillisTower"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.scale = Vector3.ONE * scale_f
	
	if _try_mount_chicago_hd(root, "chicago_willis_tower", "willis_tower", scale_f):
		return root
	
	# Fallback procedural
	var sections = [
		[20.0, 6.9, 6.9, 40.0],
		[65.0, 5.2, 5.2, 30.0],
		[97.0, 3.8, 3.8, 24.0],
		[123.0, 2.8, 2.8, 20.0],
	]
	for sec in sections:
		var cz: float = sec[0]
		var sx: float = sec[1]
		var sy: float = sec[2]
		var h: float = sec[3]
		var box = MeshInstance3D.new()
		var bmesh = BoxMesh.new()
		bmesh.size = Vector3(sx, sy, h) * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.11, 0.13)
		mat.metallic = 0.85
		mat.roughness = 0.15
		bmesh.material = mat
		box.mesh = bmesh
		box.position = Vector3(0, cz * scale_f, 0)
		root.add_child(box)
	
	# Twin antennas
	for ax in [-0.8, 0.8]:
		var ant = MeshInstance3D.new()
		var cyl = CylinderMesh.new()
		cyl.top_radius = 0.05 * scale_f
		cyl.bottom_radius = 0.15 * scale_f
		cyl.height = 30.0 * scale_f
		var amat = StandardMaterial3D.new()
		amat.albedo_color = Color(1.0, 0.2, 0.2)
		amat.emission_enabled = true
		amat.emission = Color(1.0, 0.2, 0.2)
		amat.emission_energy_multiplier = 0.8
		cyl.material = amat
		ant.mesh = cyl
		ant.position = Vector3(ax * scale_f, 145.0 * scale_f + 15.0 * scale_f, 0)
		root.add_child(ant)
	
	root.scale = Vector3.ONE * scale_f
	add_child(root)
	return root

func add_trump_tower(pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var root = Node3D.new()
	root.name = "TrumpTower"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.scale = Vector3.ONE * scale_f
	
	if _try_mount_chicago_hd(root, "chicago_trump_tower", "trump_tower", scale_f):
		return root
	
	# Fallback
	var box = MeshInstance3D.new()
	var bmesh = BoxMesh.new()
	bmesh.size = Vector3(3.5, 3.5, 110.0) * scale_f
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.04, 0.1, 0.18)
	mat.metallic = 0.8
	mat.roughness = 0.15
	bmesh.material = mat
	box.mesh = bmesh
	box.position = Vector3(0, 55.0 * scale_f, 0)
	root.add_child(box)
	
	add_child(root)
	return root

func add_aon_center(pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var root = Node3D.new()
	root.name = "AonCenter"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.scale = Vector3.ONE * scale_f
	
	if _try_mount_chicago_hd(root, "chicago_aon_center", "aon_center", scale_f):
		return root
	
	# Fallback
	for i in range(3):
		var box = MeshInstance3D.new()
		var bmesh = BoxMesh.new()
		bmesh.size = Vector3(3.0, 3.0, 90.0) * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.23, 0.24, 0.26)
		mat.metallic = 0.7
		mat.roughness = 0.2
		bmesh.material = mat
		box.mesh = bmesh
		box.position = Vector3(0, (45.0 + i * 90.0) * scale_f, 0)
		root.add_child(box)
	
	# Aircraft lights
	for cx in [-1.5, 1.5]:
		for cy in [-1.5, 1.5]:
			var light = MeshInstance3D.new()
			var box = BoxMesh.new()
			box.size = Vector3(0.3, 0.3, 0.3) * scale_f
			var lmat = StandardMaterial3D.new()
			lmat.albedo_color = Color(1.0, 0.27, 0.27)
			lmat.emission_enabled = true
			lmat.emission = Color(1.0, 0.27, 0.27)
			lmat.emission_energy_multiplier = 2.0
			box.material = lmat
			light.mesh = box
			light.position = Vector3(cx * scale_f, cy * scale_f, 322.5 * scale_f)
			root.add_child(light)
	
	add_child(root)
	return root

func add_carbide_carbon(pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var root = Node3D.new()
	root.name = "CarbideCarbon"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.scale = Vector3.ONE * scale_f
	
	var path = MODELS.get("carbide_carbon", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_chicago_shader(inst, "carbide_carbon")
			root.add_child(inst)
			add_child(root)
			return root
	
	# Fallback: main shaft
	for i in range(3):
		var box = MeshInstance3D.new()
		var bmesh = BoxMesh.new()
		bmesh.size = Vector3(2.2, 2.2, 40.0) * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.45, 0.33)
		mat.roughness = 0.75
		bmesh.material = mat
		box.mesh = bmesh
		box.position = Vector3(0, (20.0 + i * 40.0) * scale_f, 0)
		root.add_child(box)
	
	# Stepped gold crown
	var crown_levels = [
		[140.0, 2.0, 2.0, 6.0],
		[147.0, 1.7, 1.7, 5.0],
		[152.5, 1.4, 1.4, 4.0],
		[156.5, 1.1, 1.1, 3.0],
		[159.5, 0.8, 0.8, 2.0],
	]
	for cl in crown_levels:
		var cz: float = cl[0]
		var sx: float = cl[1]
		var sy: float = cl[2]
		var h: float = cl[3]
		var box = MeshInstance3D.new()
		var bmesh = BoxMesh.new()
		bmesh.size = Vector3(sx, sy, h) * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.83, 0.66, 0.23)
		mat.metallic = 0.85
		mat.roughness = 0.35
		bmesh.material = mat
		box.mesh = bmesh
		box.position = Vector3(0, cz * scale_f, 0)
		root.add_child(box)
	
	# Crown edge
	var edge = MeshInstance3D.new()
	var ebox = BoxMesh.new()
	ebox.size = Vector3(0.8, 0.8, 1.0) * scale_f
	var emat = StandardMaterial3D.new()
	emat.albedo_color = Color(0.91, 0.78, 0.35)
	emat.emission_enabled = true
	emat.emission = Color(0.91, 0.78, 0.35)
	emat.emission_energy_multiplier = 1.5
	ebox.material = emat
	edge.mesh = ebox
	edge.position = Vector3(0, 161.0 * scale_f, 0)
	root.add_child(edge)
	
	add_child(root)
	return root

func add_crain_communications(pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var root = Node3D.new()
	root.name = "CrainCommunications"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.scale = Vector3.ONE * scale_f
	
	if _try_mount_chicago_hd(root, "chicago_crain_communications", "crain_communications", scale_f):
		return root
	
	# Fallback
	for i in range(3):
		var box = MeshInstance3D.new()
		var bmesh = BoxMesh.new()
		bmesh.size = Vector3(2.0, 2.0, 50.0) * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.23, 0.35)
		mat.metallic = 0.6
		mat.roughness = 0.25
		bmesh.material = mat
		box.mesh = bmesh
		box.position = Vector3(0, (25.0 + i * 50.0) * scale_f, 0)
		root.add_child(box)
	
	# Slanted roof
	var roof = MeshInstance3D.new()
	var rmesh = BoxMesh.new()
	rmesh.size = Vector3(2.0, 2.0, 15.0) * scale_f
	var rmat = StandardMaterial3D.new()
	rmat.albedo_color = Color(0.1, 0.35, 0.54)
	rmat.emission_enabled = true
	rmat.emission = Color(0.1, 0.35, 0.54)
	rmat.emission_energy_multiplier = 1.2
	rmesh.material = rmat
	roof.mesh = rmesh
	roof.position = Vector3(0, 175.0 * scale_f, 0)
	root.add_child(roof)
	
	# Blue accent lights
	for angle in [0, PI/2, PI, 3*PI/2]:
		var light = MeshInstance3D.new()
		var cyl = CylinderMesh.new()
		cyl.top_radius = 0.1 * scale_f
		cyl.bottom_radius = 0.1 * scale_f
		cyl.height = 10.0 * scale_f
		var lmat = StandardMaterial3D.new()
		lmat.albedo_color = Color(0.1, 0.35, 0.54)
		lmat.emission_enabled = true
		lmat.emission = Color(0.1, 0.35, 0.54)
		lmat.emission_energy_multiplier = 2.0
		cyl.material = lmat
		light.mesh = cyl
		light.position = Vector3(cos(angle) * scale_f, 182.0 * scale_f, sin(angle) * scale_f)
		root.add_child(light)
	
	add_child(root)
	return root

func add_smurfit_stone(pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var root = Node3D.new()
	root.name = "SmurfitStone"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.scale = Vector3.ONE * scale_f
	
	if _try_mount_chicago_hd(root, "chicago_smurfit_stone", "smurfit_stone", scale_f):
		return root
	
	# Fallback
	for i in range(3):
		var box = MeshInstance3D.new()
		var bmesh = BoxMesh.new()
		bmesh.size = Vector3(2.0, 2.0, 50.0) * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.23, 0.24, 0.27)
		mat.metallic = 0.3
		mat.roughness = 0.5
		bmesh.material = mat
		box.mesh = bmesh
		box.position = Vector3(0, (25.0 + i * 50.0) * scale_f, 0)
		root.add_child(box)
	
	# Angular crown
	var crown_levels = [
		[175.0, 1.8, 1.8, 5.0],
		[181.0, 1.4, 1.4, 4.0],
		[185.5, 1.0, 1.0, 3.0],
		[188.5, 0.6, 0.6, 2.0],
		[190.5, 0.3, 0.3, 1.5],
	]
	for cl in crown_levels:
		var cz: float = cl[0]
		var sx: float = cl[1]
		var sy: float = cl[2]
		var h: float = cl[3]
		var box = MeshInstance3D.new()
		var bmesh = BoxMesh.new()
		bmesh.size = Vector3(sx, sy, h) * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.91, 0.91, 0.91)
		mat.metallic = 0.6
		mat.roughness = 0.4
		bmesh.material = mat
		box.mesh = bmesh
		box.position = Vector3(0, cz * scale_f, 0)
		root.add_child(box)
	
	# Spire tip
	var spire = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.02 * scale_f
	cyl.bottom_radius = 0.3 * scale_f
	cyl.height = 3.0 * scale_f
	var smat = StandardMaterial3D.new()
	smat.albedo_color = Color(0.83, 0.66, 0.23)
	smat.metallic = 0.7
	cyl.material = smat
	spire.mesh = cyl
	spire.position = Vector3(0, 192.0 * scale_f, 0)
	root.add_child(spire)
	
	# Gold edge lighting on crown edges
	for level_cz in [177.5, 183.0, 187.0, 189.5]:
		for angle in [0, PI/2, PI, 3*PI/2]:
			var edge = MeshInstance3D.new()
			var ebox = BoxMesh.new()
			ebox.size = Vector3(0.1, 0.1, 0.1) * scale_f
			var emat = StandardMaterial3D.new()
			emat.albedo_color = Color(0.83, 0.66, 0.23)
			emat.emission_enabled = true
			emat.emission = Color(0.83, 0.66, 0.23)
			emat.emission_energy_multiplier = 1.5
			ebox.material = emat
			edge.mesh = ebox
			edge.position = Vector3(1.8 * cos(angle) * scale_f, level_cz * scale_f, 1.8 * sin(angle) * scale_f)
			root.add_child(edge)
	
	add_child(root)
	return root

func add_st_regis(pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var root = Node3D.new()
	root.name = "StRegis"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.scale = Vector3.ONE * scale_f
	
	if _try_mount_chicago_hd(root, "chicago_st_regis", "st_regis", scale_f):
		return root
	
	# Fallback: three towers
	var towers = [
		Vector3(0, 0, 100.0),
		Vector3(30.0, 0, 80.0),
		Vector3(-30.0, 0, 60.0),
	]
	var sizes = [
		Vector3(25.0, 25.0, 100.0),
		Vector3(20.0, 20.0, 80.0),
		Vector3(18.0, 18.0, 60.0),
	]
	
	for i in range(3):
		var box = MeshInstance3D.new()
		var bmesh = BoxMesh.new()
		bmesh.size = sizes[i] * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.16, 0.23, 0.29)
		mat.metallic = 0.7
		mat.roughness = 0.3
		bmesh.material = mat
		box.mesh = bmesh
		box.position = towers[i] * scale_f
		root.add_child(box)
		
		# Scattered lit windows
		for _idx in range(15):
			var win = MeshInstance3D.new()
			var wbox = BoxMesh.new()
			wbox.size = Vector3(0.3, 0.3, 0.3) * scale_f
			var wmat = StandardMaterial3D.new()
			wmat.albedo_color = Color(0.98, 0.88, 0.48)
			wmat.emission_enabled = true
			wmat.emission = Color(0.98, 0.88, 0.48)
			wmat.emission_energy_multiplier = 1.5
			wbox.material = wmat
			win.mesh = wbox
			win.position = Vector3(
				towers[i].x + randf_range(-sizes[i].x * 0.4, sizes[i].x * 0.4),
				randf_range(10.0, sizes[i].z - 10.0),
				towers[i].z + randf_range(-sizes[i].y * 0.4, sizes[i].y * 0.4)
			) * scale_f
			root.add_child(win)
	
	add_child(root)
	return root

func add_john_hancock(pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var root = Node3D.new()
	root.name = "JohnHancock"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.scale = Vector3.ONE * scale_f
	
	if _try_mount_chicago_hd(root, "chicago_john_hancock", "john_hancock", scale_f):
		return root
	
	# Fallback
	# Main shaft
	for i in range(2):
		var box = MeshInstance3D.new()
		var bmesh = BoxMesh.new()
		bmesh.size = Vector3(3.5, 3.5, 100.0) * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.11, 0.18)
		mat.metallic = 0.85
		mat.roughness = 0.15
		bmesh.material = mat
		box.mesh = bmesh
		box.position = Vector3(0, (50.0 + i * 100.0) * scale_f, 0)
		root.add_child(box)
	
	# Tapering top
	var top = MeshInstance3D.new()
	var tmesh = BoxMesh.new()
	tmesh.size = Vector3(3.5, 3.5, 50.0) * scale_f
	var tmat = StandardMaterial3D.new()
	tmat.albedo_color = Color(0.1, 0.11, 0.18)
	tmat.metallic = 0.85
	tmat.roughness = 0.15
	tmesh.material = tmat
	top.mesh = tmesh
	top.position = Vector3(0, 250.0 * scale_f, 0)
	root.add_child(top)
	
	# Twin illuminated top windows
	for ax in [-0.8, 0.8]:
		var win = MeshInstance3D.new()
		var wbox = BoxMesh.new()
		wbox.size = Vector3(0.5, 0.5, 2.0) * scale_f
		var wmat = StandardMaterial3D.new()
		wmat.albedo_color = Color(1.0, 0.88, 0.42)
		wmat.emission_enabled = true
		wmat.emission = Color(1.0, 0.88, 0.42)
		wmat.emission_energy_multiplier = 2.0
		wbox.material = wmat
		win.mesh = wbox
		win.position = Vector3(ax * scale_f, 300.0 * scale_f, 0)
		root.add_child(win)
	
	# Antenna
	var ant = MeshInstance3D.new()
	var acyl = CylinderMesh.new()
	acyl.top_radius = 0.05 * scale_f
	acyl.bottom_radius = 0.15 * scale_f
	acyl.height = 20.0 * scale_f
	var amat = StandardMaterial3D.new()
	amat.albedo_color = Color(1.0, 0.2, 0.2)
	amat.emission_enabled = true
	amat.emission = Color(1.0, 0.2, 0.2)
	amat.emission_energy_multiplier = 0.8
	acyl.material = amat
	ant.mesh = acyl
	ant.position = Vector3(0, 302.0 * scale_f, 0)
	root.add_child(ant)
	
	add_child(root)
	return root

# Breakable variants for Chicago landmarks
func add_breakable_cloud_gate(obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.EXOTIC
	b.max_health = 500.0
	b.drop_item_id = "superconductor"
	b.drop_amount_min = 3
	b.drop_amount_max = 5
	b.bonus_drop_item_id = "fusion_cell"
	b.bonus_drop_amount = 1
	b.position = pos
	b.rotation_degrees.y = rot_y_deg
	
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = Vector3(6.4, 9.6, 6.4) * scale_f
	col.shape = box_s
	col.position = Vector3(0, 4.8 * scale_f, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	holder.scale = Vector3.ONE * scale_f
	holder.rotation_degrees.y = rot_y_deg
	
	var path = MODELS.get("cloud_gate", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_chicago_shader(inst, "cloud_gate")
			holder.add_child(inst)
	else:
		# Fallback
		var mi = MeshInstance3D.new()
		var sph = SphereMesh.new()
		sph.radius = 3.2 * scale_f
		sph.height = 4.8 * scale_f
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.85, 0.88)
		mat.metallic = 1.0
		mat.roughness = 0.02
		sph.material = mat
		mi.mesh = sph
		mi.position = Vector3(0, 2.4 * scale_f, 0)
		holder.add_child(mi)
	
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	add_child(b)
	return b

func add_breakable_willis_tower(obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.EXOTIC
	b.max_health = 600.0
	b.drop_item_id = "superconductor"
	b.drop_amount_min = 5
	b.drop_amount_max = 8
	b.bonus_drop_item_id = "fusion_cell"
	b.bonus_drop_amount = 2
	b.position = pos
	b.rotation_degrees.y = rot_y_deg
	
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = Vector3(13.8, 290.0, 13.8) * scale_f
	col.shape = box_s
	col.position = Vector3(0, 145.0 * scale_f, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	holder.scale = Vector3.ONE * scale_f
	holder.rotation_degrees.y = rot_y_deg
	
	var path = MODELS.get("willis_tower", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_chicago_shader(inst, "willis_tower")
			holder.add_child(inst)
	
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	add_child(b)
	return b

func add_breakable_carbon_carbon(obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.REINFORCED
	b.max_health = 300.0
	b.drop_item_id = "titanium_plate"
	b.drop_amount_min = 4
	b.drop_amount_max = 6
	b.bonus_drop_item_id = "ceramic_turbine"
	b.bonus_drop_amount = 2
	b.position = pos
	b.rotation_degrees.y = rot_y_deg
	
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = Vector3(4.4, 160.0, 4.4) * scale_f
	col.shape = box_s
	col.position = Vector3(0, 80.0 * scale_f, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	holder.scale = Vector3.ONE * scale_f
	holder.rotation_degrees.y = rot_y_deg
	
	var path = MODELS.get("carbide_carbon", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_chicago_shader(inst, "carbide_carbon")
			holder.add_child(inst)
	
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	add_child(b)
	return b
