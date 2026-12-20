#version 450
// sample the source image using the filter selected by the host
layout(location=0) in vec2 uv;
layout(location=0) out vec4 color;
layout(set=2,binding=0) uniform sampler2D source;
layout(set=3,binding=0,std140) uniform Params { vec4 p; };
float noise(vec2 v) { return fract(sin(dot(v,vec2(12.9898,78.233)))*43758.5453); }
void main() {
  int mode=int(p.x);
  float strength=p.y, time=p.z;
  vec2 pos=uv;
  if(mode==3) pos=(floor(uv/max(strength,0.001))*max(strength,0.001))+0.5*max(strength,0.001);
  if(mode==4) pos.x+=sin(uv.y*20.0+time)*strength;
  vec4 c=texture(source,pos);
  if(mode==1) c.rgb=vec3(dot(c.rgb,vec3(0.2126,0.7152,0.0722)));
  if(mode==2) c.rgb*=vec3(strength,p.z,p.w);
  if(mode==5 || mode==6) {
    vec2 stepSize=1.0/vec2(textureSize(source,0));
    vec4 sum=vec4(0);
    for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++) {
      vec4 s=texture(source,pos+vec2(x,y)*stepSize*max(1.0,strength));
      if(mode==6) s.rgb=max(s.rgb-vec3(0.6),vec3(0));
      sum+=s;
    }
    if(mode==5) c=sum/9.0;
    else c.rgb+=sum.rgb/9.0*strength;
  }
  if(mode==7) c.rgb*=clamp(1.0-strength*dot(uv-0.5,uv-0.5)*2.0,0.0,1.0);
  if(mode==8) c.rgb+=vec3((noise(uv+time)-0.5)*strength);
  color=clamp(c,0.0,1.0);
}
