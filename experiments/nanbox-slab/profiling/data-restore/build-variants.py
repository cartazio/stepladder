from pathlib import Path
import hashlib,json,shlex,shutil,subprocess
repo=Path.cwd();work=repo/'dist-data-restore-work';path=Path('experiments/nanbox-slab/Stepladder/Syntax/Slab.hs')
flags=['--builddir=dist-slab-data-restore','-O2','--enable-debug-info=2','--disable-profiling','--disable-library-profiling','--disable-tests']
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
 run(['git','add',str(path),'klanker_hygiene.md',*map(str,Path('.').glob('klanker_hygiene_v4_*.md'))])
 run(['git','commit','-m',message])
commit('Restore DATA and exchange arena objects with ordinary strict parser stacks')
freeze('strict-rescan')
run(['git','branch','experiment/nanbox-data-strict-rescan'])
for arm,branch,message in [
 ('strict-table','experiment/nanbox-data-strict-table','Restore raw token slices and CRLF-only layout in DATA strict-stack loader'),
 ('strict-arithmetic','experiment/nanbox-data-strict-arithmetic','Measure arithmetic lexer predicates with DATA strict stacks'),
 ('strict-unboxed','experiment/nanbox-data-strict-unboxed','Measure unboxed state handoffs with DATA strict stacks'),
]:
 run(['git','switch','-c',branch]);path.write_bytes((work/arm/'Slab.hs').read_bytes())
 with (work/arm/'build.log').open('w') as f:run(['cabal','build','exe:step-slab',*flags,'-v2'],stdout=f,stderr=subprocess.STDOUT)
 commit(message);freeze(arm)
# Packed sibling based on the matching ordinary arithmetic control.
run(['git','switch','-c','experiment/nanbox-data-packed-arithmetic','experiment/nanbox-data-strict-arithmetic'])
arm='packed-arithmetic';path.write_bytes((work/arm/'Slab.hs').read_bytes())
with (work/arm/'build.log').open('w') as f:run(['cabal','build','exe:step-slab',*flags,'-v2'],stdout=f,stderr=subprocess.STDOUT)
commit('Compare packed rear stack against strict stack with identical DATA and lexer');freeze(arm)
# Restore requested strict-stack branch; measurements determine what to retain.
run(['git','switch','experiment/nanbox-data-strict'])
for name,origin,rev,source in [
 ('original','dist-bitset-profile-work/before','cb38c43','original-source.hs'),
 ('packed-table-rescan','dist-bitset-profile-work/bitset','d53ad31','table-source.hs')]:
 d=work/name;d.mkdir();shutil.copy2(Path(origin)/'step-slab',d/'step-slab');shutil.copy2(work/source,d/'Slab.hs')
 (d/'provenance.json').write_text(json.dumps({'commit':subprocess.check_output(['git','rev-parse',rev],text=True).strip(),'frozen_from':origin,'source_sha3':hashlib.sha3_256((d/'Slab.hs').read_bytes()).hexdigest(),'binary_sha3':hashlib.file_digest((d/'step-slab').open('rb'),'sha3_256').hexdigest()},indent=2)+'\n')
print('ALL VARIANTS BUILT, COMMITTED, FROZEN; NO TESTS',flush=True)
