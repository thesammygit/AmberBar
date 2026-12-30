#include "Hardware.h"
#include <IOKit/IOKitLib.h>
#include <math.h>
#include <string.h>
typedef struct {
    uint32_t key;
    uint8_t reserved[24];
    uint32_t size, type;
    uint8_t attributes, padding[3], result, status, command, pad;
    uint32_t index;
    uint8_t bytes[32];
} Request;
_Static_assert(sizeof(Request)==80, "SMC request size");
#ifdef AMBER_SERVICE
static
#endif
uint32_t sensorOpen(void) {
    io_service_t s=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("AppleSMC"));
    if(!s) return 0;
    io_connect_t c=0;
    kern_return_t rc=IOServiceOpen(s,mach_task_self(),0,&c);
    IOObjectRelease(s);
    return rc ? 0 : c;
}
static int run(io_connect_t c, Request *in, Request *out){
    size_t n=sizeof *out;
    return c && IOConnectCallStructMethod(c,2,in,sizeof *in,out,&n)==0 && n==sizeof *out && !out->result;
}
static int light(int target){
    io_connect_t c=sensorOpen();
    if(!c) return -1;
    Request in={.key=0x41434c43,.command=9}, out={0};
    int result=-1;
    if(run(c,&in,&out) && out.size==1 && out.type==0x75693820) {
        in.size=1;
        in.command=5;
#ifdef AMBER_SERVICE
        if(target>=0){
            in.command=6;
            in.bytes[0]=(uint8_t)target;
        }
#endif
        if(run(c,&in,&out)) result=target>=0 ? 0 : out.bytes[0];
    }
    IOServiceClose(c);
    return result;
}
int32_t lightRead(void){ return light(-1); }
#ifdef AMBER_SERVICE
int32_t lightWrite(int32_t mode){
    if(mode!=0 && mode!=1 && mode!=4 && mode!=6) return -1;
    return light(mode);
}
#else
void sensorClose(uint32_t c){ if(c) IOServiceClose(c); }
double sensorRead(uint32_t c,const char *key){
    if(!c || !key || strlen(key)!=4 || !(key[0]=='T' || key[0]=='F')) return NAN;
    uint32_t k=0;
    for(int i=0;i<4;i++) k=(k<<8)|(uint8_t)key[i];
    Request in={.key=k,.command=9}, info={0}, val={0};
    if(!run(c,&in,&info) || info.size<1 || info.size>32) return NAN;
    in.command=5;
    in.size=info.size;
    if(!run(c,&in,&val)) return NAN;
    if(info.type==0x666c7420 && info.size==4){ float f; memcpy(&f,val.bytes,4); return f; }
    if(info.type==0x73703738 && info.size==2) return ((int8_t)val.bytes[0])+val.bytes[1]/256.;
    if(info.type==0x75693820 && info.size==1) return val.bytes[0];
    return NAN;
}
#endif
