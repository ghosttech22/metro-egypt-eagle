extends Node3D
var cam: Camera3D
var ctr := Vector3.ZERO
var rad := 10.0
var t := float(OS.get_environment("TSTART").to_int()) / 15.0
var mode := OS.get_environment("TMODE")
func _aabb(n: Node, acc: Array):
	for c in n.get_children(): _aabb(c, acc)
	if n is MeshInstance3D and n.mesh:
		var a: AABB = n.global_transform * n.get_aabb()
		acc[0] = a if acc[0] == null else acc[0].merge(a)
const LIV := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float base_y = 0.0;
uniform vec4 base_col : source_color = vec4(1.0);
uniform float use_tex = 1.0;
uniform vec4 hole = vec4(0.0);
uniform float cutx = 1000.0;
uniform float cfix = 0.0;
uniform float rawtex = 0.0;
uniform vec4 patch = vec4(0.0);
uniform float pshift = 0.0;
uniform float flatn = 0.0;
uniform float hr = 0.0;
uniform vec3 backc = vec3(0.50, 0.51, 0.50);
uniform float oldrule = 0.0;
uniform float dc = 10000.0;
varying vec3 wp;
varying vec3 lp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; lp = VERTEX; }
void fragment(){
 if (hole.y > hole.x) { float xm = 2.0*cutx - lp.x; vec2 ce = vec2((hole.x+hole.y)*0.5, (hole.z+hole.w)*0.5); vec2 hs = vec2((hole.y-hole.x)*0.5, (hole.w-hole.z)*0.5);
  vec2 q1 = abs(vec2(lp.x, lp.y) - ce) - hs + vec2(hr); vec2 q2 = abs(vec2(xm, lp.y) - ce) - hs + vec2(hr);
  float s1 = length(max(q1, vec2(0.0))) + min(max(q1.x, q1.y), 0.0) - hr; float s2 = length(max(q2, vec2(0.0))) + min(max(q2.x, q2.y), 0.0) - hr;
  float s3 = 1.0; if (dc < 1000.0) { vec2 q3 = abs(vec2(2.0*dc - lp.x, lp.y) - ce) - hs + vec2(hr); s3 = length(max(q3, vec2(0.0))) + min(max(q3.x, q3.y), 0.0) - hr; }
  if (s1 < 0.0 || s2 < 0.0 || s3 < 0.0) discard; }
 vec2 uvs = UV;
 if (patch.y > patch.x) {
  float xm2 = 2.0*cutx - wp.x; float dir = 1.0;
  bool p1 = wp.x > patch.x && wp.x < patch.y; bool p2 = xm2 > patch.x && xm2 < patch.y;
  if (p2) dir = -1.0;
  if ((p1 || p2) && wp.y > patch.z && wp.y < patch.w) {
   vec2 dU = dFdx(UV); vec2 dV = dFdy(UV);
   float a = dFdx(wp.x), b = dFdx(wp.y), cc2 = dFdy(wp.x), d = dFdy(wp.y);
   float det = a*d - b*cc2;
   if (abs(det) > 1e-12) {
    vec2 dUVdX = ( d*dU - b*dV) / det;
    uvs = UV + dUVdX * (pshift * dir);
   }
  }
 }
 vec3 c = use_tex > 0.5 ? texture(tex, uvs).rgb : base_col.rgb;
 float lum = dot(c, vec3(0.299,0.587,0.114));
 float mx = max(c.r,max(c.g,c.b)); float mn = min(c.r,min(c.g,c.b));
 float isT = smoothstep(0.12,0.3, min(c.g,c.b)-c.r);
 float isY = smoothstep(0.15,0.4, min(c.r,c.g)-c.b);
 float isG = (1.0-smoothstep(0.05,0.14, mx-mn)) * smoothstep(0.15,0.3,lum);
 vec3 o = c;
 o = mix(o, vec3(0.003,0.062,0.055)*(0.7+0.6*lum), isT);
 o = mix(o, vec3(0.34,0.17,0.02)*(0.8+0.3*lum), isY);
 o = mix(o, vec3(0.075,0.09,0.105)*(0.7+0.6*lum), isG);
 float hh = wp.y - base_y;
 float n = 0.5 + 0.25*sin(wp.x*2.3+wp.z*1.7)*sin(wp.z*3.1-wp.y*2.2) + 0.25*sin(wp.x*9.1+wp.y*7.3)*sin(wp.z*8.3+wp.x*3.7);
 float dirt = clamp((1.0 - smoothstep(0.0, 1.3, hh)) * (0.55 + 0.6*n), 0.0, 1.0);
 o = mix(o, vec3(0.06,0.055,0.05), dirt*0.62);
 o *= 1.0 - 0.45*smoothstep(2.6,3.3,hh);
 o *= mix(0.5, 1.0, smoothstep(0.02, 0.2, lum));
 if (cfix > 0.5) { o = mix(o, o*vec3(0.80,0.84,0.92), isG); o = mix(o, vec3(0.30,0.12,0.012)*(0.8+0.3*lum), isY); o *= 0.92; }
 if (flatn > 0.5) { vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); if (dot(fn, VIEW) < 0.0) { fn = -fn; } NORMAL = fn; }
 ALBEDO = o;
 if (rawtex > 0.5) { ALBEDO = c; }
 if (rawtex > 1.5) { ALBEDO = vec3(UV, 0.0); }
 METALLIC = 0.45*(1.0-dirt); SPECULAR = 0.9;
 ROUGHNESS = clamp(0.16 + dirt*0.55 + 0.1*n, 0.0, 1.0);
}
""" 
var _lm := {}
var _shd: Shader
func _shader() -> Shader:
	if _shd == null:
		_shd = Shader.new(); _shd.code = LIV
		if OS.get_environment("INT") == "1":
			_shd.code = _shd.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
			if OS.get_environment("INT3") == "1":
				_shd.code = _shd.code.replace("varying vec3 lp;", "varying vec3 lp;\nvarying vec3 vnv;").replace("lp = VERTEX; }", "lp = VERTEX; vnv = (MODELVIEW_MATRIX*vec4(NORMAL,0.0)).xyz; }")
				_shd.code = _shd.code.replace(" ALBEDO = o;\n", " ALBEDO = o;\n if ((oldrule > 0.5 && (FRONT_FACING == (wp.x < cutx))) || (oldrule < 0.5 && dot(normalize(vnv), VIEW) < 0.0 && abs(wp.z) > 0.8)) { ALBEDO = backc; ROUGHNESS = 0.55; if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL; }\n")
			else:
				_shd.code = _shd.code.replace(" ALBEDO = o;\n", " ALBEDO = o;\n if (!FRONT_FACING) { ALBEDO = backc; ROUGHNESS = 0.55; if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL; }\n")
	return _shd
var basey := 0.0
func _mat(n: Node):
	for c in n.get_children(): _mat(c)
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m = n.get_active_material(i)
			if m != null and OS.get_environment("HIDEMAT") != "" and String(m.resource_name) == OS.get_environment("HIDEMAT"):
				var mh := StandardMaterial3D.new(); mh.albedo_color = Color(1, 0, 1); mh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				n.set_surface_override_material(i, mh)
			elif m is StandardMaterial3D and OS.get_environment("COLORID") == "1":
				var iid: int = m.get_instance_id()
				if not _ids.has(iid): _ids[iid] = _ids.size()
				var k: int = _ids[iid]
				var cc := Color.from_hsv(fmod(float(k) * 0.381, 1.0), 1.0, 0.55 + 0.45 * float(k % 2))
				var m2 := StandardMaterial3D.new(); m2.albedo_color = cc; m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				n.set_surface_override_material(i, m2)
				print("LEG ", cc.to_html(false), " ", m.resource_name, " tex=", m.albedo_texture != null, " ", n.name)
			elif m is StandardMaterial3D:
				m = m.duplicate()
				var nm := String(m.resource_name)
				if nm.begins_with("[Mirror") and OS.get_environment("MIRRORMETAL") != "1":
					m.albedo_texture = null; m.metallic = 0.0; m.roughness = 0.03; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.albedo_color = Color(0.03, 0.05, 0.07, 0.62); m.cull_mode = BaseMaterial3D.CULL_DISABLED
				elif nm.begins_with("[Mirror") or nm.begins_with("[Metal Alum"):
					m.metallic = 0.95; m.roughness = 0.12
				elif nm.begins_with("[Metal Steel"):
					m.metallic = 0.85; m.roughness = 0.3
				elif nm.begins_with("[Color_008") and OS.get_environment("LITWHEEL") == "1":
					m.albedo_color = Color(0.55, 0.5, 0.42); m.metallic = 0.0; m.roughness = 0.04
					m.emission_enabled = true; m.emission = Color(1.0, 0.86, 0.62); m.emission_energy_multiplier = 0.55
				elif nm.find("زجاج") >= 0:
					m.metallic = 0.0; m.roughness = 0.02; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.albedo_color = Color(0.03, 0.05, 0.07, 0.55); m.cull_mode = BaseMaterial3D.CULL_DISABLED
				elif m.albedo_texture == null and OS.get_environment("OLDLIVERY") != "1" and m.albedo_color.get_luminance() > 0.6 and (m.albedo_color.s < 0.15) and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not m.emission_enabled:
					var shw := _shader()
					if not _lm.has("white"):
						var sw := ShaderMaterial.new(); sw.shader = shw; sw.set_shader_parameter("use_tex", 0.0); sw.set_shader_parameter("base_col", Color(0.78,0.78,0.78)); sw.set_shader_parameter("base_y", basey)
						_lm["white"] = sw
					var smw: ShaderMaterial = _lm["white"]
					n.set_surface_override_material(i, smw)
					continue
				elif m.albedo_texture != null and OS.get_environment("OLDLIVERY") != "1":
					var key: int = m.albedo_texture.get_instance_id()
					if not _lm.has(key):
						var sh := _shader()
						var sm2 := ShaderMaterial.new(); sm2.shader = sh
						if OS.get_environment("SHTEX") != "0": sm2.set_shader_parameter("tex", m.albedo_texture)
						sm2.set_shader_parameter("base_y", basey)
						sm2.set_shader_parameter("rawtex", (2.0 if OS.get_environment("RAWTEX") == "2" else (1.0 if OS.get_environment("RAWTEX") == "1" else 0.0)))
						sm2.set_shader_parameter("cfix", 1.0 if OS.get_environment("CFIX") == "1" else 0.0)
						_lm[key] = sm2
					n.set_surface_override_material(i, _lm[key])
					continue
				else:
					m.metallic = 0.35; m.roughness = 0.38
					m.clearcoat_enabled = true; m.clearcoat = 0.6; m.clearcoat_roughness = 0.12
					if OS.get_environment("NODETAIL") != "1":
						m.normal_enabled = true; m.normal_texture = _noise(); m.normal_scale = 0.25
						m.uv2_triplanar = false
				n.set_surface_override_material(i, m)
var _ids := {}
var _nt: NoiseTexture2D
func _noise() -> NoiseTexture2D:
	if _nt == null:
		var n := FastNoiseLite.new(); n.frequency = 0.05; n.fractal_octaves = 3
		_nt = NoiseTexture2D.new(); _nt.noise = n; _nt.as_normal_map = true; _nt.seamless = true
		_nt.width = 512; _nt.height = 512; _nt.bump_strength = 2.0
	return _nt
func _clipmesh(src: Mesh, xf: Transform3D, cut: float, mi: MeshInstance3D, hi: bool = false) -> ArrayMesh:
	var sgn := -1.0 if hi else 1.0
	var out := ArrayMesh.new()
	var nb := xf.basis.inverse().transposed()
	var flip: bool = xf.basis.determinant() < 0.0
	for si in src.get_surface_count():
		if src.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES: continue
		var arr: Array = src.surface_get_arrays(si)
		var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var N = arr[Mesh.ARRAY_NORMAL]
		var U = arr[Mesh.ARRAY_TEX_UV]
		var U2 = arr[Mesh.ARRAY_TEX_UV2]
		var I = arr[Mesh.ARRAY_INDEX]
		var hasN: bool = N != null and N.size() == V.size()
		var hasU: bool = U != null and U.size() == V.size()
		var hasU2: bool = U2 != null and U2.size() == V.size()
		var cnt: int = I.size() if (I != null and I.size() > 0) else V.size()
		var ov := PackedVector3Array(); var on := PackedVector3Array(); var ou := PackedVector2Array(); var ou2 := PackedVector2Array()
		var tv := []; 
		for t in range(0, cnt, 3):
			var poly := []
			var inside := 0
			for k in 3:
				var ix: int = I[t + k] if (I != null and I.size() > 0) else t + k
				var p: Vector3 = xf * V[ix]
				var nn: Vector3 = (nb * N[ix]).normalized() if hasN else Vector3.UP
				var uu: Vector2 = U[ix] if hasU else Vector2.ZERO
				var uu2: Vector2 = U2[ix] if hasU2 else Vector2.ZERO
				poly.append([p, nn, uu, uu2])
				if sgn * (p.x - cut) <= 0.0: inside += 1
			if inside == 0: continue
			if flip: poly = [poly[0], poly[2], poly[1]]
			if inside == 3:
				for q in poly:
					ov.append(q[0]); on.append(q[1]); ou.append(q[2]); ou2.append(q[3])
				continue
			var clipped := []
			for a in 3:
				var A: Array = poly[a]; var B: Array = poly[(a + 1) % 3]
				var ain: bool = sgn * (A[0].x - cut) <= 0.0; var bin: bool = sgn * (B[0].x - cut) <= 0.0
				if ain: clipped.append(A)
				if ain != bin:
					var f: float = (cut - A[0].x) / (B[0].x - A[0].x)
					clipped.append([A[0].lerp(B[0], f), A[1].lerp(B[1], f).normalized(), A[2].lerp(B[2], f), A[3].lerp(B[3], f)])
			for j in range(1, clipped.size() - 1):
				for q in [clipped[0], clipped[j], clipped[j + 1]]:
					ov.append(q[0]); on.append(q[1]); ou.append(q[2]); ou2.append(q[3])
		if ov.size() == 0: continue
		var na: Array = []; na.resize(Mesh.ARRAY_MAX)
		na[Mesh.ARRAY_VERTEX] = ov; na[Mesh.ARRAY_NORMAL] = on
		if hasU: na[Mesh.ARRAY_TEX_UV] = ou
		if hasU2: na[Mesh.ARRAY_TEX_UV2] = ou2
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
		var mat = mi.get_surface_override_material(si)
		if mat == null: mat = mi.mesh.surface_get_material(si)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out
func _copyreg(half: Node3D, x0: float, x1: float, dx: float, zmin: float) -> void:
	var kids := half.get_children()
	for ch in kids:
		if not (ch is MeshInstance3D) or ch.mesh == null: continue
		var src: ArrayMesh = ch.mesh
		var out := ArrayMesh.new()
		for si in src.get_surface_count():
			var a: Array = src.surface_get_arrays(si)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var N = a[Mesh.ARRAY_NORMAL]; var U = a[Mesh.ARRAY_TEX_UV]; var I = a[Mesh.ARRAY_INDEX]
			var hasN: bool = N != null and N.size() == V.size()
			var hasU: bool = U != null and U.size() == V.size()
			var hasI: bool = I != null and I.size() > 0
			var cnt: int = I.size() if hasI else V.size()
			var nv := PackedVector3Array(); var nn := PackedVector3Array(); var nu := PackedVector2Array()
			for t in range(0, cnt, 3):
				var i0: int = I[t] if hasI else t; var i1: int = I[t+1] if hasI else t+1; var i2: int = I[t+2] if hasI else t+2
				var c := (V[i0] + V[i1] + V[i2]) / 3.0
				if c.x < x0 or c.x > x1 or absf(c.z) < zmin: continue
				var sg := 1.0 if c.z > 0 else -1.0
				for ix in [i0, i1, i2]:
					nv.append(V[ix] + Vector3(dx, 0, sg * float(OS.get_environment("DFZ") if OS.get_environment("DFZ") != "" else "0.004")))
					if hasN: nn.append(N[ix])
					if hasU: nu.append(U[ix])
			if nv.size() == 0: continue
			var na: Array = []; na.resize(Mesh.ARRAY_MAX)
			na[Mesh.ARRAY_VERTEX] = nv
			if hasN: na[Mesh.ARRAY_NORMAL] = nn
			if hasU: na[Mesh.ARRAY_TEX_UV] = nu
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
			var mat = src.surface_get_material(si)
			out.surface_set_material(out.get_surface_count() - 1, mat)
		if out.get_surface_count() > 0:
			var mi := MeshInstance3D.new(); mi.mesh = out
			mi.material_override = ch.material_override
			half.add_child(mi)
func _delreg(half: Node3D, x0: float, x1: float, zmin: float, y0: float, y1: float) -> void:
	for ch in half.get_children():
		if not (ch is MeshInstance3D) or ch.mesh == null: continue
		var src: ArrayMesh = ch.mesh
		var out := ArrayMesh.new()
		for si in src.get_surface_count():
			var a: Array = src.surface_get_arrays(si)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var N = a[Mesh.ARRAY_NORMAL]; var U = a[Mesh.ARRAY_TEX_UV]; var I = a[Mesh.ARRAY_INDEX]
			var hasN: bool = N != null and N.size() == V.size()
			var hasU: bool = U != null and U.size() == V.size()
			var hasI: bool = I != null and I.size() > 0
			var cnt: int = I.size() if hasI else V.size()
			var nv := PackedVector3Array(); var nn := PackedVector3Array(); var nu := PackedVector2Array()
			for t in range(0, cnt, 3):
				var ids := [I[t], I[t+1], I[t+2]] if hasI else [t, t+1, t+2]
				var c: Vector3 = (V[ids[0]] + V[ids[1]] + V[ids[2]]) / 3.0
				if c.x >= x0 and c.x <= x1 and absf(c.z) > zmin and c.y > y0 and c.y < y1: continue
				for ix in ids:
					nv.append(V[ix])
					if hasN: nn.append(N[ix])
					if hasU: nu.append(U[ix])
			if nv.size() == 0: continue
			var na: Array = []; na.resize(Mesh.ARRAY_MAX)
			na[Mesh.ARRAY_VERTEX] = nv
			if hasN: na[Mesh.ARRAY_NORMAL] = nn
			if hasU: na[Mesh.ARRAY_TEX_UV] = nu
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
		ch.mesh = out
func _swapreg(half: Node3D, kids: Array, ax0: float, ax1: float, bx0: float, bx1: float, dx: float, zmin: float) -> void:
	var idx := -1
	for ch in half.get_children():
		idx += 1
		if not (idx in kids): continue
		if not (ch is MeshInstance3D) or ch.mesh == null: continue
		var src: ArrayMesh = ch.mesh
		var out := ArrayMesh.new()
		for si in src.get_surface_count():
			var a: Array = src.surface_get_arrays(si)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var N = a[Mesh.ARRAY_NORMAL]; var U = a[Mesh.ARRAY_TEX_UV]; var I = a[Mesh.ARRAY_INDEX]
			var hasN: bool = N != null and N.size() == V.size()
			var hasU: bool = U != null and U.size() == V.size()
			var hasI: bool = I != null and I.size() > 0
			var cnt: int = I.size() if hasI else V.size()
			var nv := PackedVector3Array(); var nn := PackedVector3Array(); var nu := PackedVector2Array()
			for pass_i in 2:
				for t in range(0, cnt, 3):
					var ids := [I[t], I[t+1], I[t+2]] if hasI else [t, t+1, t+2]
					var c: Vector3 = (V[ids[0]] + V[ids[1]] + V[ids[2]]) / 3.0
					var outer: bool = absf(c.z) > zmin and c.y > 0.9 and c.y < 2.4
					var inB: bool = c.x >= bx0 and c.x <= bx1 and outer
					var inA: bool = c.x >= ax0 and c.x <= ax1 and outer
					if pass_i == 0 and inB: continue
					if pass_i == 1 and not inA: continue
					for ix in ids:
						nv.append(V[ix] + (Vector3(dx, 0, 0) if pass_i == 1 else Vector3.ZERO))
						if hasN: nn.append(N[ix])
						if hasU: nu.append(U[ix])
			if nv.size() == 0: continue
			var na: Array = []; na.resize(Mesh.ARRAY_MAX)
			na[Mesh.ARRAY_VERTEX] = nv
			if hasN: na[Mesh.ARRAY_NORMAL] = nn
			if hasU: na[Mesh.ARRAY_TEX_UV] = nu
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
		ch.mesh = out
func _doorfix(half: Node3D):
	var zm := float(OS.get_environment("DFZMIN")) if OS.get_environment("DFZMIN") != "" else 0.9
	if OS.get_environment("DFSWAP") == "1":
		var kl := [361, 362, 363, 364]
		_swapreg(half, kl, -16.08, -15.19, -15.05, -14.15, 1.0, 1.2)
		return
	if OS.get_environment("DFDEL") == "1":
		_delreg(half, -15.05, -14.15, 1.36, 0.9, 2.35)
		_delreg(half, -10.75, -9.9, 1.36, 0.9, 2.35)
		return
	# door pair: copy the leaf with window onto the leaf without
	_copyreg(half, -16.08, -15.19, 1.0, zm)
	_copyreg(half, -11.77, -10.86, 1.0, zm)
	# middle panel: window like the existing big window
	_copyreg(half, -13.75, -12.09, 4.19, zm)
func _rayprobe(half: Node3D):
	for xx in [-15.6, -14.6, -12.9, -8.7]:
		for yy in [0.9, 1.3, 1.7, 2.1]:
			var best := -99.0; var bm := ""; var bn := ""
			var second := -99.0; var sm := ""
			for ch in half.get_children():
				if not (ch is MeshInstance3D) or ch.mesh == null: continue
				var m: ArrayMesh = ch.mesh
				for si in m.get_surface_count():
					var a: Array = m.surface_get_arrays(si)
					var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I = a[Mesh.ARRAY_INDEX]
					var hasI: bool = I != null and I.size() > 0
					var cnt: int = I.size() if hasI else V.size()
					for t in range(0, cnt, 3):
						var v0: Vector3 = V[I[t]] if hasI else V[t]; var v1: Vector3 = V[I[t+1]] if hasI else V[t+1]; var v2: Vector3 = V[I[t+2]] if hasI else V[t+2]
						var r = Geometry3D.ray_intersects_triangle(Vector3(xx, yy, 5.0), Vector3(0, 0, -1), v0, v1, v2)
						if r != null:
							var z: float = r.z
							var mt = m.surface_get_material(si)
							var nmx := String(mt.resource_name) if mt != null else "-"
							if z > best: second = best; sm = bm; best = z; bm = nmx
							elif z > second: second = z; sm = nmx
			print("PROBE x", xx, " y", yy, " hit1 ", snappedf(best, 0.001), " ", bm, " | hit2 ", snappedf(second, 0.001), " ", sm)
func _surfprobe(half: Node3D):
	var ci := 0
	for ch in half.get_children():
		ci += 1
		if not (ch is MeshInstance3D) or ch.mesh == null: continue
		var m: ArrayMesh = ch.mesh
		for si in m.get_surface_count():
			var a: Array = m.surface_get_arrays(si)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I = a[Mesh.ARRAY_INDEX]; var U = a[Mesh.ARRAY_TEX_UV]
			var hasI: bool = I != null and I.size() > 0
			var cnt: int = I.size() if hasI else V.size()
			var rg := {"A": [-16.08, -15.19], "B": [-15.05, -14.15], "W": [-13.7, -12.1]}
			for key in rg:
				var n := 0; var zmn := 9.0; var zmx := -9.0; var umn := Vector2(9, 9); var umx := Vector2(-9, -9)
				for t in range(0, cnt, 3):
					var ids := [I[t], I[t+1], I[t+2]] if hasI else [t, t+1, t+2]
					var c: Vector3 = (V[ids[0]] + V[ids[1]] + V[ids[2]]) / 3.0
					if c.x < rg[key][0] or c.x > rg[key][1] or c.z < 1.2 or c.y < 0.9 or c.y > 2.4: continue
					n += 1
					for ix in ids:
						zmn = minf(zmn, V[ix].z); zmx = maxf(zmx, V[ix].z)
						if U != null and U.size() == V.size(): umn = umn.min(U[ix]); umx = umx.max(U[ix])
				if n > 0:
					var mt = m.surface_get_material(si)
					print("SP child", ci, " s", si, " ", key, " n ", n, " z ", snappedf(zmn, 0.001), "..", snappedf(zmx, 0.001), " uv ", umn.snapped(Vector2(0.001,0.001)), umx.snapped(Vector2(0.001,0.001)), " mat ", mt.get_class() if mt != null else "-", " ", (mt as StandardMaterial3D).albedo_color if mt is StandardMaterial3D else "")
func _findn(n: Node, nm: String):
	if n.name == nm: return n
	for c in n.get_children():
		var r = _findn(c, nm)
		if r != null: return r
	return null
func _holes(tr: Node3D, cutx: float):
	var sets := [
		[[816, 817, 818, 819, 1257, 1258, 1259, 1260], Vector4(-14.34, -13.68, 2.07, 3.0), 0.12, Vector4(-14.47, -13.55, 1.78, 3.2), -14.47],
		[[804, 805, 806, 807, 1227, 1228, 1229, 1230], Vector4(-10.40, -9.75, 2.07, 3.0), 0.12, Vector4(-10.535, -9.615, 1.78, 3.2), -10.53],
		[[834, 835, 836, 837, 1269, 1270, 1271, 1272], Vector4(-9.37, -7.77, 2.08, 3.05), 0.0, Vector4(0, 0, 0, 0)],
	]
	for st in sets:
		for id in st[0]:
			var nd = _findn(tr, "empty_%d" % id)
			if nd == null or not (nd is MeshInstance3D): print("HOLE node missing ", id); continue
			if OS.get_environment("SKNS") == "1": nd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for si in nd.mesh.get_surface_count():
				var m = nd.get_surface_override_material(si)
				if m is ShaderMaterial:
					var d: ShaderMaterial = m.duplicate()
					d.set_shader_parameter("hole", st[1]); d.set_shader_parameter("cutx", cutx)
					if OS.get_environment("DOOR2W") == "1" and st.size() > 4: d.set_shader_parameter("dc", st[4])
					if (OS.get_environment("INT2") == "1" or OS.get_environment("INT3") == "1") and st[2] == 0.12: d.set_shader_parameter("backc", Vector3(0.80, 0.52, 0.04) if OS.get_environment("DAMB") != "1" else (Vector3(1,0,1) if OS.get_environment("DAMB2") == "1" else Vector3(0.60, 0.23, 0.0))); d.set_shader_parameter("oldrule", 1.0)
					d.set_shader_parameter("patch", st[3]); d.set_shader_parameter("hr", st[2] if OS.get_environment("RHOLE") == "1" else 0.0); d.set_shader_parameter("flatn", 1.0 if OS.get_environment("FLATN") == "1" else 0.0); d.set_shader_parameter("pshift", float(OS.get_environment("PSH")) if OS.get_environment("PSH") != "" else -0.92)
					nd.set_surface_override_material(si, d)
				else: print("HOLE non-shader ", id, " ", m)
func _dbgcol(tr: Node3D):
	var cols := {804: Color(1,0,0), 805: Color(0,1,0), 806: Color(0,0,1), 807: Color(1,1,0), 808: Color(0,1,1), 809: Color(1,0,1), 810: Color(1,.5,0), 811: Color(.5,0,1), 812: Color(1,1,1), 814: Color(0,0,0)}
	for id in cols:
		var nd = _findn(tr, "empty_%d" % id)
		if nd == null: continue
		var m := StandardMaterial3D.new(); m.albedo_color = cols[id]; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for si in nd.mesh.get_surface_count(): nd.set_surface_override_material(si, m)
func _glassdark(tr: Node3D):
	var ids := []
	for i in range(804, 828): ids.append(i)
	for i in range(1227, 1269): ids.append(i)
	for id in ids:
		var nd = _findn(tr, "empty_%d" % id)
		if nd == null or not (nd is MeshInstance3D): continue
		for si in nd.mesh.get_surface_count():
			var m = nd.get_surface_override_material(si)
			if m is StandardMaterial3D and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				var d: StandardMaterial3D = m.duplicate()
				d.albedo_color = Color(0.45, 0.58, 0.66, 0.10) if OS.get_environment("WINCLR") == "1" else Color(0.02, 0.03, 0.04, 0.97)
				nd.set_surface_override_material(si, d)
func _door_specs() -> Array:
	return [
		{"name": "p1", "side": 1.0, "c": -14.47, "skin": [816, 817, 818, 819], "A": [820, 821, 824, 825], "B": [822, 823, 826, 827]},
		{"name": "p2", "side": 1.0, "c": -10.53, "skin": [804, 805, 806, 807], "A": [808, 809, 812, 813], "B": [810, 811, 814, 815]},
		{"name": "m1", "side": -1.0, "c": -14.47, "skin": [1257, 1258, 1259, 1260], "A": [1261, 1262, 1265, 1266], "B": [1263, 1264, 1267, 1268]},
		{"name": "m2", "side": -1.0, "c": -10.53, "skin": [1227, 1228, 1229, 1230], "A": [1231, 1232, 1235, 1236], "B": [1233, 1234, 1237, 1238]},
	]
var dopen := 0.0
var dside := 1.0
func _setdoors(o: float):
	for root in get_children():
		for g in root.get_children():
			if g is Node3D and String(g.name).begins_with("leaf_"):
				var on: bool = float(g.get_meta("side")) == dside
				g.position = Vector3(float(g.get_meta("dir")) * 0.62 * o if on else 0.0, 0, 0)
func _midcar(tr: Node3D, bb: AABB):
	var cut: float = bb.get_center().x
	var half := Node3D.new(); half.name = "half"
	var dmods := []
	var excl := {}
	if OS.get_environment("DANIM") == "1":
		dmods = _door_specs()
		for sp in dmods:
			for id in sp["skin"] + sp["A"] + sp["B"]: excl["empty_%d" % id] = true
	if OS.get_environment("BOXDUMP") == "1":
		var sd := [tr]
		while sd.size() > 0:
			var q: Node = sd.pop_back()
			for c in q.get_children(): sd.append(c)
			if q is MeshInstance3D and q.mesh:
				var ab: AABB = q.global_transform * q.get_aabb()
				if ab.end.x > -16.5 and ab.position.x < 0.5 and ab.end.y > 2.3 and ab.position.y < 3.4 and absf(ab.get_center().z) > 0.7:
					var mn := ""
					for i in q.mesh.get_surface_count():
						var mm = q.mesh.surface_get_material(i); mn += (String(mm.resource_name) if mm else "") + ","
					print("BOXD ", q.name, " ", mn, " ", ab.position, " ", ab.size)
	if OS.get_environment("WINCLR") == "1":
		for idn in [845,853,861,1280,1288,1296,849,857,851,859,1284,1292,1286,1294]:
			var hn2 = _findn(tr, "empty_%d" % idn)
			if hn2 != null: hn2.visible = false
		for idn in [847,855,843,863,1282,1290,1278,1298]:
			var gn = _findn(tr, "empty_%d" % idn)
			if gn != null and gn is MeshInstance3D:
				var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.55, 0.68, 0.75, float(OS.get_environment("GLASSA") if OS.get_environment("GLASSA") != "" else "0.10"))
				gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.roughness = 1.0; gm.metallic_specular = 0.0; gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.cull_mode = BaseMaterial3D.CULL_DISABLED
				for si in gn.mesh.get_surface_count(): gn.set_surface_override_material(si, gm)
	if OS.get_environment("HOOD") == "1":
		var hy := float(OS.get_environment("HOODY") if OS.get_environment("HOODY") != "" else "2.62")
		for idn in [854,846,842,1289,1281,1277,852,844,841,1287,1279,1276]:
			var hn3 = _findn(tr, "empty_%d" % idn)
			if hn3 == null or not (hn3 is MeshInstance3D): continue
			var oldm: ArrayMesh = ArrayMesh.new()
			for si in hn3.mesh.get_surface_count():
				var ar = hn3.mesh.surface_get_arrays(si)
				var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
				var ni := PackedInt32Array()
				if ix.size() == 0:
					ix = PackedInt32Array(); for q in vs.size(): ix.append(q)
				for t in range(0, ix.size(), 3):
					var cy: float = ((hn3.global_transform * vs[ix[t]]).y + (hn3.global_transform * vs[ix[t+1]]).y + (hn3.global_transform * vs[ix[t+2]]).y) / 3.0
					if cy > hy: continue
					ni.append(ix[t]); ni.append(ix[t+1]); ni.append(ix[t+2])
				ar[Mesh.ARRAY_INDEX] = ni
				oldm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
				oldm.surface_set_material(si, hn3.mesh.surface_get_material(si))
			var ovr := []
			for si in hn3.mesh.get_surface_count(): ovr.append(hn3.get_surface_override_material(si))
			hn3.mesh = oldm
			for si in ovr.size(): hn3.set_surface_override_material(si, ovr[si])
	if OS.get_environment("LABEL") == "1":
		var cols := {844: Color.RED, 846: Color.GREEN, 847: Color.BLUE, 848: Color.YELLOW, 850: Color.MAGENTA, 852: Color.ORANGE, 854: Color.CYAN, 855: Color.WHITE, 856: Color.BLACK, 858: Color.PURPLE, 860: Color.PINK, 845: Color.BROWN, 849: Color.DARK_GREEN, 851: Color.NAVY_BLUE, 853: Color.GOLD, 857: Color.SALMON, 859: Color.LIME, 841: Color.TEAL, 842: Color.CORAL, 843: Color.SKY_BLUE}
		for idn in cols.keys():
			var ln = _findn(tr, "empty_%d" % idn)
			if ln == null or not (ln is MeshInstance3D): continue
			var lm := StandardMaterial3D.new(); lm.albedo_color = cols[idn]; lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.cull_mode = BaseMaterial3D.CULL_DISABLED
			ln.visible = true
			for si in ln.mesh.get_surface_count(): ln.set_surface_override_material(si, lm)
	if OS.get_environment("RING") == "1":
		var rimg := Image.load_from_file(ProjectSettings.globalize_path("res://ring_bg.png"))
		var rtex := ImageTexture.create_from_image(rimg)
		var rw := float(OS.get_environment("RINGW") if OS.get_environment("RINGW") != "" else "40.0")
		var rh := rw * float(rimg.get_height()) / float(rimg.get_width())
		for sd3 in [1.0, -1.0]:
			var rq := MeshInstance3D.new(); var rqm := QuadMesh.new(); rqm.size = Vector2(rw, rh); rq.mesh = rqm
			rq.position = Vector3(-8, float(OS.get_environment("RINGY") if OS.get_environment("RINGY") != "" else "4.5"), sd3 * float(OS.get_environment("RINGZ") if OS.get_environment("RINGZ") != "" else "8.0"))
			if sd3 > 0: rq.rotation.y = PI
			var rmat := StandardMaterial3D.new(); rmat.albedo_texture = rtex; rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			rq.material_override = rmat; tr.get_parent().add_child(rq)
	if OS.get_environment("BACKD") == "1":
		for sd2 in [1.0, -1.0]:
			var pl := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(60, 1.0, 5.0); pl.mesh = pb; pl.position = Vector3(-8, 0.55, sd2 * 4.2)
			var pm2 := StandardMaterial3D.new(); pm2.albedo_color = Color(0.62, 0.60, 0.56); pm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm2.roughness = 0.9; pl.material_override = pm2; tr.get_parent().add_child(pl)
			var wl := MeshInstance3D.new(); var wb := BoxMesh.new(); wb.size = Vector3(60, 6.0, 0.3); wl.mesh = wb; wl.position = Vector3(-8, 3.5, sd2 * 7.0)
			var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.80, 0.76, 0.68); wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; wm.roughness = 0.7; wl.material_override = wm; tr.get_parent().add_child(wl)
			var bl := MeshInstance3D.new(); var bb9 := BoxMesh.new(); bb9.size = Vector3(60, 1.2, 0.32); bl.mesh = bb9; bl.position = Vector3(-8, 2.0, sd2 * 6.99)
			var bm2 := StandardMaterial3D.new(); bm2.albedo_color = Color(0.25, 0.52, 0.48); bm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm2.roughness = 0.5; bl.material_override = bm2; tr.get_parent().add_child(bl)
			for px in range(-30, 14, 7):
				var pi := MeshInstance3D.new(); var pbx := BoxMesh.new(); pbx.size = Vector3(0.7, 6.0, 0.7); pi.mesh = pbx; pi.position = Vector3(px, 3.5, sd2 * 5.6)
				var pmx := StandardMaterial3D.new(); pmx.albedo_color = Color(0.55, 0.53, 0.50); pi.material_override = pmx; tr.get_parent().add_child(pi)
			var ts := MeshInstance3D.new(); var tb := BoxMesh.new(); tb.size = Vector3(60, 0.02, 0.5); ts.mesh = tb; ts.position = Vector3(-8, 1.06, sd2 * 2.0)
			var tm3 := StandardMaterial3D.new(); tm3.albedo_color = Color(0.80, 0.65, 0.10); ts.material_override = tm3; tr.get_parent().add_child(ts)
			var cl2 := MeshInstance3D.new(); var cb2 := BoxMesh.new(); cb2.size = Vector3(60, 0.3, 14); cl2.mesh = cb2; cl2.position = Vector3(-8, 6.6, 0)
			var cm2 := StandardMaterial3D.new(); cm2.albedo_color = Color(0.72, 0.72, 0.75); cm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cl2.material_override = cm2; tr.get_parent().add_child(cl2)
	if OS.get_environment("HIDEN") != "":
		for idn in OS.get_environment("HIDEN").split(","):
			var hn = _findn(tr, "empty_%s" % idn)
			if hn != null: hn.visible = false
			else: print("HIDEN missing ", idn)
	var byname := {}
	var stk := [tr]
	while stk.size() > 0:
		var nn: Node = stk.pop_back()
		for c in nn.get_children(): stk.append(c)
		byname[String(nn.name)] = nn
		if excl.has(String(nn.name)): continue
		if nn is MeshInstance3D and nn.mesh and nn.visible:
			var m2 := _clipmesh(nn.mesh, nn.global_transform, cut, nn)
			if m2.get_surface_count() == 0: continue
			var ni := MeshInstance3D.new(); ni.mesh = m2; half.add_child(ni)
	for sp in dmods:
		for k in ["A", "B"]:
			var g := Node3D.new(); g.name = "leaf_%s_%s" % [sp["name"], k]
			g.set_meta("dir", 1.0 if k == "A" else -1.0); g.set_meta("side", sp["side"])
			for id in sp["skin"]:
				var nd = byname.get("empty_%d" % id)
				if nd == null: continue
				var m3 := _clipmesh(nd.mesh, nd.global_transform, sp["c"] if k == "B" else 1e9, nd, false) if k == "B" else _clipmesh(nd.mesh, nd.global_transform, sp["c"], nd, true)
				if m3.get_surface_count() == 0: continue
				var n3 := MeshInstance3D.new(); n3.mesh = m3; g.add_child(n3)
			for id in sp[k]:
				var nd = byname.get("empty_%d" % id)
				if nd == null: continue
				var m4 := _clipmesh(nd.mesh, nd.global_transform, 1e9, nd)
				if m4.get_surface_count() == 0: continue
				var n4 := MeshInstance3D.new(); n4.mesh = m4; g.add_child(n4)
			half.add_child(g)
	tr.get_parent().remove_child(tr); tr.queue_free()
	if OS.get_environment("PROBE") == "2": _surfprobe(half)
	if OS.get_environment("PROBE") == "1": _rayprobe(half)
	if OS.get_environment("DOORFIX") == "1": _doorfix(half)
	add_child(half)
	var mir := half.duplicate()
	mir.transform = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)), Vector3(2.0 * cut, 0, 0))
	add_child(mir)
func _interior(bb: AABB):
	var cx := bb.get_center().x
	var x0 := cx - 8.35; var x1 := cx + 8.35
	var fy := float(OS.get_environment("FLOORY")) if OS.get_environment("FLOORY") != "" else 1.05
	var fl := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(x1 - x0, 0.04, 2.34)
	fl.mesh = bm; fl.position = Vector3(cx, fy - 0.02, 0.0)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.30, 0.30, 0.31); fm.roughness = 0.55; fm.metallic = 0.0
	fl.material_override = fm; fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fl)
	var cy := float(OS.get_environment("CEILY")) if OS.get_environment("CEILY") != "" else 3.35
	var cl := MeshInstance3D.new(); var cb := BoxMesh.new(); cb.size = Vector3(x1 - x0, 0.03, 2.34)
	cl.mesh = cb; cl.position = Vector3(cx, cy + 0.03, 0.0)
	var clm := StandardMaterial3D.new(); clm.albedo_color = Color(0.55, 0.56, 0.55); clm.roughness = 0.8
	cl.material_override = clm; cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(cl)
	for zz in [-0.5, 0.5]:
		var st := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(x1 - x0 - 1.2, 0.015, 0.14)
		st.mesh = sm; st.position = Vector3(cx, cy + 0.005, zz)
		var em := StandardMaterial3D.new(); em.albedo_color = Color(0.95, 0.96, 0.95); em.emission_enabled = true; em.emission = Color(1.0, 0.97, 0.9); em.emission_energy_multiplier = 3.0
		st.material_override = em; st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(st)
	for i in 6:
		var o := OmniLight3D.new(); o.position = Vector3(x0 + 1.6 + i * (x1 - x0 - 3.2) / 5.0, cy - 0.35, 0.0)
		o.omni_range = 4.2; o.light_energy = 1.2; o.light_color = Color(1.0, 0.97, 0.92); o.shadow_enabled = false; add_child(o)
	if OS.get_environment("INT2") == "1": _props(x0, x1, fy, cy)
	if OS.get_environment("INT3") == "1" and OS.get_environment("INT4") != "1": _bob((x0 + x1) * 0.5, fy, (x1 - x0) * 0.5)
	if OS.get_environment("INT4") == "1": _spec((x0 + x1) * 0.5, fy, (x1 - x0) * 0.5)
func _bx(par: Node, pos: Vector3, sz: Vector3, mat: Material, rot := Vector3.ZERO):
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = sz; m.mesh = b; m.position = pos; m.rotation_degrees = rot
	m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(m); return m
func _cyl(par: Node, pos: Vector3, r: float, h: float, mat: Material, rot := Vector3.ZERO):
	var m := MeshInstance3D.new(); var b := CylinderMesh.new(); b.top_radius = r; b.bottom_radius = r; b.height = h; b.radial_segments = 10; b.rings = 1; m.mesh = b; m.position = pos; m.rotation_degrees = rot
	m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(m); return m
func _props(x0: float, x1: float, fy: float, cy: float):
	var seat := StandardMaterial3D.new(); seat.albedo_color = Color(0.58, 0.64, 0.70); seat.roughness = 0.45
	var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.78, 0.78, 0.76); steel.metallic = 0.55; steel.roughness = 0.35
	var hand := StandardMaterial3D.new(); hand.albedo_color = Color(0.72, 0.73, 0.74); hand.metallic = 0.5; hand.roughness = 0.35
	var pan := StandardMaterial3D.new(); pan.albedo_color = Color(0.10, 0.11, 0.12); pan.roughness = 0.4
	var grn := StandardMaterial3D.new(); grn.albedo_color = Color(0.2, 0.8, 0.35); grn.emission_enabled = true; grn.emission = Color(0.2, 0.8, 0.35); grn.emission_energy_multiplier = 1.5
	var segs := [[x0 + 0.15, -15.22], [-13.72, -11.28], [-9.78, -6.08], [-4.58, -2.14], [-0.64, x1 - 0.15]]
	var rail_y := fy + 2.05
	for sg in segs:
		var a: float = sg[0]; var b: float = sg[1]; var L := b - a; var xc := (a + b) * 0.5
		for sd in [-1.0, 1.0]:
			_bx(self, Vector3(xc, fy + 0.46, sd * 0.95), Vector3(L, 0.07, 0.46), seat)
			_bx(self, Vector3(xc, fy + 0.66, sd * 1.14), Vector3(L, 0.38, 0.05), seat, Vector3(sd * -8.0, 0, 0))
			_bx(self, Vector3(xc, fy + 0.25, sd * 1.0), Vector3(L, 0.4, 0.36), seat)
			_cyl(self, Vector3(xc, rail_y, sd * 0.52), 0.019, L, steel, Vector3(0, 0, 90))
			for e in [a, b]:
				_cyl(self, Vector3(e, (fy + cy) * 0.5, sd * 0.66), 0.02, cy - fy, steel)
				_cyl(self, Vector3(e, fy + 0.95, sd * 0.84), 0.016, 0.36, steel, Vector3(90, 0, 0))
			var n := int(L / 0.62)
			for i in n:
				var hx := a + (i + 0.5) * L / n
				_bx(self, Vector3(hx, rail_y - 0.1, sd * 0.52), Vector3(0.012, 0.2, 0.012), hand)
				_bx(self, Vector3(hx - 0.045, rail_y - 0.23, sd * 0.52), Vector3(0.012, 0.15, 0.012), hand, Vector3(0, 0, -32))
				_bx(self, Vector3(hx + 0.045, rail_y - 0.23, sd * 0.52), Vector3(0.012, 0.15, 0.012), hand, Vector3(0, 0, 32))
				_bx(self, Vector3(hx, rail_y - 0.31, sd * 0.52), Vector3(0.1, 0.012, 0.012), hand)
	for dx in [-14.47, -10.53, -5.33, -1.39]:
		for sd in [-1.0, 1.0]:
			_bx(self, Vector3(dx, fy + 1.85, sd * 1.15), Vector3(0.7, 0.1, 0.02), pan)
			_bx(self, Vector3(dx, fy + 1.85, sd * 1.14), Vector3(0.6, 0.012, 0.02), grn)
func _bob(cx: float, fy: float, half: float):
	var k := 0.1843
	var root = load("res://cs/cairo-subway.glb").instantiate()
	add_child(root)
	root.scale = Vector3(k, k, k); root.position = Vector3(cx, fy, 0.15 * k)
	var seat := StandardMaterial3D.new(); seat.albedo_color = Color(0.58, 0.64, 0.70); seat.roughness = 0.5; seat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.80, 0.80, 0.78); steel.metallic = 0.45; steel.roughness = 0.35
	var hand := StandardMaterial3D.new(); hand.albedo_color = Color(0.74, 0.75, 0.76); hand.metallic = 0.45; hand.roughness = 0.35
	var lim := half / k
	var hl := []
	var st := [root]
	while st.size() > 0:
		var n: Node = st.pop_back()
		for c in n.get_children(): st.append(c)
		if not (n is MeshInstance3D and n.mesh): continue
		var ab: AABB = root.global_transform.affine_inverse() * (n.global_transform * n.get_aabb())
		var mn := ""
		for i in n.mesh.get_surface_count():
			var m = n.mesh.surface_get_material(i); mn += (String(m.resource_name) if m else "")
		var keep := mn in ["Plastic", "PCP_Metal", "steal.001"]
		if mn == "LH_Blue" and abs(ab.get_center().x) < lim: hl.append(ab)
		if not keep or ab.end.x < -lim or ab.position.x > lim: n.visible = false; continue
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.material_override = seat if mn == "Plastic" else steel
	for ab in hl:
		var c: Vector3 = ab.get_center(); var h: float = ab.size.y
		_bx(root, c + Vector3(0, -h * 0.5 + 0.04, 0), Vector3(0.07, 0.07, ab.size.z), hand)
		for sg in [-1.0, 1.0]:
			_bx(root, c + Vector3(0, 0.0, sg * ab.size.z * 0.25), Vector3(0.07, h * 1.0, 0.07), hand, Vector3(sg * -28.0, 0, 0))
func _spseg(root: Node3D, sp: Node3D, zlo: float, zhi: float, tx: float, fy: float, k: float, mats: Dictionary, stats: Array):
	var zc := (zlo + zhi) * 0.5
	var rb := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)).scaled(Vector3(k, k, k))
	var st := [sp]
	while st.size() > 0:
		var n: Node = st.pop_back()
		for c in n.get_children(): st.append(c)
		if not (n is MeshInstance3D and n.mesh): continue
		var nm := String(n.name)
		var mname := ""
		var m0 = n.mesh.surface_get_material(0)
		if m0: mname = String(m0.resource_name)
		if not (mname in ["bench", "benchinside", "bench_under", "Bars"]): continue
		if nm.begins_with("Sweep_7"): continue
		var cyl := nm.begins_with("Cylinder")
		var ceil := nm.begins_with("Sweep_") and not nm.begins_with("Sweep_1") and mname == "Bars"
		var xf: Transform3D = sp.global_transform.affine_inverse() * n.global_transform
		var ar = n.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
		var rem := {}; var nv := PackedVector3Array(); var nn := PackedVector3Array(); var ni := PackedInt32Array()
		var wv := PackedVector3Array(); wv.resize(vs.size())
		for i in vs.size(): wv[i] = xf * vs[i]
		for t in range(0, ix.size(), 3):
			var a := ix[t]; var b := ix[t + 1]; var c2 := ix[t + 2]
			var zcen := (wv[a].z + wv[b].z + wv[c2].z) / 3.0
			if zcen < zlo or zcen > zhi: continue
			if OS.get_environment("CPOLE") != "0" and mname == "Bars":
				var zf2 := -(wv[a].x + wv[b].x + wv[c2].x) / 3.0 * k
				if absf(zf2) < float(OS.get_environment("CPZ") if OS.get_environment("CPZ") != "" else "0.3"): continue
			for q in [a, b, c2]:
				if not rem.has(q):
					rem[q] = nv.size()
					var p3: Vector3 = wv[q]
					var yy := (p3.y + 4.0) * k
					if cyl: yy *= 1.12
					if ceil: yy += 0.27
					var vx := (p3.z - zc) * k
					if OS.get_environment("DGAP") != "0":
						var gx := vx + tx
						var sesh := float(OS.get_environment("SESH") if OS.get_environment("SESH") != "" else "0.0")
						if sesh < 0.0:
							for dcx in [-14.47, -10.53, -5.33, -1.39]:
								if gx < dcx + 2.4 and gx > dcx + 1.0:
									var w2 := clampf(((dcx + 2.4) - gx) / 0.25, 0.0, 1.0)
									gx += sesh * w2; vx += sesh * w2; break
						if sesh > 0.0:
							for dcx in [-14.47, -10.53, -5.33, -1.39]:
								if gx > dcx - 2.4 and gx < dcx - 1.0:
									var w := clampf((gx - (dcx - 2.4)) / 0.25, 0.0, 1.0)
									gx += sesh * w; vx += sesh * w; break
						for dcx in [-14.47, -10.53, -5.33, -1.39]:
							if absf(gx - dcx) < 1.12: vx = (dcx + (1.12 if gx > dcx else -1.12)) - tx
					nv.append(Vector3(vx, yy, -p3.x * k))
					nn.append(Vector3(ns[q].z, ns[q].y, -ns[q].x) if ns.size() > q else Vector3.UP)
				ni.append(rem[q])
		if OS.get_environment("SEMIR") == "1":
			var ni2 := PackedInt32Array()
			var zlo2 := 1.12; var zhi2 := float(OS.get_environment("SEZ") if OS.get_environment("SEZ") != "" else "1.75")
			for t in range(0, ni.size(), 3):
				var gx0: float = (nv[ni[t]].x + nv[ni[t+1]].x + nv[ni[t+2]].x) / 3.0 + tx
				var drop := false
				for dcx in [-14.47, -10.53, -5.33, -1.39]:
					if gx0 > dcx - zhi2 and gx0 < dcx - zlo2 + 0.005: drop = true
				if not drop: ni2.append(ni[t]); ni2.append(ni[t+1]); ni2.append(ni[t+2])
			var base := nv.size()
			var addv := PackedVector3Array(); var addn := PackedVector3Array(); var addi := PackedInt32Array()
			for t in range(0, ni.size(), 3):
				var gx1: float = (nv[ni[t]].x + nv[ni[t+1]].x + nv[ni[t+2]].x) / 3.0 + tx
				for dcx in [-14.47, -10.53, -5.33, -1.39]:
					if gx1 > dcx + zlo2 - 0.005 and gx1 < dcx + zhi2:
						var k0 := base + addv.size()
						for q in 3:
							var v0: Vector3 = nv[ni[t+q]]; var n0: Vector3 = nn[ni[t+q]]
							addv.append(Vector3(2.0 * (dcx - tx) - v0.x, v0.y, v0.z)); addn.append(Vector3(-n0.x, n0.y, n0.z))
						addi.append(k0); addi.append(k0 + 2); addi.append(k0 + 1)
			nv.append_array(addv); nn.append_array(addn); ni2.append_array(addi); ni = ni2
		if ni.size() == 0: continue
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = nv; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_INDEX] = ni
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mats["seat" if mname == "bench" or mname == "benchinside" or (mname == "bench_under" and OS.get_environment("SBASE") != "1") else "steel"]
		mi.position = Vector3(tx, fy, 0); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi); stats[0] += ni.size() / 3
func _spec(cx: float, fy: float, half: float):
	var k := 0.00616
	var sp: Node3D = load("res://sp/subway.glb").instantiate()
	add_child(sp)
	var seat := StandardMaterial3D.new(); seat.albedo_color = Color(0.58, 0.64, 0.70) if OS.get_environment("SEATC") != "1" else Color(0.40, 0.53, 0.70); seat.roughness = 0.5; seat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.80, 0.80, 0.78); steel.metallic = 0.45; steel.roughness = 0.35; steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mats := {"seat": seat, "steel": steel}
	var stats := [0]
	var root := Node3D.new(); add_child(root)
	var zA := Vector2(float(OS.get_environment("SPA0")) if OS.get_environment("SPA0") != "" else -1130.0, float(OS.get_environment("SPA1")) if OS.get_environment("SPA1") != "" else -690.0)
	var zB := Vector2(float(OS.get_environment("SPB0")) if OS.get_environment("SPB0") != "" else -520.0, float(OS.get_environment("SPB1")) if OS.get_environment("SPB1") != "" else -75.0)
	_spseg(root, sp, zB.x, zB.y, cx - 4.57, fy, k, mats, stats)
	_spseg(root, sp, zA.x, zA.y, cx + 4.57, fy, k, mats, stats)
	_spseg(root, sp, zB.x, zB.y, cx, fy, k, mats, stats)
	var hand := StandardMaterial3D.new(); hand.albedo_color = Color(0.74, 0.75, 0.76); hand.metallic = 0.45; hand.roughness = 0.35
	var ry := fy + 2.05
	for tx in [cx - 4.57, cx, cx + 4.57]:
		for sd in [-1.0, 1.0]:
			_cyl(root, Vector3(tx, ry, sd * 0.55), 0.017, 2.6, hand, Vector3(0, 0, 90))
			for i in 4:
				var hx: float = tx - 0.93 + i * 0.62
				_cyl(root, Vector3(hx, ry - 0.09, sd * 0.55), 0.006, 0.18, hand)
				_cyl(root, Vector3(hx - 0.05, ry - 0.22, sd * 0.55), 0.007, 0.17, hand, Vector3(0, 0, -17))
				_cyl(root, Vector3(hx + 0.05, ry - 0.22, sd * 0.55), 0.007, 0.17, hand, Vector3(0, 0, 17))
				_cyl(root, Vector3(hx, ry - 0.30, sd * 0.55), 0.007, 0.11, hand, Vector3(0, 0, 90))
	if OS.get_environment("WINF") == "1": _winframes(root)
	if OS.get_environment("DFRM2") == "1": _doorframes2(root)
	elif OS.get_environment("DFRM") != "0": _doorframes(root)
	print("SPTRIS ", stats[0])
	sp.queue_free()
func _dbx(root: Node3D, pos: Vector3, sz: Vector3, mat: Material):
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = sz; mi.mesh = b; mi.position = pos; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)
func _rrpts(w: float, h: float, r: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cs := [Vector2(w / 2 - r, h / 2 - r), Vector2(-w / 2 + r, h / 2 - r), Vector2(-w / 2 + r, -h / 2 + r), Vector2(w / 2 - r, -h / 2 + r)]
	for ci in 4:
		for k in n + 1:
			var a: float = (ci * 90.0 + k * 90.0 / n) * PI / 180.0
			pts.append(cs[ci] + Vector2(cos(a), sin(a)) * r)
	return pts
func _rring(root: Node3D, c: Vector3, sd: float, wi: float, hi: float, ri: float, bw: float, dep: float, mat: Material):
	var n := 8
	var pi_ := _rrpts(wi, hi, ri, n); var po := _rrpts(wi + 2 * bw, hi + 2 * bw, ri + bw, n)
	var vs := PackedVector3Array(); var ix := PackedInt32Array(); var nm := PackedVector3Array()
	var m := pi_.size()
	# layers: 0 inner base, 1 inner top (raised), 2 outer top, 3 outer base. Raised toward the car interior (-sd z)
	for L in 4:
		for i in m:
			var p: Vector2 = pi_[i] if L < 2 else po[i]
			var zz: float = 0.0 if (L == 0 or L == 3) else -sd * dep
			vs.append(c + Vector3(p.x, p.y, zz)); nm.append(Vector3(0, 0, -sd))
	for i in m:
		var j := (i + 1) % m
		for pr in [[0, 1], [1, 2], [2, 3]]:
			var a: int = pr[0] * m + i; var b: int = pr[0] * m + j; var c2: int = pr[1] * m + j; var d: int = pr[1] * m + i
			ix.append_array([a, b, c2, a, c2, d])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_NORMAL] = nm; arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = am
	var mm := (mat as StandardMaterial3D).duplicate(); mm.cull_mode = BaseMaterial3D.CULL_DISABLED; mi.material_override = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)
func _doorframes2(root: Node3D):
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.80, 0.81, 0.82); wm.roughness = 0.6
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color(0.05, 0.05, 0.055); rm.roughness = 0.8
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.72, 0.73, 0.75); sm.metallic = 0.5; sm.roughness = 0.4
	var tm := StandardMaterial3D.new(); tm.albedo_color = Color(0.60, 0.61, 0.62); tm.metallic = 0.6; tm.roughness = 0.45
	for dcx in [-14.47, -10.53, -5.33, -1.39]:
		for sd in [1.0, -1.0]:
			var zi: float = 1.23 if sd > 0 else -1.344
			var zr: float = zi - sd * 0.02
			# thin dark seam only
			_dbx(root, Vector3(dcx, 2.08, zr), Vector3(0.028, 2.0, 0.02), rm)
			# white raised reveal around the opening (leaf ends up recessed behind it)
			var zw: float = zi - sd * 0.04
			_dbx(root, Vector3(dcx - 1.0, 2.08, zi - sd * 0.06), Vector3(0.16, 2.06, 0.12), wm)
			_dbx(root, Vector3(dcx + 1.0, 2.08, zi - sd * 0.06), Vector3(0.16, 2.06, 0.12), wm)
			_dbx(root, Vector3(dcx, 3.12, zi - sd * 0.06), Vector3(2.16, 0.14, 0.12), wm)
			if OS.get_environment("WSUR") == "2":
				var omat := StandardMaterial3D.new(); omat.albedo_color = Color(0.73, 0.51, 0.20); omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				var gmat := StandardMaterial3D.new(); gmat.albedo_color = Color(0.05, 0.05, 0.06); gmat.roughness = 0.6
				for wx in [-0.45, 0.45]:
					_rring(root, Vector3(dcx + wx, 2.50, zi - sd * 0.004), sd, 0.57, 0.83, 0.15, 0.09, 0.006, omat)
					_rring(root, Vector3(dcx + wx, 2.50, zi - sd * 0.010), sd, 0.57, 0.83, 0.15, 0.022, 0.008, gmat)
				# handle lugs
				for lx in [-0.09, 0.09]:
					_dbx(root, Vector3(dcx + lx, 1.95, zi - sd * 0.012), Vector3(0.018, 0.07, 0.015), gmat)
			if OS.get_environment("WSUR") == "1":
				var ymat := StandardMaterial3D.new(); ymat.albedo_color = Color(0.86, 0.66, 0.16); ymat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				for wx in [-0.45, 0.45]:
					_rring(root, Vector3(dcx + wx, 2.50, zi - sd * 0.005), sd, 0.60, 0.85, 0.14, 0.07, 0.02, ymat)
			if OS.get_environment("STAN") == "1":
				var stm := StandardMaterial3D.new(); stm.albedo_color = Color(0.80, 0.78, 0.74); stm.metallic = 0.5; stm.roughness = 0.3
				var fyy := 1.05; var cyy := 3.35
				for ex in [-1.0, 1.0]:
					var sx: float = dcx + ex * 1.22
					var sz: float = zi - sd * 0.19
					_cyl(root, Vector3(sx, (fyy + cyy) * 0.5, sz), 0.021, cyy - fyy, stm)
					# flanges floor and ceiling
					_cyl(root, Vector3(sx, fyy + 0.01, sz), 0.04, 0.02, stm)
					_cyl(root, Vector3(sx, cyy - 0.01, sz), 0.04, 0.02, stm)
					# wall brackets at three heights
					for by in [1.6, 2.3, 3.0]:
						_dbx(root, Vector3(sx, by, zi - sd * 0.10), Vector3(0.03, 0.03, 0.14), stm)
					# rail from the pole across to the seat end pole, at hip height
					var zl: float = 0.0 - sd * 0.0
					_cyl(root, Vector3(sx, 2.0, (sz + sd * 0.84) * 0.5), 0.016, absf(sz - sd * 0.84), stm, Vector3(90, 0, 0))
			# kick plate on the leaves
			if OS.get_environment("KICK") == "1":
				_dbx(root, Vector3(dcx, 1.16, zi - sd * 0.015), Vector3(1.82, 0.17, 0.012), sm)
				# ribbed threshold on the floor
				_dbx(root, Vector3(dcx, 1.04, zi - sd * 0.14), Vector3(1.88, 0.02, 0.30), tm)
				for ri in range(8):
					_dbx(root, Vector3(dcx, 1.056, zi - sd * (0.03 + ri * 0.035)), Vector3(1.88, 0.006, 0.012), sm)
func _winframes(root: Node3D):
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.80, 0.81, 0.82); wm.roughness = 0.6; wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.05, 0.05, 0.06); gm.roughness = 0.7
	var bays := [[-12.5, 1.52], [-7.95, 2.72], [-3.36, 1.52]]
	for b in bays:
		for sd in [1.0, -1.0]:
			var zb: float = 1.03 if sd > 0 else -1.13
			var cc := Vector3(b[0], 2.52, zb)
			var wi: float = b[1]
			_rring(root, cc, sd, wi + 0.05, 0.95, 0.10, 0.075, 0.07, wm)
			_rring(root, cc, sd, wi, 0.90, 0.09, 0.025, 0.075, gm)
			# sill ledge
			_dbx(root, Vector3(b[0], 2.52 - 0.45 - 0.045, zb - sd * 0.07), Vector3(wi + 0.2, 0.03, 0.16), wm)
func _doorframes(root: Node3D):
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.05, 0.05, 0.055); fm.roughness = 0.6
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color(0.04, 0.04, 0.045); rm.roughness = 0.8
	var ym := StandardMaterial3D.new(); ym.albedo_color = Color(0.80, 0.52, 0.04); ym.roughness = 0.5
	for dcx in [-14.47, -10.53, -5.33, -1.39]:
		for sd in [1.0, -1.0]:
			var zi: float = 1.23 if sd > 0 else -1.344
			var zf: float = zi - sd * 0.045
			var zr: float = zi - sd * 0.02
			# frame: two jambs, header
			_dbx(root, Vector3(dcx - 0.94, 2.08, zf), Vector3(0.10, 2.06, 0.09), fm)
			_dbx(root, Vector3(dcx + 0.94, 2.08, zf), Vector3(0.10, 2.06, 0.09), fm)
			_dbx(root, Vector3(dcx, 3.12, zf), Vector3(1.99, 0.10, 0.09), fm)
			# seam between leaves and leaf edge strips
			_dbx(root, Vector3(dcx, 2.08, zr), Vector3(0.075, 2.0, 0.06), rm)
			_dbx(root, Vector3(dcx - 0.89, 2.08, zr), Vector3(0.03, 2.0, 0.035), rm)
			_dbx(root, Vector3(dcx + 0.89, 2.08, zr), Vector3(0.03, 2.0, 0.035), rm)
			# threshold
			_dbx(root, Vector3(dcx, 1.06, zr), Vector3(1.9, 0.05, 0.07), fm)
func _cabin(bb: AABB, xf: Transform3D):
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(bb.size.x - 6.0, bb.size.y * 0.52, bb.size.z - 0.25)
	mi.mesh = bm
	var cm := StandardMaterial3D.new(); cm.cull_mode = BaseMaterial3D.CULL_FRONT
	cm.albedo_color = Color(0.05, 0.065, 0.085); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.emission_enabled = false
	mi.material_override = cm
	mi.transform = xf * Transform3D(Basis(), Vector3(bb.get_center().x, bb.position.y + bb.size.y * 0.55, bb.get_center().z))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
func _ready():
	var tr = load("res://assets/train_orig.glb").instantiate()
	add_child(tr)
	var acc := [null]
	_aabb(tr, acc)
	basey = (acc[0] as AABB).position.y
	_mat(tr)
	if OS.get_environment("NONUM") != "1":
		var ni := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.55, 0.175); ni.mesh = qm
		var nmat := StandardMaterial3D.new(); nmat.albedo_texture = ImageTexture.create_from_image(Image.load_from_file("res://num.png"))
		nmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; nmat.alpha_scissor_threshold = 0.5; nmat.roughness = 0.6; nmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ni.material_override = nmat; ni.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ni.position = Vector3(1.465, 1.47, 0.0); ni.rotation_degrees = Vector3(0, 90, 0)
		tr.add_child(ni)
	var bb: AABB = acc[0]
	print("TRAINBB ", bb)
	if OS.get_environment("DBGCOL") == "1": _dbgcol(tr)
	if OS.get_environment("GLASSD") == "1": _glassdark(tr)
	if OS.get_environment("HOLES") == "1": _holes(tr, bb.get_center().x)
	if OS.get_environment("MIDCAR") == "1": _midcar(tr, bb)
	if OS.get_environment("DUMP") == "1":
		var st2 := [tr]
		while st2.size() > 0:
			var nn: Node = st2.pop_back()
			for c in nn.get_children(): st2.append(c)
			if nn is MeshInstance3D and nn.mesh:
				var ab: AABB = nn.global_transform * nn.get_aabb()
				for i in nn.mesh.get_surface_count():
					var mm = nn.mesh.surface_get_material(i)
					var mn := String(mm.resource_name) if mm != null else ""
					if mn in ["[Color M08]", "[Color A06]", "[Color M03]", "[Color_003]", "m l 1", "Steve_Edges"] and ab.end.x > 1.0 and ab.position.y > 0.5 and ab.position.y < 2.0:
						print("DUMP ", mn, " ", nn.name, " pos ", ab.position, " size ", ab.size)
	if OS.get_environment("RAYS") == "1":
		var ms := []
		var st3 := [tr]
		while st3.size() > 0:
			var nn: Node = st3.pop_back()
			for c in nn.get_children(): st3.append(c)
			if nn is MeshInstance3D and nn.mesh and nn.visible: ms.append(nn)
		var rows := ""
		for yy in [0.7, 0.9, 1.1, 1.3, 1.5, 1.7, 1.9, 2.1, 2.3]:
			rows = ""
			for zz in [-1.0, -0.7, -0.4, -0.2, 0.0, 0.2, 0.4, 0.7, 1.0]:
				var best := -99.0; var bn := Vector3.ZERO; var bm := ""
				for mi in ms:
					var xf: Transform3D = mi.global_transform
					var ab: AABB = xf * mi.get_aabb()
					if zz < ab.position.z or zz > ab.end.z or yy < ab.position.y or yy > ab.end.y or ab.end.x < best: continue
					var f: PackedVector3Array = mi.mesh.get_faces()
					for k in range(0, f.size(), 3):
						var a: Vector3 = xf * f[k]; var b: Vector3 = xf * f[k+1]; var c2: Vector3 = xf * f[k+2]
						var r = Geometry3D.ray_intersects_triangle(Vector3(5.0, yy, zz), Vector3(-1, 0, 0), a, b, c2)
						if r != null and r.x > best:
							best = r.x; bn = (b - a).cross(c2 - a).normalized(); bm = mi.name
				rows += "%.2f(%.2f) " % [best, bn.x]
			print("RAYROW y=", yy, " ", rows)
		get_tree().quit()
		return
	var gap := 0.5
	var xfs := [Transform3D()]
	if OS.get_environment("INT") != "1": _cabin(bb, Transform3D())
	else: _interior(bb)
	if OS.get_environment("NCARS") != "1":
		var c2: Node3D = tr.duplicate()
		var cx := bb.position.x
		var xf := Transform3D(Basis(Vector3.UP, PI), Vector3(2.0*cx - gap, 0, 2.0*bb.get_center().z))
		add_child(c2); c2.transform = xf
		_cabin(bb, xf)
		var bb2: AABB = xf * bb
		bb = bb.merge(bb2)
		print("SET BB ", bb)
	ctr = bb.get_center()
	rad = bb.size.length() * (0.6 if OS.get_environment("NCARS") != "1" else 1.0)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(300, 300)
	fl.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.32, 0.32, 0.33); fm.roughness = 0.85; fm.metallic = 0.0
	fl.material_override = fm
	fl.position = Vector3(ctr.x, bb.position.y - 0.02, ctr.z)
	add_child(fl)
	var env := Environment.new()
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.35, 0.5, 0.75); sm.sky_horizon_color = Color(0.85, 0.85, 0.9); sm.ground_horizon_color = Color(0.5, 0.5, 0.5); sm.ground_bottom_color = Color(0.1, 0.1, 0.1)
	sky.sky_material = sm
	env.sky = sky; env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true; env.glow_intensity = 0.5
	if OS.get_environment("CFIX") == "1":
		env.glow_intensity = 0.12; env.ambient_light_energy = 0.38; env.tonemap_white = 6.0
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 25, 0); sun.light_energy = (2.0 if OS.get_environment("CFIX") == "1" else 2.4); sun.shadow_enabled = true
	sun.directional_shadow_max_distance = rad * 3.0
	if OS.get_environment("SHFIX") == "1":
		sun.directional_shadow_max_distance = rad * 1.3
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.shadow_bias = 0.03; sun.shadow_normal_bias = 1.5; sun.shadow_blur = 1.2
		sun.directional_shadow_fade_start = 1.0
	if OS.get_environment("NOSH") == "1": sun.shadow_enabled = false
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 215, 0); fill.light_energy = 0.6
	add_child(fill)
	cam = Camera3D.new(); cam.fov = 45; cam.far = 2000; add_child(cam)
	cam.current = true
	_place(0.0)
func _place(u: float):
	var e: PackedStringArray = OS.get_environment("TVIEW").split(",")
	if mode == "side":
		cam.position = ctr + Vector3(0, rad*0.05, rad*0.75)
		cam.look_at(ctr)
	elif mode == "still" and OS.get_environment("INCAM") != "":
		var ic := OS.get_environment("INCAM").split(",")
		cam.fov = float(ic[6]) if ic.size() > 6 else 70.0; cam.near = 0.05
		cam.position = Vector3(float(ic[0]), float(ic[1]), float(ic[2]))
		cam.look_at(Vector3(float(ic[3]), float(ic[4]), float(ic[5])))
	elif mode == "still":
		var a := deg_to_rad(float(e[0])); var r := rad*float(e[1]); var h := float(e[2])
		var off := Vector3.ZERO
		if OS.get_environment("OFFS") != "":
			var oo := OS.get_environment("OFFS").split(",")
			off = Vector3(float(oo[0]), float(oo[1]), float(oo[2]))
		cam.position = ctr + off + Vector3(sin(a)*r, h, cos(a)*r)
		cam.look_at(ctr + off + Vector3(0, float(e[3]) if e.size() > 3 else 0.0, 0))
	else:
		var a := u * TAU
		var r := rad * lerpf(0.55, 0.35, 0.5 - 0.5*cos(u*TAU*2.0))
		cam.position = ctr + Vector3(sin(a)*r, rad*0.1 + rad*0.04*sin(u*TAU*2.0), cos(a)*r)
		cam.look_at(ctr)
func _process(d: float):
	fr += 1
	if OS.get_environment("DANIM") == "1" and fr == 2:
		dside = float(OS.get_environment("DSIDE")) if OS.get_environment("DSIDE") != "" else 1.0
		_setdoors(float(OS.get_environment("DOPEN")) if OS.get_environment("DOPEN") != "" else 0.0)
	if OS.get_environment("DFRAMES") != "":
		var nf := int(OS.get_environment("DFRAMES"))
		if fr >= 6:
			var k := fr - 6
			if k >= 1:
				get_viewport().get_texture().get_image().save_png("%s/f%04d.png" % [OS.get_environment("DDIR"), k - 1])
			if k >= nf + 1:
				get_tree().quit()
				return
			var tt := float(k) / 30.0
			var o := 0.0
			if tt < 0.5: o = 0.0
			elif tt < 1.7: o = smoothstep(0.0, 1.0, (tt - 0.5) / 1.2)
			elif tt < 2.9: o = 1.0
			elif tt < 4.1: o = 1.0 - smoothstep(0.0, 1.0, (tt - 2.9) / 1.2)
			dside = float(OS.get_environment("DSIDE")) if OS.get_environment("DSIDE") != "" else 1.0
			_setdoors(o)
		return
	if mode == "still" or mode == "side":
		if fr == 8:
			get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
			get_tree().quit()
	if mode == "orbit" or mode == "":
		t += d
		_place(fmod(t / 24.0, 1.0))
var fr := 0
func _physics_process(_d):
	pass
func _notification(w):
	pass
