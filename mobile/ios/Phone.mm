#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/CAEAGLLayer.h>
#import <AudioToolbox/AudioToolbox.h>
#include "CynexInput.h"
#include "CynexPlatform.h"
#include "Touch.hpp"
#include <deque>
#include <string>
#include <mutex>
#include <unistd.h>
#include <signal.h>
#include <os/proc.h>
#include "Memory.h"
extern "C" int PhoneMemory(struct sysinfo* out){
 out->mem_unit=1;
 out->totalram=NSProcessInfo.processInfo.physicalMemory;
 out->freeram=os_proc_available_memory();
 return 0;
}
struct HINSTANCE__;
int WinMain(HINSTANCE__*,HINSTANCE__*,char*,int);
extern "C" void CynexGdi_SetFontDirectory(const char*);
extern "C" void CynexPy_SetHome(const char*);
extern "C" int Py_NoSiteFlag,Py_IgnoreEnvironmentFlag;
extern "C" void CynexLogBacktrace(const char*){}
@interface GameView:UIView<UIKeyInput>
@end
static GameView *view;
static int width,height,rw,rh,mx,my;
static bool active,done,held;
static unsigned inputEpoch;
static UIImageView *mic;
extern "C" unsigned PhoneInputEpoch(){return inputEpoch;}
extern "C" void PhoneHudMic(int visible){
 if(!mic && visible){
  mic=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"mic.fill"]];
  mic.contentMode=UIViewContentModeCenter;
  mic.tintColor=[UIColor colorWithRed:1 green:.83 blue:.45 alpha:1];
  mic.backgroundColor=[UIColor colorWithRed:.20 green:.025 blue:.015 alpha:.88];
  mic.layer.borderColor=mic.tintColor.CGColor;mic.layer.borderWidth=1;
  mic.layer.cornerRadius=15;mic.userInteractionEnabled=NO;
  mic.isAccessibilityElement=NO;
  [view addSubview:mic];
 }
 mic.frame=CGRectMake(view.bounds.size.width*.72-15,view.bounds.size.height-34,30,30);
 mic.hidden=!visible;
}
static std::string path,clip;
extern "C" int PhoneCoordinate(double,double,int);
static PhoneContacts fingers;
static CynexWindowCallback changed;
struct Message {uint32_t msg;uintptr_t w;intptr_t l;};
static std::deque<Message> queue;
static std::mutex guardQ;
CAEAGLLayer *PhoneLayer(){return (CAEAGLLayer*)view.layer;}
void CynexPlatform_Init(android_app*){}
android_app* CynexPlatform_GetApp(){return nullptr;}
ANativeWindow* CynexPlatform_GetWindow(){return reinterpret_cast<ANativeWindow*>((__bridge void*)view);}
int CynexPlatform_GetWidth(){return rw>0?rw:width;}
int CynexPlatform_GetHeight(){return rh>0?rh:height;}
void CynexPlatform_SetRenderSize(int w,int h){rw=w;rh=h;}
int CynexPlatform_GetScreenWidth(){return width;}
int CynexPlatform_GetScreenHeight(){return height;}
int CynexPlatform_HasFocus(){return active;}
int CynexPlatform_IsDestroyRequested(){return done;}
void CynexPlatform_SetWindowCallback(CynexWindowCallback cb){changed=cb;}
void CynexPlatform_PumpEvents(int ms){
 @autoreleasepool {
  CFRunLoopRunInMode(kCFRunLoopDefaultMode,ms<0?.05:ms*.001,true);
  while(!active&&!done)CFRunLoopRunInMode(kCFRunLoopDefaultMode,.05,true);
 }
}
void CynexPlatform_PostMessage(uint32_t m,uintptr_t w,intptr_t l){
 std::lock_guard<std::mutex> lock(guardQ);
 if(m==0x200&&!queue.empty()&&queue.back().msg==m)queue.pop_back();
 queue.push_back({m,w,l});
}
int CynexPlatform_PeekMessage(uint32_t*m,uintptr_t*w,intptr_t*l,int remove){
 std::lock_guard<std::mutex> lock(guardQ);
 if(queue.empty())return 0;
 auto e=queue.front();*m=e.msg;*w=e.w;*l=e.l;if(remove)queue.pop_front();return 1;
}
int CynexPlatform_GetMousePos(int*x,int*y){*x=mx;*y=my;return 1;}
void CynexPlatform_MarkCursorRead(){}
void CynexPlatform_SetMousePos(int x,int y){mx=x;my=y;}
int CynexPlatform_IsVKeyDown(int k){return k==1&&held;}
void CynexPlatform_OpenURL(const char*){} // Offline lab: refuse external links.
void CynexPlatform_Vibrate(int ms){if(ms>0)AudioServicesPlaySystemSound(kSystemSoundID_Vibrate);}
void CynexPlatform_ShowKeyboard(int show){dispatch_async(dispatch_get_main_queue(),^{if(show)[view becomeFirstResponder];else [view resignFirstResponder];});}
void CynexPlatform_SetClipboardText(const char*s){clip=s?s:"";}
const char* CynexPlatform_GetClipboardText(){return clip.c_str();}
const char* CynexPlatform_GetDataPath(){return path.c_str();}
const char* CynexPlatform_GetDeviceId(){return "local-ios";}
void CynexPlatform_ShowMessage(const char* title,const char* text){
 NSString *a=title?[NSString stringWithUTF8String:title]:@"Cynex";
 NSString *b=text?[NSString stringWithUTF8String:text]:@"";
 dispatch_async(dispatch_get_main_queue(),^{
  UIAlertController *alert=[UIAlertController alertControllerWithTitle:a message:b preferredStyle:UIAlertControllerStyleAlert];
  [alert addAction:[UIAlertAction actionWithTitle:@"Tamam" style:UIAlertActionStyleDefault handler:nil]];
  [view.window.rootViewController presentViewController:alert animated:YES completion:nil];
 });
}
@implementation GameView
+(Class)layerClass{return [CAEAGLLayer class];}
-(BOOL)canBecomeFirstResponder{return YES;}
-(BOOL)hasText{return YES;}
-(void)deleteBackward{CynexPlatform_PostMessage(0x100,8,1);CynexPlatform_PostMessage(0x102,8,1);CynexPlatform_PostMessage(0x101,8,0);}
-(void)insertText:(NSString*)s{
 NSData *data=[s dataUsingEncoding:CFStringConvertEncodingToNSStringEncoding(kCFStringEncodingWindowsTurkish) allowLossyConversion:NO];
 const unsigned char *b=(const unsigned char*)data.bytes;
 for(NSUInteger i=0;i<data.length;++i)CynexPlatform_PostMessage(0x102,b[i]==10?13:b[i],1);
}
-(void)route:(NSSet*)touches phase:(int)p{
 for(UITouch *t in touches){
  uintptr_t key=(uintptr_t)(__bridge void*)t;
  int n=p==0?fingers.begin(key):fingers.find(key);if(n<0)continue;
  CGPoint pt=[t locationInView:self];
  int x=PhoneCoordinate(pt.x,self.bounds.size.width,CynexPlatform_GetWidth());
  int y=PhoneCoordinate(pt.y,self.bounds.size.height,CynexPlatform_GetHeight());
  if(p==0)CynexInput_TouchBegin(n,x,y);
  else if(p==1)CynexInput_TouchMove(n,x,y);
  else CynexInput_TouchEnd(n,x,y,p==3);
  if(n==fingers.primary){
   mx=x;my=y;held=p<2;
   CynexPlatform_PostMessage(p==0?0x201:p==1?0x200:0x202,held,((uint32_t)y<<16)|(x&65535));
  }
  if(p>=2)fingers.end(n);
 }
}
-(void)touchesBegan:(NSSet*)s withEvent:(UIEvent*)e{[self route:s phase:0];}
-(void)touchesMoved:(NSSet*)s withEvent:(UIEvent*)e{[self route:s phase:1];}
-(void)touchesEnded:(NSSet*)s withEvent:(UIEvent*)e{[self route:s phase:2];}
-(void)touchesCancelled:(NSSet*)s withEvent:(UIEvent*)e{++inputEpoch;[self route:s phase:3];}
@end
extern "C" bool PhoneIndexPacks();
static UIView *brand;
static UILabel *packLabel;
static UIProgressView *packBar;
static AVAudioPlayer *loadingAudio;
// App-owned, explicitly licensed local track only. No default soundtrack.
static void BeginPackDisplay(NSURL *licensedTrack=nil){
 if(!brand)return;
 UIImage *image=[UIImage imageWithContentsOfFile:[NSString stringWithUTF8String:(path+"/mobile/brand/loading.png").c_str()]];
 if(image){
  brand.layer.contents=(__bridge id)image.CGImage;
  brand.layer.contentsRect=CGRectMake(0,0,1,620.0/851);
  brand.layer.contentsGravity=kCAGravityResize;
 }
 CGFloat w=brand.bounds.size.width,h=brand.bounds.size.height;
 UIView *footer=[[UIView alloc] initWithFrame:CGRectMake(0,h*.78,w,h*.22)];
 footer.backgroundColor=[UIColor colorWithRed:.12 green:.012 blue:.01 alpha:.98];
 [brand addSubview:footer];
 packLabel=[[UILabel alloc] initWithFrame:CGRectMake(0,0,w,h*.14)];
 packLabel.textAlignment=NSTextAlignmentCenter;packLabel.textColor=UIColor.whiteColor;
 packLabel.text=@"Paketler taranýyor…";[footer addSubview:packLabel];
 packBar=[[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
 packBar.frame=CGRectMake(w*.14,h*.15,w*.72,4);
 packBar.progressTintColor=[UIColor colorWithRed:1 green:.63 blue:.13 alpha:1];
 [footer addSubview:packBar];
 if(licensedTrack.isFileURL){
  loadingAudio=[[AVAudioPlayer alloc] initWithContentsOfURL:licensedTrack error:nil];
  [loadingAudio play];
 }
}
static void ShowBrand(){
 UIImage *image=[UIImage imageWithContentsOfFile:[NSString stringWithUTF8String:(path+"/mobile/brand/splash.png").c_str()]];
 if(!image)return;
 brand=[[UIView alloc] initWithFrame:view.bounds];brand.userInteractionEnabled=NO;
 brand.layer.contents=(__bridge id)image.CGImage;
 brand.layer.contentsGravity=kCAGravityResizeAspect;
 brand.backgroundColor=UIColor.blackColor;
 [view addSubview:brand];
 [CATransaction flush];
}
extern "C" void PhonePackProgress(unsigned count,unsigned total){
 dispatch_async(dispatch_get_main_queue(),^{
  if(!total||!brand)return;
  packLabel.text=[NSString stringWithFormat:@"Taranan paketler  %u / %u",count,total];
  packBar.progress=(float)count/total;
 });
}
extern "C" void PhoneFirstFrame(){
 [brand removeFromSuperview];brand=nil;packBar=nil;packLabel=nil;
 [loadingAudio stop];loadingAudio=nil;
}
@interface App:UIResponder<UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation App
-(BOOL)application:(UIApplication*)app didFinishLaunchingWithOptions:(NSDictionary*)options{
 self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];
 UIViewController *root=[UIViewController new];
 view=[[GameView alloc]initWithFrame:self.window.bounds];view.multipleTouchEnabled=YES;
 view.contentScaleFactor=UIScreen.mainScreen.scale;view.opaque=YES;
 root.view.backgroundColor=UIColor.blackColor;
 [root.view addSubview:view];
 view.translatesAutoresizingMaskIntoConstraints=NO;
 UILayoutGuide *area=root.view.safeAreaLayoutGuide;
 [NSLayoutConstraint activateConstraints:@[
  [view.leadingAnchor constraintEqualToAnchor:area.leadingAnchor],
  [view.trailingAnchor constraintEqualToAnchor:area.trailingAnchor],
  [view.topAnchor constraintEqualToAnchor:area.topAnchor],
  [view.bottomAnchor constraintEqualToAnchor:area.bottomAnchor]]];
 self.window.rootViewController=root;[self.window makeKeyAndVisible];
 [root.view layoutIfNeeded];
 return YES;
}
-(void)applicationDidBecomeActive:(UIApplication*)app{
 active=true;CynexPlatform_PostMessage(0x1c,1,0);
 static bool started=false;if(started)return;started=true;
 dispatch_async(dispatch_get_main_queue(),^{
  width=view.bounds.size.width*view.contentScaleFactor;height=view.bounds.size.height*view.contentScaleFactor;
  NSString *folder=[NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,NSUserDomainMask,YES).firstObject stringByAppendingPathComponent:@"Cynex"];
  // A trusted local development container can supply Documents/files.
  if(![[NSFileManager defaultManager] fileExistsAtPath:folder]){
   folder=[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,NSUserDomainMask,YES).firstObject stringByAppendingPathComponent:@"files"];
  }
  path=folder.fileSystemRepresentation;
  bool folderMissing=chdir(path.c_str())!=0;
  if(!folderMissing)ShowBrand();
  if(folderMissing||access("mobile/10_root_1.zip",R_OK)||access("lib/encodings",R_OK)||access("data",R_OK)||access("mobile/11_locale_1.zip",R_OK)||access("fonts",R_OK)){
   CynexPlatform_ShowMessage("Cynex","Documents/files veya Application Support/Cynex eksik. mobile, lib, data ve fonts gerekli.");return;
  }

  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 600*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
  BeginPackDisplay();
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
   bool indexed=PhoneIndexPacks();
   dispatch_async(dispatch_get_main_queue(),^{
    if(!indexed){CynexPlatform_ShowMessage("Cynex","Oyun arsivleri okunamadi.");return;}
    packLabel.text=@"Oyun baþlatýlýyor…";
    if(done)return;
  signal(SIGPIPE,SIG_IGN);CynexGdi_SetFontDirectory((path+"/fonts").c_str());
  CynexPy_SetHome((path+"/lib").c_str());Py_NoSiteFlag=Py_IgnoreEnvironmentFlag=1;
  char args[]="";WinMain(nullptr,nullptr,args,1);done=true;
   });
  });
  });
 });
}
-(void)applicationWillResignActive:(UIApplication*)app{
 ++inputEpoch;PhoneHudMic(0);active=false;CynexInput_ReleaseAllKeys();
 for(int n=0;n<10;n++)if(fingers.id[n]){CynexInput_TouchEnd(n,0,0,1);fingers.end(n);}
 if(held)CynexPlatform_PostMessage(0x202,0,0);
 held=false;CynexPlatform_PostMessage(0x1c,0,0);
}
-(void)applicationWillTerminate:(UIApplication*)app{done=true;CynexPlatform_PostMessage(0x12,0,0);}
@end
int main(int argc,char**argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass([App class]));}}

