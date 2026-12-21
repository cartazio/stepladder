  41c792:	4c 89 75 d8          	mov    %r14,-0x28(%rbp)
  41c796:	48 89 75 e0          	mov    %rsi,-0x20(%rbp)
  41c79a:	48 89 7d e8          	mov    %rdi,-0x18(%rbp)
  41c79e:	4c 89 45 f0          	mov    %r8,-0x10(%rbp)
  41c7a2:	4c 89 4d f8          	mov    %r9,-0x8(%rbp)
  41c7a6:	48 83 c5 d8          	add    $0xffffffffffffffd8,%rbp
  41c7aa:	41 ff 65 f8          	jmp    *-0x8(%r13)
  41c7ae:	48 ff c2             	inc    %rdx
  41c7b1:	4c 89 d9             	mov    %r11,%rcx
  41c7b4:	48 39 ca             	cmp    %rcx,%rdx
  41c7b7:	74 be                	je     41c777 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x2ab7>
  41c7b9:	40 8a 32             	mov    (%rdx),%sil
  41c7bc:	40 0f b6 f6          	movzbl %sil,%esi
  41c7c0:	49 89 f2             	mov    %rsi,%r10
  41c7c3:	49 c1 fa 06          	sar    $0x6,%r10
  41c7c7:	4e 8b 54 d3 10       	mov    0x10(%rbx,%r10,8),%r10
  41c7cc:	49 89 cb             	mov    %rcx,%r11
  41c7cf:	48 89 f1             	mov    %rsi,%rcx
  41c7d2:	83 e1 3f             	and    $0x3f,%ecx
  41c7d5:	49 d3 ea             	shr    %cl,%r10
  41c7d8:	41 f6 c2 01          	test   $0x1,%r10b
  41c7dc:	74 d0                	je     41c7ae <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x2aee>
  41c7de:	48 85 ff             	test   %rdi,%rdi
  41c7e1:	7f 10                	jg     41c7f3 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x2b33>
  41c7e3:	48 89 c6             	mov    %rax,%rsi
  41c7e6:	4d 89 ce             	mov    %r9,%r14
  41c7e9:	4c 89 c3             	mov    %r8,%rbx
  41c7ec:	48 83 c5 48          	add    $0x48,%rbp
  41c7f0:	ff 65 00             	jmp    *0x0(%rbp)
  41c7f3:	48 85 ff             	test   %rdi,%rdi
  41c7f6:	7c 10                	jl     41c808 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x2b48>
