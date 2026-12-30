#import <OpenGLES/EAGL.h>
#import <QuartzCore/CAEAGLLayer.h>
#include "../d3d8gl/src/cd3d_common.h"
#include <pthread.h>
extern "C" void PhoneFirstFrame();
extern CAEAGLLayer *PhoneLayer();
static EAGLContext *context;
static GLuint target,colorBuffer,depthBuffer;
static GLint width,height;
unsigned PhoneFBO(){return target;}
namespace cd3d {
GLCaps g_glcaps;
void Egl_SetRenderThread(){ }
bool Egl_IsRenderThread(){return pthread_main_np()!=0;}
void Egl_MakeCurrent(){if(context)[EAGLContext setCurrentContext:context];}
bool Egl_Init(){
 if(!Egl_IsRenderThread())return false;
 if(!context)context=[[EAGLContext alloc] initWithAPI:kEAGLRenderingAPIOpenGLES3];
 if(!context||![EAGLContext setCurrentContext:context])return false;
 glGetIntegerv(GL_MAX_TEXTURE_SIZE,&g_glcaps.maxTexSize);
 g_glcaps.forceCpuDxt=true;
 return true;
}
bool Egl_IsReady(){return context!=nil;}
bool Egl_HasWindow(){return target!=0;}
int Egl_SurfaceWidth(){return width;}
int Egl_SurfaceHeight(){return height;}
void Egl_DetachWindow(){
 if(!context)return;
 Egl_MakeCurrent();glDeleteFramebuffers(1,&target);glDeleteRenderbuffers(1,&depthBuffer);
 glDeleteRenderbuffers(1,&colorBuffer);target=colorBuffer=depthBuffer=0;width=height=0;
}
bool Egl_AttachWindow(ANativeWindow* w){
 if(!w||!PhoneLayer()||!Egl_Init())return false;
 Egl_DetachWindow();
 glGenFramebuffers(1,&target);glBindFramebuffer(GL_FRAMEBUFFER,target);
 glGenRenderbuffers(1,&colorBuffer);glBindRenderbuffer(GL_RENDERBUFFER,colorBuffer);
 if(![context renderbufferStorage:GL_RENDERBUFFER fromDrawable:PhoneLayer()]){Egl_DetachWindow();return false;}
 glGetRenderbufferParameteriv(GL_RENDERBUFFER,GL_RENDERBUFFER_WIDTH,&width);
 glGetRenderbufferParameteriv(GL_RENDERBUFFER,GL_RENDERBUFFER_HEIGHT,&height);
 glFramebufferRenderbuffer(GL_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_RENDERBUFFER,colorBuffer);
 glGenRenderbuffers(1,&depthBuffer);glBindRenderbuffer(GL_RENDERBUFFER,depthBuffer);
 glRenderbufferStorage(GL_RENDERBUFFER,GL_DEPTH24_STENCIL8,width,height);
 glFramebufferRenderbuffer(GL_FRAMEBUFFER,GL_DEPTH_STENCIL_ATTACHMENT,GL_RENDERBUFFER,depthBuffer);
 if(glCheckFramebufferStatus(GL_FRAMEBUFFER)!=GL_FRAMEBUFFER_COMPLETE){Egl_DetachWindow();return false;}
 return true;
}
bool Egl_Swap(){
 if(!target||!CynexPlatform_HasFocus())return false;
 glBindRenderbuffer(GL_RENDERBUFFER,colorBuffer);
 bool ok=[context presentRenderbuffer:GL_RENDERBUFFER];
 static bool presented=false;
 if(ok&&!presented){presented=true;PhoneFirstFrame();}
 return ok;
}
}

