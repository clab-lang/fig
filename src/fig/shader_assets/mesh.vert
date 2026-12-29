#version 450
layout(location = 0) in vec3 position;
layout(location = 1) in vec3 normal;
layout(set = 1, binding = 0) uniform Transform { mat4 mvp; mat4 model; } t;
layout(location = 0) out vec3 worldNormal;
void main() {
  worldNormal = transpose(inverse(mat3(t.model))) * normal;
  gl_Position = t.mvp * vec4(position, 1.0);
}
