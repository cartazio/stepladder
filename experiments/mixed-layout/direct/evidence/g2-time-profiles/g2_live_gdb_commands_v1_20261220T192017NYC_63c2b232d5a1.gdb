set pagination off
set confirm off
set disable-randomization off
set startup-with-shell off
tbreak *0x13bc45f
run --load-only /home/carter/Downloads/stepladder-monsters/Voron_2.4r2_Assembly.step +RTS -T
info registers rip rbp rsp
x/8gx $rbp
bt 24
continue
