  41c17a:	4c 8d 46 01          	lea    0x1(%rsi),%r8
  41c17e:	4c 8d 4e 01          	lea    0x1(%rsi),%r9
  41c182:	49 83 c4 10          	add    $0x10,%r12
  41c186:	4d 3b a5 58 03 00 00 	cmp    0x358(%r13),%r12
  41c18d:	0f 87 76 02 00 00    	ja     41c409 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x2749>
  41c193:	49 39 c8             	cmp    %rcx,%r8
  41c196:	0f 84 55 04 00 00    	je     41c5f1 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x2931>
  41c19c:	4d 85 c0             	test   %r8,%r8
  41c19f:	0f 8c 9f 02 00 00    	jl     41c444 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x2784>
  41c1a5:	49 39 c8             	cmp    %rcx,%r8
  41c1a8:	0f 8d a6 02 00 00    	jge    41c454 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x2794>
  41c1ae:	46 8a 14 00          	mov    (%rax,%r8,1),%r10b
  41c1b2:	45 0f b6 d2          	movzbl %r10b,%r10d
  41c1b6:	4d 89 d3             	mov    %r10,%r11
  41c1b9:	49 c1 fb 06          	sar    $0x6,%r11
  41c1bd:	4e 8b 5c df 10       	mov    0x10(%rdi,%r11,8),%r11
  41c1c2:	49 89 ce             	mov    %rcx,%r14
  41c1c5:	4c 89 d1             	mov    %r10,%rcx
  41c1c8:	83 e1 3f             	and    $0x3f,%ecx
  41c1cb:	49 d3 eb             	shr    %cl,%r11
  41c1ce:	41 83 e3 01          	and    $0x1,%r11d
  41c1d2:	49 83 c4 f0          	add    $0xfffffffffffffff0,%r12
  41c1d6:	4d 85 db             	test   %r11,%r11
  41c1d9:	0f 85 07 04 00 00    	jne    41c5e6 <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x2926>
  41c1df:	4c 89 d1             	mov    %r10,%rcx
  41c1e2:	48 c1 f9 06          	sar    $0x6,%rcx
  41c1e6:	48 8b 4c cb 10       	mov    0x10(%rbx,%rcx,8),%rcx
  41c1eb:	49 89 cb             	mov    %rcx,%r11
  41c1ee:	4c 89 d1             	mov    %r10,%rcx
  41c1f1:	83 e1 3f             	and    $0x3f,%ecx
  41c1f4:	49 d3 eb             	shr    %cl,%r11
  41c1f7:	41 83 e3 01          	and    $0x1,%r11d
  41c1fb:	4d 85 db             	test   %r11,%r11
  41c1fe:	0f 85 47 03 00 00    	jne    41c54b <stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziSyntaxziSlab_renderRecord_info+0x288b>
  41c204:	49 8d 48 01          	lea    0x1(%r8),%rcx
  41c208:	49 ff c0             	inc    %r8
  41c20b:	49 89 c9             	mov    %rcx,%r9
  41c20e:	4c 89 f1             	mov    %r14,%rcx
