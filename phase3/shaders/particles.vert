#version 450
// expand each particle position into two triangles
layout(set=0,binding=0,std430) readonly buffer Positions { vec2 pos[]; };
layout(location=0) out vec2 local;
void main() {
  vec2 corners[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),
                            vec2(-1,-1),vec2(1,1),vec2(-1,1));
  local=corners[gl_VertexIndex];
  vec2 p=pos[gl_InstanceIndex]+local*0.015;
  gl_Position=vec4(p,0,1);
}
