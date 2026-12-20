#version 450
// cover the viewport with a single oversized triangle
layout(location=0) out vec2 uv;
void main() {
  vec2 p=vec2((gl_VertexIndex<<1)&2,gl_VertexIndex&2);
  uv=p;
  gl_Position=vec4(p.x*2.0-1.0,1.0-p.y*2.0,0,1);
}
