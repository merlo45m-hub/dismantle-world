class_name GaussianSplat4D
extends MultiMeshInstance3D
## Lightweight 4D (time-animated) Gaussian Splat renderer for Splatlight .ply point clouds
## and procedural anomaly splat fields using MultiMeshInstance3D + billboard Gaussian shader.

@export var splat_size: float = 0.08
@export var time_speed: float = 1.6
@export var motion_amplitude: float = 0.14
@export var paused: bool = false:
	set(val):
		paused = val
		if _shader_mat != null:
			_shader_mat.set_shader_parameter("u_speed", 0.0 if paused else time_speed)

static var _shared_shader: Shader = null
var _shader_mat: ShaderMaterial = null

const SPLAT_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_disabled;

uniform float u_speed = 1.6;
uniform float u_amp = 0.14;

varying vec4 v_color;

void vertex() {
	v_color = COLOR;
	float t = TIME * u_speed;
	float phase = INSTANCE_CUSTOM.x * 6.2831853;
	float freq = max(0.25, INSTANCE_CUSTOM.y);
	vec3 drift = vec3(
		sin(t * freq + phase),
		cos(t * freq * 0.8 + phase * 1.3),
		sin(t * freq * 1.1 - phase)
	) * u_amp;
	VERTEX += drift;
	// Billboard quad toward camera
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float r2 = dot(centered, centered);
	if (r2 > 1.0) {
		discard;
	}
	float gauss = exp(-r2 * 3.8);
	ALBEDO = v_color.rgb;
	ALPHA = v_color.a * gauss;
}
"""

static func get_shared_shader() -> Shader:
	if _shared_shader == null:
		_shared_shader = Shader.new()
		_shared_shader.code = SPLAT_SHADER_CODE
	return _shared_shader

static func clear_caches() -> void:
	_shared_shader = null


func _ready() -> void:
	set_process(false)
	_ensure_material()


func _ensure_material() -> void:
	if _shader_mat != null:
		return
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = get_shared_shader()
	_shader_mat.set_shader_parameter("u_speed", 0.0 if paused else time_speed)
	_shader_mat.set_shader_parameter("u_amp", motion_amplitude)
	material_override = _shader_mat


func _init_multimesh(count: int) -> MultiMesh:
	_ensure_material()
	var quad := QuadMesh.new()
	quad.size = Vector2(splat_size, splat_size)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = count
	multimesh = mm
	return mm


func populate_procedural_anomaly(count: int = 128, radius: float = 1.6, base_color: Color = Color(0.25, 0.85, 0.95, 0.85)) -> int:
	if count <= 0:
		return 0
	var mm := _init_multimesh(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4091
	for i in range(count):
		var angle := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var y := (rng.randf() - 0.5) * radius * 1.4
		var pos := Vector3(cos(angle) * r, y, sin(angle) * r)
		var sc := rng.randf_range(0.65, 1.55)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))
		var tint := base_color.lerp(Color(0.95, 0.45, 0.25, 0.8), rng.randf() * 0.35)
		mm.set_instance_color(i, tint)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.6, 1.8), 0.0, 1.0))
	return count


func load_ascii_ply(ply_path: String, max_splats: int = 8000) -> int:
	if ply_path.is_empty() or not FileAccess.file_exists(ply_path):
		return 0
	var f := FileAccess.open(ply_path, FileAccess.READ)
	if f == null:
		return 0
	var vertex_count := 0
	var props: Array[String] = []
	var in_header := true
	while not f.eof_reached() and in_header:
		var line := f.get_line().strip_edges()
		if line.begins_with("element vertex "):
			vertex_count = int(line.substr(15))
		elif line.begins_with("property "):
			var parts := line.split(" ", false)
			if parts.size() >= 3:
				props.append(parts[parts.size() - 1])
		elif line == "end_header":
			in_header = false
	if vertex_count <= 0 or props.is_empty():
		return 0
	var ix := props.find("x")
	var iy := props.find("y")
	var iz := props.find("z")
	var ir := props.find("red")
	var ig := props.find("green")
	var ib := props.find("blue")
	if ix < 0 or iy < 0 or iz < 0:
		return 0
	var take: int = mini(vertex_count, max_splats)
	var mm := _init_multimesh(take)
	var loaded := 0
	for i in range(take):
		if f.eof_reached():
			break
		var row := f.get_line().strip_edges().split(" ", false)
		if row.size() <= maxi(ix, maxi(iy, iz)):
			continue
		var pos := Vector3(float(row[ix]), float(row[iy]), float(row[iz]))
		mm.set_instance_transform(loaded, Transform3D(Basis.IDENTITY, pos))
		var col := Color(0.85, 0.85, 0.9, 0.85)
		if ir >= 0 and ig >= 0 and ib >= 0 and row.size() > maxi(ir, maxi(ig, ib)):
			col = Color(float(row[ir]) / 255.0, float(row[ig]) / 255.0, float(row[ib]) / 255.0, 0.85)
		mm.set_instance_color(loaded, col)
		mm.set_instance_custom_data(loaded, Color(float(loaded % 100) / 100.0, 1.0, 0.0, 1.0))
		loaded += 1
	mm.instance_count = loaded
	return loaded
