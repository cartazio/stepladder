#include <stdint.h>
extern void pap_entry(uint64_t);
__attribute__((noinline)) void gate(int on) { __asm__ volatile("" : : "r"(on) : "memory"); }
int main(void) {
    for(int i=0;i<3;i++) pap_entry(0x1111);
    gate(1);
    for(int i=0;i<10007;i++) pap_entry(0x1111);
    for(int i=0;i<509;i++) pap_entry(0x2222);
    gate(0);
    for(int i=0;i<5;i++) pap_entry(0x2222);
    return 0;
}
__asm__(".text\n.globl pap_entry\npap_entry:\nmov %rdi,%rax\n"
        ".globl pap_target\npap_target:\nret\n");
