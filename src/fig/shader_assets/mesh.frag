#version 450
layout(location = 0) in vec3 worldNormal;
layout(location = 0) out vec4 outColor;
layout(set = 3, binding = 0) uniform Surface { vec4 color; vec4 light; } s;
void main() {
  float diffuse = max(dot(normalize(worldNormal), normalize(s.light.xyz)), 0.0);
  outColor = vec4(s.color.rgb * (s.light.w + (1.0 - s.light.w) * diffuse), s.color.a);
}
