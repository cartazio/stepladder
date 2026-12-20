#define _GNU_SOURCE
#include <errno.h>
#include <inttypes.h>
#include <stdbool.h>
#include <signal.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

/* Small stable libbpf ABI surface; declarations checked against libbpf 1.8.0. */
struct bpf_object; struct bpf_program; struct bpf_link;
struct bpf_object_open_opts;
extern struct bpf_object *bpf_object__open_file(const char *, const struct bpf_object_open_opts *);
extern int bpf_object__load(struct bpf_object *);
extern void bpf_object__close(struct bpf_object *);
extern int bpf_object__find_map_fd_by_name(const struct bpf_object *, const char *);
extern struct bpf_program *bpf_object__find_program_by_name(const struct bpf_object *, const char *);
extern struct bpf_link *bpf_program__attach_uprobe(const struct bpf_program *, bool, pid_t, const char *, size_t);
extern int bpf_link__destroy(struct bpf_link *);
extern long libbpf_get_error(const void *);
extern int libbpf_num_possible_cpus(void);
extern int bpf_map_lookup_elem(int, const void *, void *);
extern int bpf_map_get_next_key(int, const void *, void *);
struct tally { uint64_t all, load; };
static pid_t child = -1;
static void die(const char *what) {
    perror(what);
    if (child > 0) { kill(child, SIGKILL); waitpid(child, NULL, 0); }
    exit(1);
}
static uint64_t number(const char *s) {
    char *end; errno = 0;
    uint64_t n = strtoull(s, &end, 0);
    if (errno || !*s || *end) { errno = EINVAL; die("numeric argument"); }
    return n;
}
int main(int argc, char **argv) {
    if (argc < 9 || argv[7][0] != '-' || argv[7][1] != '-') {
        fprintf(stderr,"usage: pap-exact object exe entry-offset target-offset gate-offset cpu -- [loader arguments]\n");
        return 2;
    }
    int cpu = (int)number(argv[6]);
    if (cpu < 0 || cpu >= CPU_SETSIZE) { errno=EINVAL; die("cpu"); }
    struct bpf_object *obj = bpf_object__open_file(argv[1], NULL);
    if (!obj || libbpf_get_error(obj)) die("open BPF object");
    if (bpf_object__load(obj)) die("load BPF object (requires CAP_BPF and CAP_PERFMON)");
    int p[2]; if (pipe(p)) die("pipe");
    child=fork(); if (child<0) die("fork");
    if (!child) {
        close(p[1]); char ready;
        if (read(p[0], &ready, 1)!=1) _exit(125);
        close(p[0]);
        cpu_set_t set; CPU_ZERO(&set); CPU_SET(cpu,&set);
        if (sched_setaffinity(0,sizeof(set),&set)) _exit(125);
        unsetenv("SL_PERF_CTL"); unsetenv("SL_PERF_ACK");
        argv[7]=argv[2]; execv(argv[2],argv+7); _exit(126);
    }
    close(p[0]);
    const char *names[]={"count_entry","count_target","phase"};
    struct bpf_link *links[3]={0};
    for (int i=0;i<3;i++) {
        struct bpf_program *prog=bpf_object__find_program_by_name(obj,names[i]);
        if (!prog) { errno=ENOENT; die("BPF program"); }
        links[i]=bpf_program__attach_uprobe(prog,false,child,argv[2],number(argv[i+3]));
        if (!links[i] || libbpf_get_error(links[i])) die("attach child-only uprobe");
    }
    if (write(p[1],"x",1)!=1) die("release loader");
    close(p[1]); int status;
    if (waitpid(child,&status,0)<0) die("waitpid");
    child=-1;
    if (!WIFEXITED(status) || WEXITSTATUS(status)) { errno=ECHILD; die("loader failed"); }
    for(int i=0;i<3;i++) bpf_link__destroy(links[i]);
    int cpus=libbpf_num_possible_cpus(); if(cpus<1) die("CPU count");
    struct tally *values=calloc((size_t)cpus,sizeof(*values)); if(!values) die("calloc");
    int total=bpf_object__find_map_fd_by_name(obj,"totals");
    int map=bpf_object__find_map_fd_by_name(obj,"targets");
    uint64_t errors=0;
    for(uint32_t k=0;k<2;k++) {
        if(bpf_map_lookup_elem(total,&k,values)) die("read totals");
        struct tally sum={0,0};
        for(int i=0;i<cpus;i++){sum.all+=values[i].all;sum.load+=values[i].load;}
        printf("pap_%s all=%"PRIu64" load=%"PRIu64"\n",k?"map_failures":"entries",sum.all,sum.load);
        if(k) errors=sum.all;
    }
    uint64_t key,previous; void *prev=NULL;
    while(!bpf_map_get_next_key(map,prev,&key)) {
        if(bpf_map_lookup_elem(map,&key,values)) die("read targets");
        struct tally sum={0,0};
        for(int i=0;i<cpus;i++){sum.all+=values[i].all;sum.load+=values[i].load;}
        printf("pap_target 0x%"PRIx64" all=%"PRIu64" load=%"PRIu64"\n",key,sum.all,sum.load);
        previous=key;prev=&previous;
    }
    if(errno!=ENOENT) die("enumerate targets");
    free(values);bpf_object__close(obj);
    return errors?1:0;
}
