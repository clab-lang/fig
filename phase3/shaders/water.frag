#version 450
// vary color channels over time to make ripples
layout(location=0) in vec2 uv;
layout(location=0) out vec4 color;
layout(set=3,binding=0,std140) uniform Water { vec4 params; };
void main() {
  float wave=sin(uv.x*24.0+params.x)*cos(uv.y*17.0-params.x);
  color=vec4(0.02,0.25+wave*params.y,0.65+wave*params.y,1);
}
