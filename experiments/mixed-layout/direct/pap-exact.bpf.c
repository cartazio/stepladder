/* Diagnostic only: every uprobe hit, no periodic sampling or output ring. */
#include <linux/bpf.h>
#include <asm/ptrace.h>
#define SEC(name) __attribute__((section(name), used))
#define UINT(name, value) int (*name)[value]
#define TYPE(name, value) value *name
typedef unsigned int u32;
typedef unsigned long long u64;
struct tally { u64 all, load; };
struct { UINT(type, BPF_MAP_TYPE_ARRAY); UINT(max_entries, 1);
         TYPE(key, u32); TYPE(value, u32); } active SEC(".maps");
struct { UINT(type, BPF_MAP_TYPE_PERCPU_ARRAY); UINT(max_entries, 2);
         TYPE(key, u32); TYPE(value, struct tally); } totals SEC(".maps");
struct { UINT(type, BPF_MAP_TYPE_PERCPU_HASH); UINT(max_entries, 4096);
         TYPE(key, u64); TYPE(value, struct tally); } targets SEC(".maps");
static void *(*lookup)(void *, const void *) = (void *)BPF_FUNC_map_lookup_elem;
static long (*update)(void *, const void *, const void *, u64) = (void *)BPF_FUNC_map_update_elem;

SEC("uprobe") int phase(struct pt_regs *ctx) {
    u32 zero = 0, on = ctx->rdi != 0;
    update(&active, &zero, &on, BPF_ANY);
    return 0;
}
SEC("uprobe") int count_entry(struct pt_regs *ctx) {
    (void)ctx;
    u32 zero = 0;
    u32 *on = lookup(&active, &zero);
    struct tally *n = lookup(&totals, &zero);
    if (n) { n->all++; if (on && *on) n->load++; }
    return 0;
}
SEC("uprobe") int count_target(struct pt_regs *ctx) {
    u32 zero = 0, failure = 1;
    u64 target = ctx->rax;
    u32 *on = lookup(&active, &zero);
    struct tally *n = lookup(&targets, &target);
    if (!n) {
        struct tally empty = {0, 0};
        update(&targets, &target, &empty, BPF_NOEXIST);
        n = lookup(&targets, &target);
    }
    if (n) { n->all++; if (on && *on) n->load++; }
    else {
        n = lookup(&totals, &failure);
        if (n) { n->all++; if (on && *on) n->load++; }
    }
    return 0;
}
char program_license[] SEC("license") = "BSD";
