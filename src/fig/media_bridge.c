/* keep audio and font data alive while native code uses it */
#include <SDL3/SDL.h>
#include <SDL3_ttf/SDL_ttf.h>
#include <math.h>
#include <string.h>

typedef struct { SDL_AudioSpec spec; Uint8 *data; Uint32 len; } FigSound;
typedef struct {
 SDL_AudioStream *stream;
 Uint8 *data;
 int len, pos, repeats;
 bool stopped;
} FigVoice;

void *fig_sound_load(const char *path) {
 FigSound *s=SDL_calloc(1,sizeof(*s));
 if(!s) return NULL;
 if(!SDL_LoadWAV(path,&s->spec,&s->data,&s->len)) { SDL_free(s); return NULL; }
 if(s->len>0x7fffffffU) { SDL_free(s->data); SDL_free(s); SDL_SetError("WAV is too large"); return NULL; }
 return s;
}
void *fig_tone(float frequency,float seconds) {
 if(frequency<=0 || seconds<=0 || seconds>60 || frequency>22050) {
   SDL_SetError("Tone requires frequency 0..22050 Hz and duration 0..60 seconds"); return NULL;
 }
 FigSound *s=SDL_calloc(1,sizeof(*s));
 if(!s) return NULL;
 s->spec.format=SDL_AUDIO_F32; s->spec.channels=1; s->spec.freq=44100;
 int n=(int)(seconds*44100);
 s->len=(Uint32)n*sizeof(float);
 s->data=SDL_malloc(s->len);
 if(!s->data) { SDL_free(s); return NULL; }
 float *f=(float*)s->data;
 for(int i=0;i<n;i++) {
   float envelope=fminf(1.0f,fminf(i/220.0f,(n-1-i)/220.0f));
   f[i]=0.2f*envelope*sinf(6.28318530718f*frequency*i/44100.0f);
 }
 return s;
}
static void SDLCALL feed(void *userdata,SDL_AudioStream *stream,int amount,int total) {
 (void)total;
 FigVoice *v=userdata;
 while(amount>0 && !v->stopped && v->len>0) {
   if(v->pos>=v->len) {
     if(v->repeats==0) break;
     if(v->repeats>0) --v->repeats;
     v->pos=0;
   }
   int n=v->len-v->pos;
   if(n>amount) n=amount;
   if(!SDL_PutAudioStreamData(stream,v->data+v->pos,n)) break;
   v->pos+=n; amount-=n;
 }
}
void *fig_voice(void *sound,int repeats,float gain) {
 FigSound *s=sound;
 if(!SDL_InitSubSystem(SDL_INIT_AUDIO)) return NULL;
 FigVoice *v=SDL_calloc(1,sizeof(*v));
 if(!v) { SDL_QuitSubSystem(SDL_INIT_AUDIO); return NULL; }
 v->len=(int)s->len; v->repeats=repeats;
 v->data=SDL_malloc(s->len);
 if(!v->data) goto error;
 SDL_memcpy(v->data,s->data,s->len);
 v->stream=SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK,&s->spec,feed,v);
 if(!v->stream) goto error;
 if(!SDL_SetAudioStreamGain(v->stream,gain) || !SDL_ResumeAudioStreamDevice(v->stream)) {
   SDL_DestroyAudioStream(v->stream); goto error;
 }
 return v;
error:
 SDL_free(v->data); SDL_free(v); SDL_QuitSubSystem(SDL_INIT_AUDIO); return NULL;
}
bool fig_voice_pause(void *p,bool pause) {
 FigVoice *v=p;
 return pause?SDL_PauseAudioStreamDevice(v->stream):SDL_ResumeAudioStreamDevice(v->stream);
}
bool fig_voice_gain(void *p,float gain) { return SDL_SetAudioStreamGain(((FigVoice*)p)->stream,gain); }
void fig_voice_stop(void *p) {
 FigVoice *v=p;
 SDL_PauseAudioStreamDevice(v->stream);
 SDL_LockAudioStream(v->stream);
 v->stopped=true;
 SDL_ClearAudioStream(v->stream);
 SDL_UnlockAudioStream(v->stream);
}
bool fig_voice_done(void *p) {
 FigVoice *v=p;
 SDL_LockAudioStream(v->stream);
 bool done=v->stopped || (v->pos>=v->len && v->repeats==0 && SDL_GetAudioStreamQueued(v->stream)==0);
 SDL_UnlockAudioStream(v->stream);
 return done;
}
void *fig_font(const char *path,float size) {
 if(!TTF_Init()) return NULL;
 TTF_Font *f=TTF_OpenFont(path,size);
 if(!f) TTF_Quit();
 return f;
}
bool fig_measure(void *font,const char *text,int *w,int *h) {
 return TTF_GetStringSize(font,text,0,w,h);
}
void *fig_text(void *font,const char *text,Uint8 r,Uint8 g,Uint8 b,Uint8 a) {
 SDL_Color c={r,g,b,a};
 SDL_Surface *s=TTF_RenderText_Blended(font,text,0,c);
 if(!s) return NULL;
 SDL_Surface *out=SDL_ConvertSurface(s,SDL_PIXELFORMAT_RGBA32);
 SDL_DestroySurface(s);
 return out;
}
void fig_media_destroy(int kind,void *p) {
 if(kind==5) { FigSound *s=p; SDL_free(s->data); SDL_free(s); }
 if(kind==6) {
   FigVoice *v=p; SDL_DestroyAudioStream(v->stream); SDL_free(v->data); SDL_free(v);
   SDL_QuitSubSystem(SDL_INIT_AUDIO);
 }
 if(kind==7) { TTF_CloseFont(p); TTF_Quit(); }
}

/* Copy font data into an SDL-owned stream so its lifetime follows the font. */
void *fig_font_data(const char *data, size_t len, float size) {
 if(!TTF_Init()) return NULL;
 SDL_IOStream *io=SDL_IOFromDynamicMem();
 if(!io) { TTF_Quit(); return NULL; }
 if(SDL_WriteIO(io,data,len)!=len || SDL_SeekIO(io,0,SDL_IO_SEEK_SET)<0) {
   SDL_CloseIO(io); TTF_Quit(); return NULL;
 }
 TTF_Font *font=TTF_OpenFontIO(io,true,size);
 if(!font) TTF_Quit();
 return font;
}
