#include <wayland-client.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <linux/input-event-codes.h>
#include "vp.h"
static struct zwlr_virtual_pointer_manager_v1 *mgr; static struct wl_seat *seat;
static void g(void*d,struct wl_registry*r,uint32_t n,const char*i,uint32_t v){
 if(!strcmp(i,"zwlr_virtual_pointer_manager_v1")) mgr=wl_registry_bind(r,n,&zwlr_virtual_pointer_manager_v1_interface,1);
 if(!strcmp(i,"wl_seat")&&!seat) seat=wl_registry_bind(r,n,&wl_seat_interface,1);}
static void gr(void*d,struct wl_registry*r,uint32_t n){}
static const struct wl_registry_listener rl={g,gr};
static uint32_t t=1000;
int main(int c,char**v){
 struct wl_display*d=wl_display_connect(NULL); struct wl_registry*r=wl_display_get_registry(d);
 wl_registry_add_listener(r,&rl,NULL); wl_display_roundtrip(d);
 struct zwlr_virtual_pointer_v1*p=zwlr_virtual_pointer_manager_v1_create_virtual_pointer(mgr,seat);
 wl_display_roundtrip(d);
 for(int i=1;i<c;i++){
  if(!strcmp(v[i],"abs")){ int x=atoi(v[++i]),y=atoi(v[++i]); zwlr_virtual_pointer_v1_motion_absolute(p,t+=20,x,y,1920,1080); zwlr_virtual_pointer_v1_frame(p);}
  else if(!strcmp(v[i],"down")){ zwlr_virtual_pointer_v1_button(p,t+=20,BTN_LEFT,1); zwlr_virtual_pointer_v1_frame(p);}
  else if(!strcmp(v[i],"up")){ zwlr_virtual_pointer_v1_button(p,t+=20,BTN_LEFT,0); zwlr_virtual_pointer_v1_frame(p);}
  else if(!strcmp(v[i],"scroll")){ int n=atoi(v[++i]); zwlr_virtual_pointer_v1_axis(p,t+=20,0,wl_fixed_from_int(n*10)); zwlr_virtual_pointer_v1_frame(p);}
  else if(!strcmp(v[i],"sleep")){ wl_display_flush(d); usleep(atoi(v[++i])*1000);}
  wl_display_flush(d);
 }
 wl_display_roundtrip(d); return 0;}
