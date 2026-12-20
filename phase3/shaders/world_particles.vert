#version 450
// read particle positions directly from compute and map each corner through the camera
layout(set=0,binding=0,std430) readonly buffer Positions { vec4 state[]; };
layout(set=1,binding=0,std140) uniform View { vec4 transform; };
layout(location=0) out vec2 local;
void main() {
  vec2 corners[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),
                            vec2(-1,-1),vec2(1,1),vec2(-1,1));
  local=corners[gl_VertexIndex];
  vec2 world=state[gl_InstanceIndex].xy+local*3.0;
  gl_Position=vec4(world*transform.xy+transform.zw,0,1);
}
