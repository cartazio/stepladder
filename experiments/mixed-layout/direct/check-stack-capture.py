"""Inspect saved perf user registers and memory: is the RBP address captured?

The file parser follows PERF_SAMPLE_* order, not perf's pretty-printed stacks.
RBP is called the STG stack pointer only for samples attributed to Haskell code.
"""
from collections import Counter
from pathlib import Path
import argparse
import hashlib
import json
import struct
import subprocess


def inspect(path, exe, expected_cpu=2):
    phase = dict(line.split("=",1) for line in path.with_suffix(".out").read_text().splitlines() if "=" in line)
    rows, records, attrs = [], Counter(), {}
    with path.open("rb") as f:
        h=f.read(104)
        assert h[:8]==b"PERFILE2"
        attr_size, attr_offset, attr_bytes, data_offset, data_bytes=struct.unpack_from("<QQQQQ",h,16)
        assert attr_bytes%attr_size==0
        for off in range(attr_offset,attr_offset+attr_bytes,attr_size):
            f.seek(off)
            a=f.read(attr_size-16)
            ids_offset,ids_size=struct.unpack("<QQ",f.read(16))
            kind,size,config,period,sample_type=struct.unpack_from("<IIQQQ",a)
            f.seek(ids_offset)
            ids=struct.unpack("<"+"Q"*(ids_size//8),f.read(ids_size))
            for identifier in ids:
                attrs[identifier]=dict(kind=kind,config=config,period=period,sample_type=sample_type,
                    regs_mask=struct.unpack_from("<Q",a,80)[0],stack_request=struct.unpack_from("<I",a,88)[0])
        f.seek(data_offset)
        while f.tell()<data_offset+data_bytes:
            kind,misc,length=struct.unpack("<IHH",f.read(8));assert length>=8
            body=f.read(length-8);assert len(body)==length-8
            records[kind]+=1
            if kind!=9:continue
            offset=0
            def word():
                nonlocal offset
                n=struct.unpack_from("<Q",body,offset)[0];offset+=8;return n
            identifier=word();a=attrs[identifier];st=a['sample_type']
            assert st&(1<<16)
            allowed=sum(1<<b for b in [0,1,2,5,7,8,12,13,16])
            assert not st&~allowed,hex(st)
            ip=word() if st&1 else None
            pidtid=word() if st&2 else 0
            timestamp=word() if st&4 else None
            cpu=word()&0xffffffff if st&(1<<7) else None
            period=word() if st&(1<<8) else None
            callchain=[word() for _ in range(word())] if st&(1<<5) else []
            regs={}
            if st&(1<<12):
                abi=word();assert abi in (0,2),abi
                if abi:
                    regs={i:word() for i in range(64) if a['regs_mask']&(1<<i)}
            size=dynamic=0
            if st&(1<<13):
                size=word();offset+=size
                if size:dynamic=word()
                assert dynamic<=size
            assert offset==len(body),(offset,len(body))
            if a['config']==9:continue
            assert (a['kind'],a['config'])==(1,0)
            assert int(phase['load_start_ns'])<=timestamp<=int(phase['load_stop_ns'])
            assert cpu==expected_cpu and 6 in regs and 7 in regs
            bp,sp=regs[6],regs[7]
            rows.append(dict(ip=hex(ip),timestamp_ns=timestamp,cpu=cpu,mode=misc&7,
                bp=hex(bp),sp=hex(sp),captured_end=hex(sp+dynamic),requested_stack_bytes=a['stack_request'],
                reserved_stack_bytes=size,copied_stack_bytes=dynamic,
                bp_word_captured=sp<=bp and bp+8<=sp+dynamic,
                raw_kernel_callchain_length=len(callchain),weight_ns=period))
        assert f.tell()==data_offset+data_bytes
    assert not any(records[k] for k in (2,5,6,13))
    ips=list(dict.fromkeys(r['ip'] for r in rows if r['mode']==2))
    output=subprocess.check_output(['addr2line','-f','-e',exe],input='\n'.join(ips)+'\n',text=True).splitlines()
    assert len(output)==2*len(ips)
    locations=dict(zip(ips,zip(output[::2],output[1::2]),strict=True))
    for r in rows:
        name,source=locations.get(r['ip'],('',''))
        r.update(function=name,source=source,haskell_source='.hs:' in source)
    hs=[r for r in rows if r['haskell_source']]
    with exe.open('rb') as f:sha=hashlib.file_digest(f,'sha3_256').hexdigest()
    return dict(author='Carter Schonwald',binary=str(exe),binary_sha3_256=sha,
        note='RBP address inclusion tests saved memory, not successful CFI unwinding; Haskell classification uses DWARF source.',
        sample_count=len(rows),haskell_samples=len(hs),
        haskell_bp_word_captured=sum(r['bp_word_captured'] for r in hs),
        haskell_bp_word_not_captured=sum(not r['bp_word_captured'] for r in hs),
        sample_types=list({hex(a['sample_type']) for a in attrs.values()}),record_types=dict(records),
        examples=[r for r in hs if not r['bp_word_captured']][:5],samples=rows)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('capture',type=Path);p.add_argument('executable',type=Path);p.add_argument('new_output',type=Path)
    a=p.parse_args();assert not a.new_output.exists()
    result=inspect(a.capture,a.executable)
    with a.new_output.open('x') as f:json.dump(result,f,indent=2);f.write('\n')
    print(json.dumps({k:v for k,v in result.items() if k!='samples'},indent=2))
