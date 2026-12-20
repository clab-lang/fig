/* translate buffer bindings and submission fences into sdl gpu calls */
#ifndef FIG_GPU_BRIDGE_H
#define FIG_GPU_BRIDGE_H
#include <SDL3/SDL.h>
#include <SDL3/SDL_gpu.h>
static inline void *fg_device(const char *driver, unsigned formats, bool debug) {
  if (!SDL_InitSubSystem(SDL_INIT_VIDEO)) return NULL;
  SDL_GPUDevice *d = SDL_CreateGPUDevice(formats, debug, driver);
  if (!d) SDL_QuitSubSystem(SDL_INIT_VIDEO);
  return d;
}
static inline void fg_destroy_device(void *d) {
  SDL_DestroyGPUDevice(d);
  SDL_QuitSubSystem(SDL_INIT_VIDEO);
}
static inline void *fg_buffer(void *d, unsigned size, unsigned usage) {
  SDL_GPUBufferCreateInfo i = {0}; i.size=size; i.usage=usage;
  return SDL_CreateGPUBuffer(d,&i);
}
static inline unsigned fg_storage_usage(void) {
  return SDL_GPU_BUFFERUSAGE_COMPUTE_STORAGE_READ | SDL_GPU_BUFFERUSAGE_COMPUTE_STORAGE_WRITE |
         SDL_GPU_BUFFERUSAGE_GRAPHICS_STORAGE_READ;
}
static inline void *fg_transfer(void *d, unsigned size, bool download) {
  SDL_GPUTransferBufferCreateInfo i = {0}; i.size=size;
  i.usage=download?SDL_GPU_TRANSFERBUFFERUSAGE_DOWNLOAD:SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD;
  return SDL_CreateGPUTransferBuffer(d,&i);
}
static inline void *fg_map(void *d, void *t, bool cycle) { return SDL_MapGPUTransferBuffer(d,t,cycle); }
static inline void fg_unmap(void *d, void *t) { SDL_UnmapGPUTransferBuffer(d,t); }
static inline void *fg_kernel(void *d,const void *code,size_t len,const char *entry,unsigned format,
                              unsigned ro,unsigned rw,unsigned uniforms,unsigned x,unsigned y,unsigned z) {
  SDL_GPUComputePipelineCreateInfo i={0};
  i.code=code; i.code_size=len; i.entrypoint=entry; i.format=format;
  i.num_readonly_storage_buffers=ro; i.num_readwrite_storage_buffers=rw; i.num_uniform_buffers=uniforms;
  i.threadcount_x=x; i.threadcount_y=y; i.threadcount_z=z;
  return SDL_CreateGPUComputePipeline(d,&i);
}
static inline bool fg_dispatch(void *cmd,void *kernel,void **ro,unsigned nr,void **rw,unsigned nw,
                               unsigned x,unsigned y,unsigned z) {
  SDL_GPUStorageBufferReadWriteBinding bindings[32] = {{0}};
  if(nw>32) return false;
  for(unsigned i=0;i<nw;i++) bindings[i].buffer=rw[i];
  SDL_GPUComputePass *p=SDL_BeginGPUComputePass(cmd,NULL,0,nw?bindings:NULL,nw);
  if(!p) return false;
  SDL_BindGPUComputePipeline(p,kernel);
  if(nr) SDL_BindGPUComputeStorageBuffers(p,0,(SDL_GPUBuffer *const *)ro,nr);
  SDL_DispatchGPUCompute(p,x,y,z);
  SDL_EndGPUComputePass(p);
  return true;
}
static inline bool fg_upload(void *cmd,void *transfer,void *buffer,unsigned offset,unsigned size) {
  SDL_GPUCopyPass *p=SDL_BeginGPUCopyPass(cmd); if(!p) return false;
  SDL_GPUTransferBufferLocation src={transfer,0};
  SDL_GPUBufferRegion dst={buffer,offset,size};
  SDL_UploadToGPUBuffer(p,&src,&dst,false); SDL_EndGPUCopyPass(p); return true;
}
static inline bool fg_download(void *cmd,void *buffer,void *transfer,unsigned offset,unsigned size) {
  SDL_GPUCopyPass *p=SDL_BeginGPUCopyPass(cmd); if(!p) return false;
  SDL_GPUBufferRegion src={buffer,offset,size};
  SDL_GPUTransferBufferLocation dst={transfer,0};
  SDL_DownloadFromGPUBuffer(p,&src,&dst); SDL_EndGPUCopyPass(p); return true;
}
static inline bool fg_copy(void *cmd,void *src,void *dst,unsigned so,unsigned off,unsigned size) {
  SDL_GPUCopyPass *p=SDL_BeginGPUCopyPass(cmd); if(!p) return false;
  SDL_GPUBufferLocation a={src,so}, b={dst,off};
  SDL_CopyGPUBufferToBuffer(p,&a,&b,size,false); SDL_EndGPUCopyPass(p); return true;
}
static inline bool fg_wait(void *d,void *f) {
  SDL_GPUFence *fence=f; return SDL_WaitForGPUFences(d,true,&fence,1);
}
static inline bool fg_supports_driver(unsigned format, const char *name) {
  if (!SDL_InitSubSystem(SDL_INIT_VIDEO)) return false;
  bool supported=SDL_GPUSupportsShaderFormats(format,name);
  SDL_QuitSubSystem(SDL_INIT_VIDEO);
  return supported;
}
static inline const char *fg_device_name(void *d) {
#if SDL_VERSION_ATLEAST(3,4,0)
  SDL_PropertiesID p=SDL_GetGPUDeviceProperties(d);
  return SDL_GetStringProperty(p,SDL_PROP_GPU_DEVICE_NAME_STRING,"unknown");
#else
  return "unavailable before SDL 3.4";
#endif
}
#endif
