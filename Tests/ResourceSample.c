// Read only the two installed AmberBar processes. CPU ticks use the same
// clock as mach_absolute_time, so percentages are independent of tick rate.
#include <stdio.h>
#include <stdlib.h>
#include <libproc.h>
#include <mach/mach_time.h>
#include <unistd.h>
#include <string.h>
#include <sys/resource.h>
int main(int argc, char **argv) {
    if (argc!=4) return 2;
    pid_t p[2]={atoi(argv[1]),atoi(argv[2])};
    int seconds=atoi(argv[3]);
    const char *paths[]={"/Applications/AmberBar.app/Contents/MacOS/AmberBar","/Library/PrivilegedHelperTools/local.magsafe.amber"};
    struct rusage_info_v2 start[2]={0};
    uint64_t t0=mach_absolute_time();
    for(int t=0;t<=seconds;t+=30){
        for(int i=0;i<2;i++){
            char path[PROC_PIDPATHINFO_MAXSIZE]={0};
            if (proc_pidpath(p[i],path,sizeof path)<=0 || strcmp(path,paths[i])) {
                if (i==0) return 1;
                continue;
            }
            struct rusage_info_v2 s={0};
            if (proc_pid_rusage(p[i],RUSAGE_INFO_V2,(rusage_info_t*)&s)!=0){
                if(t==0 && i==1) puts("Helper counters restricted. Use process CPU totals instead.");
                if(i==0) return 1;
                continue;
            }
            if(t==0) start[i]=s;
            double cpu=(s.ri_user_time-start[i].ri_user_time)+(s.ri_system_time-start[i].ri_system_time);
            printf("%3ds %-6s avg %.4f%% footprint %.2f MiB idle wakeups %llu interrupts %llu\n",t,i?"helper":"app",100*cpu/(mach_absolute_time()-t0),s.ri_phys_footprint/1048576.,s.ri_pkg_idle_wkups-start[i].ri_pkg_idle_wkups,s.ri_interrupt_wkups-start[i].ri_interrupt_wkups);
        }
        fflush(stdout);
        if(t<seconds) sleep(30);
    }
    return 0;
}
