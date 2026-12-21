from pathlib import Path
import hashlib,json,shlex,shutil,subprocess
repo=Path.cwd();work=repo/'dist-packed-capacity-work';path=Path('experiments/nanbox-slab/Stepladder/Syntax/Slab.hs')
flags=['--builddir=dist-slab-packed-capacity','-O2','--enable-debug-info=2','--disable-profiling','--disable-library-profiling','--disable-tests']
def run(args,**kw):return subprocess.run(args,check=True,**kw)
def freeze(arm):
 d=work/arm
 binary=subprocess.check_output(['cabal','list-bin','exe:step-slab',*flags],text=True).strip()
 shutil.copy2(binary,d/'step-slab')
 lines=(d/'build.log').read_text().splitlines()
 commands=[shlex.split(line.split(': ',1)[1]) for line in lines if line.startswith('GHC response file arguments: ') and '--make' in line and 'Stepladder.Syntax.Slab' in line]
 if len(commands)!=1:raise RuntimeError(('expected library compile',arm,len(commands)))
 cmd=['/home/carter/.ghcup/bin/ghc',*commands[0]]
 dump=d/'dumps';dump.mkdir()
 for opt in ['-outputdir','-odir','-hidir','-hiedir','-stubdir']:
  if opt in cmd:cmd[cmd.index(opt)+1]=str(dump)
 cmd=[v for v in cmd if v!='-dynamic-too']
 cmd+=['-fforce-recomp','-ddump-to-file','-ddump-stg-final','-ddump-simpl','-ddump-cmm','-dcore-lint','-dstg-lint','-dumpdir',str(dump)+'/']
 (d/'ghc-command.json').write_text(json.dumps(cmd,indent=2)+'\n')
 with (d/'lint-dumps.log').open('w') as f:run(cmd,stdout=f,stderr=subprocess.STDOUT)
 run(['git','diff','--check'])
 actual=path.read_bytes()
 if actual!=(d/'Slab.hs').read_bytes():raise RuntimeError('source changed during build')
 commit=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip()
 (d/'provenance.json').write_text(json.dumps({'commit':commit,'source_sha3':hashlib.sha3_256(actual).hexdigest(),'binary_sha3':hashlib.file_digest((d/'step-slab').open('rb'),'sha3_256').hexdigest(),'build_flags':flags},indent=2)+'\n')
 print('FROZEN AND LINTED',arm,flush=True)
def commit(message):
 run(['git','add',str(path)])
 run(['git','commit','-m',message])

for n in [1,2,3]:
 arm='packed-'+str(n)+'x'
 branch='experiment/nanbox-data-packed-table-arena-'+str(n)+'x'
 run(['git','switch','-c',branch,'92d3df1'])
 path.write_bytes((work/arm/'Slab.hs').read_bytes())
 with (work/arm/'build.log').open('w') as f:run(['cabal','build','exe:step-slab',*flags,'-v2'],stdout=f,stderr=subprocess.STDOUT)
 commit('Reserve '+str(n)+'x input capacity for packed syntax arena')
 freeze(arm)
print('ALL THREE BUILT AND FROZEN',flush=True)
