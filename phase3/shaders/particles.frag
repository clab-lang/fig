#version 450
// shade a particle using its local coordinates
layout(location=0) in vec2 local;
layout(location=0) out vec4 color;
void main() {
  if(dot(local,local)>1.0) discard;
  color=vec4(0.2,0.7,1.0,1.0);
}
