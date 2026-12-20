/* record graphics passes and present through the device that owns the window */
#ifndef FIG_SHADER_BRIDGE_H
#define FIG_SHADER_BRIDGE_H
#include <SDL3/SDL.h>
#include <SDL3/SDL_gpu.h>
static inline void *fs_target(void *d,unsigned w,unsigned h) {
  SDL_GPUTextureCreateInfo i={0};
  i.type=SDL_GPU_TEXTURETYPE_2D; i.format=SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM;
  i.usage=SDL_GPU_TEXTUREUSAGE_COLOR_TARGET|SDL_GPU_TEXTUREUSAGE_SAMPLER;
  i.width=w; i.height=h; i.layer_count_or_depth=1; i.num_levels=1; i.sample_count=SDL_GPU_SAMPLECOUNT_1;
  return SDL_CreateGPUTexture(d,&i);
}
static inline void *fs_sampler(void *d,bool linear) {
  SDL_GPUSamplerCreateInfo i={0};
  i.min_filter=i.mag_filter=linear?SDL_GPU_FILTER_LINEAR:SDL_GPU_FILTER_NEAREST;
  i.mipmap_mode=SDL_GPU_SAMPLERMIPMAPMODE_NEAREST;
  i.address_mode_u=i.address_mode_v=i.address_mode_w=SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE;
  return SDL_CreateGPUSampler(d,&i);
}
static inline void *fs_shader(void *d,const void *code,size_t len,const char *entry,
                              bool fragment,unsigned samplers,unsigned storage,unsigned uniforms) {
  SDL_GPUShaderCreateInfo i={0};
  i.code=code; i.code_size=len; i.entrypoint=entry; i.format=SDL_GPU_SHADERFORMAT_SPIRV;
  i.stage=fragment?SDL_GPU_SHADERSTAGE_FRAGMENT:SDL_GPU_SHADERSTAGE_VERTEX;
  i.num_samplers=samplers; i.num_storage_buffers=storage; i.num_uniform_buffers=uniforms;
  return SDL_CreateGPUShader(d,&i);
}
static inline void *fs_pipeline(void *d,void *vs,void *fs,void *window) {
  SDL_GPUColorTargetDescription color={0};
  color.format=window?SDL_GetGPUSwapchainTextureFormat(d,window):SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM;
  SDL_GPUGraphicsPipelineCreateInfo i={0};
  i.vertex_shader=vs; i.fragment_shader=fs; i.primitive_type=SDL_GPU_PRIMITIVETYPE_TRIANGLELIST;
  i.target_info.color_target_descriptions=&color; i.target_info.num_color_targets=1;
  return SDL_CreateGPUGraphicsPipeline(d,&i);
}
static inline bool fs_render(void *cmd,void *pipe,void *target,void **textures,unsigned nt,void *sampler,
                             void **buffers,unsigned nb,unsigned vertices,unsigned instances,
                             float r,float g,float b,float a,bool clear,int cx,int cy,int cw,int ch) {
  if(nt>8 || nb>8) return false;
  SDL_GPUColorTargetInfo color={0};
  color.texture=target; color.clear_color=(SDL_FColor){r,g,b,a};
  color.load_op=clear?SDL_GPU_LOADOP_CLEAR:SDL_GPU_LOADOP_LOAD;
  color.store_op=SDL_GPU_STOREOP_STORE;
  SDL_GPURenderPass *pass=SDL_BeginGPURenderPass(cmd,&color,1,NULL);
  if(!pass) return false;
  if(pipe) {
    SDL_BindGPUGraphicsPipeline(pass,pipe);
    if(cw>0 && ch>0) { SDL_Rect clip={cx,cy,cw,ch}; SDL_SetGPUScissor(pass,&clip); }
    if(nt) {
      SDL_GPUTextureSamplerBinding bindings[8];
      for(unsigned i=0;i<nt;i++) { bindings[i].texture=textures[i]; bindings[i].sampler=sampler; }
      SDL_BindGPUFragmentSamplers(pass,0,bindings,nt);
    }
    if(nb) SDL_BindGPUVertexStorageBuffers(pass,0,(SDL_GPUBuffer *const *)buffers,nb);
    SDL_DrawGPUPrimitives(pass,vertices,instances,0,0);
  }
  SDL_EndGPURenderPass(pass);
  return true;
}
static inline void *fs_window(void *d,const char *title,int w,int h) {
  SDL_Window *win=SDL_CreateWindow(title,w,h,SDL_WINDOW_RESIZABLE|SDL_WINDOW_HIGH_PIXEL_DENSITY);
  if(!win) return NULL;
  if(!SDL_ClaimWindowForGPUDevice(d,win)) { SDL_DestroyWindow(win); return NULL; }
  return win;
}
static inline void fs_close_window(void *d,void *w) {
  SDL_ReleaseWindowFromGPUDevice(d,w); SDL_DestroyWindow(w);
}
static inline bool fs_present(void *d,void *w,void *pipe,void *source,void *sampler) {
  SDL_GPUCommandBuffer *cmd=SDL_AcquireGPUCommandBuffer(d);
  if(!cmd) return false;
  SDL_GPUTexture *texture=NULL;
  if(!SDL_WaitAndAcquireGPUSwapchainTexture(cmd,w,&texture,NULL,NULL)) {
    SDL_CancelGPUCommandBuffer(cmd); return false;
  }
  bool result=true;
  if(texture) {
    float identity[4]={0,1,0,0};
    SDL_PushGPUFragmentUniformData(cmd,0,identity,sizeof(identity));
    void *src=source;
    result=fs_render(cmd,pipe,texture,&src,1,sampler,NULL,0,3,1,0,0,0,1,true,0,0,0,0);
  }
  bool submitted=SDL_SubmitGPUCommandBuffer(cmd);
  return result && submitted;
}
static inline bool fs_download(void *cmd,void *target,void *transfer,unsigned w,unsigned h,unsigned pitch) {
  SDL_GPUCopyPass *p=SDL_BeginGPUCopyPass(cmd); if(!p) return false;
  SDL_GPUTextureRegion src={0}; src.texture=target; src.w=w; src.h=h; src.d=1;
  SDL_GPUTextureTransferInfo dst={transfer,0,pitch,h};
  SDL_DownloadFromGPUTexture(p,&src,&dst); SDL_EndGPUCopyPass(p); return true;
}
static inline bool fs_upload(void *cmd,void *target,void *transfer,unsigned w,unsigned h,unsigned pitch) {
  SDL_GPUCopyPass *p=SDL_BeginGPUCopyPass(cmd); if(!p) return false;
  SDL_GPUTextureTransferInfo src={transfer,0,pitch,h};
  SDL_GPUTextureRegion dst={0}; dst.texture=target; dst.w=w; dst.h=h; dst.d=1;
  SDL_UploadToGPUTexture(p,&src,&dst,false); SDL_EndGPUCopyPass(p); return true;
}
static inline void *fs_download_transfer(void *d,unsigned bytes) {
  SDL_GPUTransferBufferCreateInfo i={0}; i.size=bytes; i.usage=SDL_GPU_TRANSFERBUFFERUSAGE_DOWNLOAD;
  return SDL_CreateGPUTransferBuffer(d,&i);
}
/* the renderer alone owns the swapchain. only wrap textures from its device. */
static inline void *fs_renderer(void *device,void *window) {
#if SDL_VERSION_ATLEAST(3,4,0)
  return SDL_CreateGPURenderer(device,window);
#else
  SDL_SetError("gpuGame requires SDL 3.4"); return NULL;
#endif
}
static inline void *fs_wrap(void *renderer,void *device,void *texture,int w,int h) {
#if SDL_VERSION_ATLEAST(3,4,0)
  if (SDL_GetGPURendererDevice(renderer)!=device) {
    SDL_SetError("GPU renderer device mismatch"); return NULL;
  }
  SDL_PropertiesID props=SDL_CreateProperties();
  if (!props) return NULL;
  SDL_Texture *view=NULL;
  if (SDL_SetNumberProperty(props,SDL_PROP_TEXTURE_CREATE_FORMAT_NUMBER,SDL_PIXELFORMAT_RGBA32) &&
      SDL_SetNumberProperty(props,SDL_PROP_TEXTURE_CREATE_WIDTH_NUMBER,w) &&
      SDL_SetNumberProperty(props,SDL_PROP_TEXTURE_CREATE_HEIGHT_NUMBER,h) &&
      SDL_SetPointerProperty(props,SDL_PROP_TEXTURE_CREATE_GPU_TEXTURE_POINTER,texture))
    view=SDL_CreateTextureWithProperties(renderer,props);
  SDL_DestroyProperties(props);
  return view;
#else
  SDL_SetError("gpuGame requires SDL 3.4"); return NULL;
#endif
}
#endif
