/* depth-tested triangle meshes on top of sdl gpu */
#ifndef FIG_MESH_BRIDGE_H
#define FIG_MESH_BRIDGE_H
#include <string.h>
#include <SDL3/SDL.h>
#include <SDL3/SDL_gpu.h>
static inline unsigned fm_depth_format(void *d) {
  const SDL_GPUTextureFormat wanted[2]={SDL_GPU_TEXTUREFORMAT_D32_FLOAT,SDL_GPU_TEXTUREFORMAT_D24_UNORM};
  for(int i=0;i<2;i++)
    if(SDL_GPUTextureSupportsFormat(d,wanted[i],SDL_GPU_TEXTURETYPE_2D,SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET))
      return wanted[i];
  return SDL_GPU_TEXTUREFORMAT_D16_UNORM;
}
static inline void *fm_depth(void *d,unsigned w,unsigned h) {
  SDL_GPUTextureCreateInfo i={0};
  i.type=SDL_GPU_TEXTURETYPE_2D; i.format=(SDL_GPUTextureFormat)fm_depth_format(d);
  i.usage=SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET;
  i.width=w; i.height=h; i.layer_count_or_depth=1; i.num_levels=1; i.sample_count=SDL_GPU_SAMPLECOUNT_1;
  return SDL_CreateGPUTexture(d,&i);
}
/* vertices are six floats: position then normal */
static inline void *fm_pipeline(void *d,void *vs,void *fs) {
  SDL_GPUVertexBufferDescription buffer={0};
  buffer.slot=0; buffer.pitch=6*sizeof(float); buffer.input_rate=SDL_GPU_VERTEXINPUTRATE_VERTEX;
  SDL_GPUVertexAttribute attributes[2]={{0}};
  attributes[0].location=0; attributes[0].format=SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3;
  attributes[1].location=1; attributes[1].format=SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3;
  attributes[1].offset=3*sizeof(float);
  SDL_GPUColorTargetDescription color={0};
  color.format=SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM;
  SDL_GPUGraphicsPipelineCreateInfo i={0};
  i.vertex_shader=vs; i.fragment_shader=fs; i.primitive_type=SDL_GPU_PRIMITIVETYPE_TRIANGLELIST;
  i.vertex_input_state.vertex_buffer_descriptions=&buffer;
  i.vertex_input_state.num_vertex_buffers=1;
  i.vertex_input_state.vertex_attributes=attributes;
  i.vertex_input_state.num_vertex_attributes=2;
  i.rasterizer_state.cull_mode=SDL_GPU_CULLMODE_BACK;
  i.rasterizer_state.front_face=SDL_GPU_FRONTFACE_COUNTER_CLOCKWISE;
  i.rasterizer_state.enable_depth_clip=true;
  i.depth_stencil_state.enable_depth_test=true;
  i.depth_stencil_state.enable_depth_write=true;
  i.depth_stencil_state.compare_op=SDL_GPU_COMPAREOP_LESS;
  i.target_info.color_target_descriptions=&color; i.target_info.num_color_targets=1;
  i.target_info.has_depth_stencil_target=true;
  i.target_info.depth_stencil_format=(SDL_GPUTextureFormat)fm_depth_format(d);
  return SDL_CreateGPUGraphicsPipeline(d,&i);
}
static inline void *fm_vertices(void *d,const void *data,unsigned bytes) {
  SDL_GPUBufferCreateInfo bi={0}; bi.size=bytes; bi.usage=SDL_GPU_BUFFERUSAGE_VERTEX;
  SDL_GPUTransferBufferCreateInfo ti={0}; ti.size=bytes; ti.usage=SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD;
  SDL_GPUBuffer *buffer=SDL_CreateGPUBuffer(d,&bi);
  SDL_GPUTransferBuffer *transfer=SDL_CreateGPUTransferBuffer(d,&ti);
  SDL_GPUCommandBuffer *cmd=NULL;
  bool ok=false;
  if(buffer && transfer) {
    void *mapped=SDL_MapGPUTransferBuffer(d,transfer,false);
    if(mapped) {
      memcpy(mapped,data,bytes); SDL_UnmapGPUTransferBuffer(d,transfer);
      cmd=SDL_AcquireGPUCommandBuffer(d);
      if(cmd) {
        SDL_GPUCopyPass *pass=SDL_BeginGPUCopyPass(cmd);
        SDL_GPUTransferBufferLocation src={transfer,0};
        SDL_GPUBufferRegion dst={buffer,0,bytes};
        SDL_UploadToGPUBuffer(pass,&src,&dst,false);
        SDL_EndGPUCopyPass(pass);
        ok=SDL_SubmitGPUCommandBuffer(cmd);
      }
    }
  }
  if(transfer) SDL_ReleaseGPUTransferBuffer(d,transfer);
  if(!ok && buffer) { SDL_ReleaseGPUBuffer(d,buffer); buffer=NULL; }
  return buffer;
}
static inline void *fm_begin(void *cmd,void *target,void *depth,float r,float g,float b,float a) {
  SDL_GPUColorTargetInfo color={0};
  color.texture=target; color.clear_color=(SDL_FColor){r,g,b,a};
  color.load_op=SDL_GPU_LOADOP_CLEAR; color.store_op=SDL_GPU_STOREOP_STORE;
  SDL_GPUDepthStencilTargetInfo z={0};
  z.texture=depth; z.clear_depth=1.0f;
  z.load_op=SDL_GPU_LOADOP_CLEAR; z.store_op=SDL_GPU_STOREOP_DONT_CARE;
  z.stencil_load_op=SDL_GPU_LOADOP_DONT_CARE; z.stencil_store_op=SDL_GPU_STOREOP_DONT_CARE;
  return SDL_BeginGPURenderPass(cmd,&color,1,&z);
}
static inline void fm_draw(void *cmd,void *pass,void *pipeline,void *vertices,unsigned count,
                           const void *transform,const void *surface) {
  SDL_BindGPUGraphicsPipeline(pass,pipeline);
  SDL_GPUBufferBinding binding={vertices,0};
  SDL_BindGPUVertexBuffers(pass,0,&binding,1);
  SDL_PushGPUVertexUniformData(cmd,0,transform,32*sizeof(float));
  SDL_PushGPUFragmentUniformData(cmd,0,surface,8*sizeof(float));
  SDL_DrawGPUPrimitives(pass,count,1,0,0);
}
#endif
