#include <unistd.h>
#include <fcntl.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
static int ctl=-1,ack=-1;
void gate(int on){
  const char *path=getenv("SL_PERF_CTL");
  if(!path)return;
  if(ctl<0){
    ctl=open(path,O_WRONLY);
    ack=open(getenv("SL_PERF_ACK"),O_RDONLY);
    if(ctl<0||ack<0){perror("fifo");abort();}
  }
  const char *msg=on?"enable\n":"disable\n"; char buf[32];
  if(write(ctl,msg,strlen(msg))!=(ssize_t)strlen(msg)||read(ack,buf,sizeof(buf))<3||memcmp(buf,"ack",3)) abort();
}
