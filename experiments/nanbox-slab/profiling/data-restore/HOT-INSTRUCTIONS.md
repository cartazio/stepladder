# Precise IBS Op instruction samples

Author: Carter Schonwald

Accepted exact samples only. Counts are sampled positions, not dynamic execution counts, retired-instruction counts, or instruction elapsed times. Each disassembly starts at the exact sampled PC to avoid decoding interleaved GHC info-table data as instructions.

## original

| PC | Op samples | Instruction | Source operation |
|---|---:|---|---|
| `0x414f1a` | 97 | `mov    (%rcx,%rdx,1),%r8b` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414ef6` | 91 | `cmp    0x358(%r13),%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f1e` | 64 | `cmp    $0x20,%r8b` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41b92d` | 56 | `cmp    $0x20,%sil` | `Stepladder.Syntax.Slab.logical.control_scan [Cmm+assembly]` |
| `0x414f11` | 55 | `cmp    %rax,%rdx` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f08` | 50 | `test   %rdx,%rdx` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414ef2` | 50 | `add    $0x10,%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x4150e0` | 50 | `cmp    $0x3e,%r8` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41502c` | 49 | `lea    0x1(%rdx),%rdi` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x415033` | 47 | `jmp    414ef2 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_zdfEnumFramezuzdcenumFromThen_info+0x27d2>` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41500f` | 47 | `cmp    $0x30,%r8` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41b933` | 47 | `movzbl %sil,%esi` | `Stepladder.Syntax.Slab.logical.control_scan [Cmm+assembly]` |
## packed-table-rescan

| PC | Op samples | Instruction | Source operation |
|---|---:|---|---|
| `0x41b93e` | 105 | `mov    (%rax,%r8,1),%r10b` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41b916` | 61 | `cmp    0x358(%r13),%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41bf50` | 61 | `mov    %rsi,%r10` | `Stepladder.Syntax.Slab.byteMember` |
| `0x41b95e` | 54 | `and    $0x1,%r11d` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41b946` | 53 | `mov    %r10,%r11` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x4672d3` | 51 | `jmp    *0x0(%rbp)` | `??:?` |
| `0x41b952` | 50 | `mov    %rcx,%r14` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41b976` | 47 | `mov    0x10(%rbx,%rcx,8),%rcx` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41bf62` | 47 | `and    $0x3f,%ecx` | `Stepladder.Syntax.Slab.byteMember` |
| `0x41b9a1` | 47 | `jmp    41b912 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x224a>` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41b95b` | 46 | `shr    %cl,%r11` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41bf41` | 45 | `mov    %r11,%rcx` | `Stepladder.Syntax.Slab.byteMember` |
## strict-rescan

| PC | Op samples | Instruction | Source operation |
|---|---:|---|---|
| `0x41ab6e` | 89 | `cmp    0x358(%r13),%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41ab96` | 87 | `mov    (%rax,%r8,1),%r10b` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x46634b` | 58 | `jmp    *0x0(%rbp)` | `??:?` |
| `0x41ab9e` | 53 | `mov    %r10,%r11` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41abaa` | 53 | `mov    %rcx,%r14` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41ab7b` | 53 | `cmp    %rcx,%r8` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41abf3` | 52 | `mov    %rcx,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41ab6a` | 50 | `add    $0x10,%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41abba` | 50 | `add    $0xfffffffffffffff0,%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41abd6` | 50 | `mov    %r10,%rcx` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41abbe` | 50 | `test   %r11,%r11` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41aba5` | 49 | `mov    0x10(%rdi,%r11,8),%r11` | `Stepladder.Syntax.Slab.tokenEnd` |
## strict-table

| PC | Op samples | Instruction | Source operation |
|---|---:|---|---|
| `0x41a887` | 99 | `mov    (%rcx,%rdi,1),%r8b` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a85f` | 78 | `cmp    0x358(%r13),%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a875` | 57 | `test   %rdi,%rdi` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a8bc` | 53 | `shr    %cl,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a8c3` | 51 | `test   %r9,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a8ae` | 50 | `mov    0x10(%rax,%r9,8),%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a86c` | 48 | `cmp    %rbx,%rdi` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a8b9` | 48 | `and    $0x3f,%ecx` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a8a7` | 47 | `mov    %r8,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a8b3` | 46 | `mov    %rcx,%r10` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a8d6` | 45 | `mov    %r10,%rcx` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x41a8b6` | 44 | `mov    %r8,%rcx` | `Stepladder.Syntax.Slab.tokenEnd` |
## strict-arithmetic

| PC | Op samples | Instruction | Source operation |
|---|---:|---|---|
| `0x414ed6` | 97 | `mov    (%rcx,%rdx,1),%r8b` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414eae` | 74 | `cmp    0x358(%r13),%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f3b` | 65 | `and    %r10,%r8` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414ecd` | 61 | `cmp    %rax,%rdx` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f38` | 56 | `add    %r9,%r8` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f1b` | 55 | `movabs $0x8080808080808080,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414eda` | 54 | `add    $0xfffffffffffffff0,%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414ee2` | 53 | `mov    %r8,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f4e` | 52 | `jmp    414eaa <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_zdfldZCBuildStateZCcursor_info+0x2ea2>` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414eaa` | 52 | `add    $0x10,%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414ec4` | 52 | `test   %rdx,%rdx` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f14` | 51 | `imul   %r10,%r8` | `Stepladder.Syntax.Slab.tokenEnd` |
## strict-unboxed

| PC | Op samples | Instruction | Source operation |
|---|---:|---|---|
| `0x414ec6` | 109 | `cmp    0x358(%r13),%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414eee` | 95 | `mov    (%rcx,%rdx,1),%r8b` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f40` | 58 | `not    %r10` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414ef2` | 57 | `add    $0xfffffffffffffff0,%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414ec2` | 57 | `add    $0x10,%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f00` | 56 | `mov    %r8,%r10` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f33` | 55 | `movabs $0x8080808080808080,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414efd` | 55 | `shr    $1,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f2c` | 53 | `imul   %r10,%r8` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f03` | 52 | `xor    %r9,%r10` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414ef6` | 52 | `movzbl %r8b,%r8d` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f43` | 51 | `and    %r9,%r10` | `Stepladder.Syntax.Slab.tokenEnd` |
## packed-arithmetic

| PC | Op samples | Instruction | Source operation |
|---|---:|---|---|
| `0x414f16` | 91 | `cmp    0x358(%r13),%r12` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f3e` | 84 | `mov    (%rcx,%rdx,1),%r8b` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f96` | 60 | `movabs $0xfefefefefefefeff,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f46` | 60 | `movzbl %r8b,%r8d` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414fa6` | 60 | `test   %r8,%r8` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f93` | 60 | `and    %r9,%r10` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f90` | 57 | `not    %r10` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f35` | 56 | `cmp    %rax,%rdx` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f72` | 54 | `movabs $0x101010101010101,%r10` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f83` | 54 | `movabs $0x8080808080808080,%r9` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f53` | 52 | `xor    %r9,%r10` | `Stepladder.Syntax.Slab.tokenEnd` |
| `0x414f23` | 50 | `cmp    %rax,%rdx` | `Stepladder.Syntax.Slab.tokenEnd` |
